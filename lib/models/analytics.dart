import 'package:cloud_firestore/cloud_firestore.dart';

class AnalyticsData {
  final String id;
  final int searchCount;
  final String bookId;
  final String bookTitle;
  final DateTime timestamp;

  AnalyticsData({
    required this.id,
    required this.searchCount,
    required this.bookId,
    required this.bookTitle,
    required this.timestamp,
  });

  factory AnalyticsData.fromMap(Map<String, dynamic> data) {
    final rawTs = data['timestamp'];
    DateTime parsedTs;
    if (rawTs is Timestamp) {
      parsedTs = rawTs.toDate();
    } else if (rawTs is DateTime) {
      parsedTs = rawTs;
    } else if (rawTs is String) {
      parsedTs = DateTime.tryParse(rawTs) ?? DateTime.now();
    } else {
      parsedTs = DateTime.now();
    }

    return AnalyticsData(
      id: (data['id'] as String?) ?? '',
      searchCount: (data['searchCount'] as num?)?.toInt() ?? 0,
      bookId: (data['bookId'] as String?) ?? '',
      bookTitle: (data['bookTitle'] as String?) ?? '',
      timestamp: parsedTs,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'searchCount': searchCount,
      'bookId': bookId,
      'bookTitle': bookTitle,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}