import 'package:cloud_firestore/cloud_firestore.dart';

class SearchHistory {
  final String id;
  final String query;
  final DateTime timestamp;
  final int resultCount;

  SearchHistory({
    required this.id,
    required this.query,
    required this.timestamp,
    required this.resultCount,
  });

  factory SearchHistory.fromJson(Map<String, dynamic> json) {
    final rawTs = json['timestamp'];
    DateTime parsedTs;
    if (rawTs is DateTime) {
      parsedTs = rawTs;
    } else if (rawTs is Timestamp) {
      parsedTs = rawTs.toDate();
    } else if (rawTs != null) {
      parsedTs = DateTime.tryParse(rawTs.toString()) ?? DateTime.now();
    } else {
      parsedTs = DateTime.now();
    }

    return SearchHistory(
      id: (json['id'] as String?) ?? '',
      query: (json['query'] as String?) ?? '',
      timestamp: parsedTs,
      resultCount: (json['resultCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'query': query,
      'timestamp': timestamp.toIso8601String(),
      'resultCount': resultCount,
    };
  }
}