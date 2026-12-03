# 📚 Tìm Kiếm Sách (Book Search App) - v0.3.2

[![Flutter](https://img.shields.io/badge/Flutter-3.29.2-blue.svg)](https://flutter.dev/)
[![Firebase](https://img.shields.io/badge/Firebase-Powered-orange.svg)](https://firebase.google.com/)
[![Version](https://img.shields.io/badge/Version-0.3.2-green.svg)](#)


**Tìm Kiếm Sách** là một ứng dụng di động đa nền tảng mạnh mẽ, kết hợp giữa hệ sinh thái **Flutter** và **Firebase**. Ứng dụng mang đến trải nghiệm đọc sách "tất cả trong một" nhờ khả năng tổng hợp dữ liệu từ các nguồn lớn cùng hệ thống lọc thể loại thông minh.

---

## 🎥 Video Demo & Preview

Bạn có thể xem các video giới thiệu về ứng dụng tại đây:

👉 **[Xem Video Demo v0.3.1 trên YouTube (Mới nhất)](https://youtu.be/iMgwpAT4PKs)**

👉 **[Xem Video Demo v0.0.1 trên YouTube](https://youtu.be/s3EeOYbCrl0?si=GE2SGLBO_agpzHvt)**

---

## 🚀 Có gì mới ở phiên bản 0.3.2?

*   **🛡️ Bảo mật & Cloud Functions**: Đồng bộ tên hàm `sendNotificationToAllUsers`, bắt buộc xác thực quyền Admin khi gửi thông báo, sửa lỗi đếm đúp & múi giờ ở `aggregateDailyTraffic` và chống trùng Doc ID tiếng Việt bằng SHA-256.
*   **🔧 Ổn định Logic & Hiệu năng**: Sửa crash `DropdownButton`/`RangeError` ở Admin Analytics, loại bỏ `FutureBuilder`/`AnimatedBuilder` gây query lại Firestore liên tục, sửa lọc lưu lượng theo Tháng/Năm, chống tạo trùng sách yêu thích, và sửa rò rỉ listener trong `AuthService`.
*   **🎨 Hoàn thiện UI/UX & Dark Mode**: Khắc phục lỗi AppBar và nút chuyển trang bị "tàng hình" ở Light Mode trên `BookReaderScreen`, sửa hiển thị `"Chào, null"` ở Trang chủ, nâng cao độ tương phản Dark Mode và bổ sung bộ Unit/Widget Test.
*   **📘 Tách tài liệu đóng góp**: Chuyển toàn bộ hướng dẫn cài đặt, chạy ứng dụng và quy trình đóng góp sang [CONTRIBUTING.md](./CONTRIBUTING.md).


---

## ✨ Tính Năng Cốt Lõi

### 👤 Dành Cho Người Dùng (Users)
*   **🔍 Hybrid Search Engine**: Tìm kiếm đồng thời sách giấy (Google Books) và truyện chữ (TruyenFull, Mê Truyện Chữ).
*   **📖 In-app Reader Pro**:
    *   **Smart Ad-Blocker**: Chặn sạch quảng cáo popup, shopee overlay... bằng công nghệ `MutationObserver`.
    *   **Auto Dark Mode**: Đảo màu trang web đồng bộ với giao diện ứng dụng.
    *   **Pinch-to-zoom**: Hỗ trợ thu phóng mượt mà.
*   **❤️ Đồng bộ đám mây**: Lưu yêu thích và lịch sử tìm kiếm qua Firebase Firestore.

### 🛡️ Dành Cho Quản Trị Viên (Admins)
*   **📊 Dashboard Thống kê**: Biểu đồ phân tích lưu lượng và xu hướng đọc sách (`fl_chart`).
*   **👥 Quản lý User**: Phân quyền Admin/User và quản lý tài khoản chuyên sâu (Lọc theo A-Z, Ngày tạo, Quyền hạn).

---

## 🛠️ Công Nghệ Sử Dụng

| Thành phần       | Công nghệ / Thư viện                             |
|:-----------------|:-------------------------------------------------|
| **Framework**    | Flutter (SDK >=3.0.0)                            |
| **API/Scraping** | Google Books, TruyenFull, Metruyenchu            |
| **Backend**      | Firebase (Auth, Firestore, Messaging, Functions) |
| **Networking**   | `http`, `html` (Web Scraping), `webview_flutter` |

---

## 📂 Cấu Trúc Thư Mục

```text
lib/
├── api/          # Các bộ cào dữ liệu Google Books & TruyenFull Scrapers
├── models/       # Book, UserModel, FavoriteBook, SearchHistory, Analytics models
├── screens/      # Home, SearchResults, BookDetail, Settings, History, Admin panels
├── services/     # Firebase Auth, Cloud Firestore & Database logic
├── utils/        # ThemeProvider, Constants
├── widgets/      # BookCard, SearchBar, LoadingIndicator
└── main.dart     # Điểm khởi chạy chính của ứng dụng (App Entrypoint)
```

---

## 📜 Nhật Ký Thay Đổi (Changelog)

Xem chi tiết lịch sử cập nhật tại file **[CHANGELOG.md](./CHANGELOG.md)**.

---

## 🤝 Hướng Dẫn Cài Đặt & Đóng Góp

Hướng dẫn cài đặt môi trường, cấu hình Firebase / Google Books API, chạy ứng dụng và quy trình đóng góp được tách riêng tại **[CONTRIBUTING.md](./CONTRIBUTING.md)**.

---
## License
Dự án này được phát hành dưới giấy phép [GNU GPL v3](LICENSE).
---
> Phiên bản v0.3.2 mang đến sự ổn định vượt trội về logic, bảo mật và trải nghiệm giao diện. Cảm ơn bạn đã đồng hành cùng **Tìm Kiếm Sách**!
