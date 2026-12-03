class Book {
  final String id;
  final String title;
  final List<String> authors;
  final String description;
  final String thumbnail;
  final String publisher;
  final String publishedDate;
  final int pageCount;
  final List<String> categories;
  final String language;
  final String previewLink;
  final double rating;

  Book({
    required this.id,
    required this.title,
    required this.authors,
    required this.description,
    required this.thumbnail,
    required this.publisher,
    required this.publishedDate,
    required this.pageCount,
    required this.categories,
    required this.language,
    required this.previewLink,
    required this.rating,
  });

  factory Book.fromJson(Map<String, dynamic> json) {
    final volumeInfo = (json['volumeInfo'] as Map<String, dynamic>?) ?? {};
    final imageLinks = (volumeInfo['imageLinks'] as Map<String, dynamic>?) ?? {};

    final rawAuthors = volumeInfo['authors'] is List
        ? List<String>.from(volumeInfo['authors'])
        : <String>[];
    final authors = rawAuthors.isNotEmpty ? rawAuthors : ['Không rõ tác giả'];

    String rawThumbnail =
        (imageLinks['thumbnail'] as String?) ?? (imageLinks['smallThumbnail'] as String?) ?? '';
    if (rawThumbnail.startsWith('http://')) {
      rawThumbnail = rawThumbnail.replaceFirst('http://', 'https://');
    }

    return Book(
      id: (json['id'] as String?) ?? '',
      title: (volumeInfo['title'] as String?) ?? 'Không có tiêu đề',
      authors: authors,
      description: (volumeInfo['description'] as String?) ?? 'Không có mô tả',
      thumbnail: rawThumbnail,
      publisher: (volumeInfo['publisher'] as String?) ?? 'Không rõ nhà xuất bản',
      publishedDate: (volumeInfo['publishedDate'] as String?) ?? 'Không rõ ngày xuất bản',
      pageCount: (volumeInfo['pageCount'] as num?)?.toInt() ?? 0,
      categories: volumeInfo['categories'] is List
          ? List<String>.from(volumeInfo['categories'])
          : <String>[],
      language: (volumeInfo['language'] as String?) ?? 'Không rõ',
      previewLink: (volumeInfo['previewLink'] as String?) ?? '',
      rating: (volumeInfo['averageRating'] is num)
          ? (volumeInfo['averageRating'] as num).toDouble()
          : 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'authors': authors,
      'description': description,
      'thumbnail': thumbnail,
      'publisher': publisher,
      'publishedDate': publishedDate,
      'pageCount': pageCount,
      'categories': categories,
      'language': language,
      'previewLink': previewLink,
      'rating': rating,
    };
  }
}