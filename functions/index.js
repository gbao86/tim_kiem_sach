const functions = require("firebase-functions");
const admin = require("firebase-admin");
const crypto = require("crypto");

admin.initializeApp();

exports.sendNotificationToAllUsers = functions.https.onCall(
    async (data, context) => {
      if (!context.auth) {
        throw new functions.https.HttpsError(
            "unauthenticated",
            "Yêu cầu đăng nhập để thực hiện thao tác này.",
        );
      }

      const userDoc = await admin.firestore()
          .collection("users")
          .doc(context.auth.uid)
          .get();
      if (!userDoc.exists || userDoc.data().role !== "admin") {
        throw new functions.https.HttpsError(
            "permission-denied",
            "Chỉ quản trị viên mới có quyền gửi thông báo.",
        );
      }

      const title = data && typeof data.title === "string" ?
          data.title.trim() : "";
      const body = data && typeof data.body === "string" ?
          data.body.trim() : "";

      if (!title || !body) {
        throw new functions.https.HttpsError(
            "invalid-argument",
            "Tiêu đề và nội dung thông báo không được để trống.",
        );
      }

      const message = {
        notification: {
          title: title,
          body: body,
        },
        topic: "all_users",
      };

      try {
        const response = await admin.messaging().send(message);
        console.log("Thông báo đã được gửi thành công:", response);
        return {success: true, messageId: response};
      } catch (error) {
        console.error("Lỗi khi gửi thông báo:", error);
        throw new functions.https.HttpsError(
            "internal",
            "Không thể gửi thông báo.",
            error.message,
        );
      }
    },
);

exports.aggregateSearchQueries = functions.firestore
    .document("analytics/{docId}")
    .onCreate(async (snap, context) => {
      const data = snap.data();
      if (!data || data.document_type === "aggregated_search" ||
          data.document_type === "aggregated_traffic") {
        return null;
      }

      if (data.event_type === "search" && typeof data.query === "string" &&
          data.query.trim()) {
        const rawSearchQuery = data.query.trim();
        const standardizedQuery = rawSearchQuery.toLowerCase();
        const bookId = data.bookId || "unknown_book_id";

        const queryHash = crypto
            .createHash("sha256")
            .update(standardizedQuery)
            .digest("hex")
            .substring(0, 32);
        const aggregatedDocId = `AGG_SEARCH_${queryHash}`;
        const aggregatedSearchRef = admin.firestore()
            .collection("analytics")
            .doc(aggregatedDocId);

        try {
          await admin.firestore().runTransaction(async (transaction) => {
            const doc = await transaction.get(aggregatedSearchRef);
            if (doc.exists) {
              const newCount = (doc.data().searchCount || 0) + 1;
              transaction.update(aggregatedSearchRef, {
                searchCount: newCount,
                timestamp: admin.firestore.FieldValue.serverTimestamp(),
              });
            } else {
              transaction.set(aggregatedSearchRef, {
                id: aggregatedDocId,
                bookTitle: rawSearchQuery,
                searchCount: 1,
                bookId: bookId,
                timestamp: admin.firestore.FieldValue.serverTimestamp(),
                document_type: "aggregated_search",
              });
            }
          });
          console.log(`Aggregated search for '${rawSearchQuery}'.`);
        } catch (error) {
          console.error(`Error aggregating search for '${rawSearchQuery}':`,
              error);
        }
      }
      return null;
    });

exports.aggregateDailyTraffic = functions.firestore
    .document("analytics/{docId}")
    .onCreate(async (snap, context) => {
      const data = snap.data();
      if (!data || data.document_type === "aggregated_traffic" ||
          data.document_type === "aggregated_search") {
        return null;
      }

      let timestamp = new Date();
      if (data.timestamp && typeof data.timestamp.toDate === "function") {
        timestamp = data.timestamp.toDate();
      } else if (typeof data.timestamp === "string" ||
          typeof data.timestamp === "number") {
        const parsed = new Date(data.timestamp);
        if (!isNaN(parsed.getTime())) {
          timestamp = parsed;
        }
      }
      const dateId = timestamp.toISOString().substring(0, 10);

      const aggregatedDocId = `AGG_TRAFFIC_${dateId}`;
      const dailyTrafficRef = admin.firestore()
          .collection("analytics")
          .doc(aggregatedDocId);

      try {
        await admin.firestore().runTransaction(async (transaction) => {
          const doc = await transaction.get(dailyTrafficRef);
          if (doc.exists) {
            const newCount = (doc.data().searchCount || 0) + 1;
            transaction.update(dailyTrafficRef, {
              searchCount: newCount,
              timestamp: admin.firestore.FieldValue.serverTimestamp(),
            });
          } else {
            transaction.set(dailyTrafficRef, {
              id: aggregatedDocId,
              searchCount: 1,
              bookId: "",
              bookTitle: "Daily Traffic",
              timestamp: admin.firestore.FieldValue.serverTimestamp(),
              document_type: "aggregated_traffic",
            });
          }
        });
        console.log(`Aggregated daily traffic for '${dateId}'.`);
      } catch (error) {
        console.error(`Error aggregating daily traffic for '${dateId}':`,
            error);
      }
      return null;
    });
