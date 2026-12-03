import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/book.dart';
import '../utils/constants.dart';

class GoogleBooksApi {
  final String baseUrl = Constants.googleBooksBaseUrl;
  final int maxResults = Constants.maxResults;
  final Duration requestTimeout = const Duration(seconds: 8);

  static String? _apiKeyCache;

  Future<String?> _getApiKey() async {
    if (_apiKeyCache != null && _apiKeyCache!.isNotEmpty) return _apiKeyCache;

    // 1. Try reading from local .env first (for local development)
    try {
      final envKey = dotenv.env['GOOGLE_BOOKS_API_KEY'];
      if (envKey != null && envKey.isNotEmpty) {
        _apiKeyCache = envKey;
        return _apiKeyCache;
      }
    } catch (e) {
      // Ignore
    }

    // 2. Fallback to Cloud Firestore
    try {
      final doc = await FirebaseFirestore.instance
          .collection('configs')
          .doc('google_books')
          .get()
          .timeout(const Duration(seconds: 2));
      if (doc.exists && doc.data() != null) {
        final remoteKey = doc.data()?['api_key'] as String?;
        if (remoteKey != null && remoteKey.isNotEmpty) {
          _apiKeyCache = remoteKey;
          return _apiKeyCache;
        }
      }
    } catch (e) {
      // Ignore and fallback
    }

    // 3. Fallback to compile-time environment variable
    return Constants.googleBooksApiKey;
  }

  /// [startIndex]: offset Google Books API (0-based). [maxResults]: tối đa 40 mỗi request.
  Future<List<Book>> searchBooks(
    String query, {
    int startIndex = 0,
    int? maxResults,
  }) async {
    if (query.trim().isEmpty) {
      return [];
    }

    final int safeStartIndex = startIndex < 0 ? 0 : startIndex;
    final int count = (maxResults ?? this.maxResults).clamp(1, 40);
    final encodedQuery = Uri.encodeComponent(query);
    final apiKey = await _getApiKey();
    final url = '$baseUrl?q=$encodedQuery&startIndex=$safeStartIndex&maxResults=$count' +
        (apiKey != null && apiKey.isNotEmpty ? '&key=$apiKey' : '');

    try {
      final response = await http.get(Uri.parse(url)).timeout(requestTimeout);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);

        if (data['totalItems'] != null && data['totalItems'] > 0 && data['items'] != null) {
          final List<dynamic> items = data['items'];
          return items.map((item) => Book.fromJson(item)).toList();
        } else {
          return [];
        }
      } else {
        throw Exception('Failed to load books. Status code: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error searching books: $e');
    }
  }

  Future<Book> getBookDetails(String bookId) async {
    final apiKey = await _getApiKey();
    final encodedId = Uri.encodeComponent(bookId);
    final url = '$baseUrl/$encodedId' +
        (apiKey != null && apiKey.isNotEmpty ? '?key=$apiKey' : '');

    try {
      final response = await http.get(Uri.parse(url)).timeout(requestTimeout);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        return Book.fromJson(data);
      } else {
        throw Exception('Failed to load book details. Status code: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error getting book details: $e');
    }
  }
}