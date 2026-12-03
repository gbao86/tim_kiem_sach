import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as parser;
import '../models/book.dart';

class TruyenFullScraper {
  final String baseUrl = 'https://truyenfullmoi.com';
  final Duration requestTimeout = const Duration(seconds: 8);

  final Map<String, String> headers = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
    'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8',
  };

  /// Chuyển đổi tên tiếng Việt thành slug (không dấu, gạch ngang)
  String _toSlug(String input) {
    var str = input.trim().toLowerCase();
    str = str.replaceAll(RegExp(r'[àáạảãâầấậẩẫăằắặẳẵ]'), 'a');
    str = str.replaceAll(RegExp(r'[èéẹẻẽêềếệểễ]'), 'e');
    str = str.replaceAll(RegExp(r'[ìíịỉĩ]'), 'i');
    str = str.replaceAll(RegExp(r'[òóọỏõôồốộổỗơờớợởỡ]'), 'o');
    str = str.replaceAll(RegExp(r'[ùúụủũưừứựửữ]'), 'u');
    str = str.replaceAll(RegExp(r'[ỳýỵỷỹ]'), 'y');
    str = str.replaceAll(RegExp(r'[đ]'), 'd');
    str = str.replaceAll(RegExp(r'[^a-z0-9\s-]'), '');
    str = str.replaceAll(RegExp(r'[\s-]+'), '-');
    return str.replaceAll(RegExp(r'^-+|-+$'), '');
  }

  Future<List<Book>> searchBooks(
    String query, {
    bool fetchDetails = false,
    int page = 1,
    bool isGenre = false,
    String? categorySearchKey,
  }) async {
    final List<Book> books = [];

    try {
      String searchUrl;
      if (isGenre) {
        String path = '';
        if (categorySearchKey != null) {
          switch (categorySearchKey.toLowerCase()) {
            case 'new updates':
              path = 'danh-sach/truyen-moi';
              break;
            case 'trending':
            case 'popular novels':
              path = 'danh-sach/truyen-hot';
              break;
            case 'completed':
              path = 'danh-sach/truyen-full';
              break;
            case 'comics':
              path = 'the-loai/truyen-tranh';
              break;
            case 'best xianxia':
            case 'xianxia':
              path = 'the-loai/tien-hiep';
              break;
            case 'best wuxia':
            case 'wuxia':
              path = 'the-loai/kiem-hiep';
              break;
            case 'best teen fiction':
            case 'teen fiction':
              path = 'the-loai/truyen-teen';
              break;
            case 'best romance':
            case 'romance':
            case 'sad romance':
            case 'sweet romance':
            case 'romance comedy':
              path = 'the-loai/ngon-tinh';
              break;
            case 'best bl':
            case 'bl comedy':
            case 'bl romance':
              path = 'the-loai/dam-my';
              break;
            case 'officialdom':
              path = 'the-loai/quan-truong';
              break;
            case 'gaming':
              path = 'the-loai/vong-du';
              break;
            case 'science fiction':
              path = 'the-loai/khoa-huyen';
              break;
            case 'litrpg':
              path = 'the-loai/he-thong';
              break;
            case 'high fantasy':
              path = 'the-loai/huyen-huyen';
              break;
            case 'isekai':
            case 'reincarnation':
              path = 'the-loai/xuyen-khong';
              break;
            case 'fast travel':
              path = 'the-loai/xuyen-nhanh';
              break;
            case 'rebirth':
              path = 'the-loai/trong-sinh';
              break;
            case 'mystery':
              path = 'the-loai/trinh-tham';
              break;
            case 'adventure':
              path = 'the-loai/tham-hiem';
              break;
            case 'ghost story':
              path = 'the-loai/linh-di';
              break;
            case 'angst':
              path = 'the-loai/nguoc';
              break;
            case 'sweet love':
              path = 'the-loai/sung';
              break;
            case 'palace conflict':
              path = 'the-loai/cung-dau';
              break;
            case 'strong female lead':
              path = 'the-loai/nu-cuong';
              break;
            case 'family conflict':
              path = 'the-loai/gia-dau';
              break;
            case 'eastern':
              path = 'the-loai/dong-phuong';
              break;
            case 'urban':
              path = 'the-loai/do-thi';
              break;
            case 'gl romance':
              path = 'the-loai/bach-hop';
              break;
            case 'humor':
              path = 'the-loai/hai-huoc';
              break;
            case 'farming life':
              path = 'the-loai/dien-van';
              break;
            case 'ancient':
              path = 'the-loai/co-dai';
              break;
            case 'apocalypse':
              path = 'the-loai/mat-the';
              break;
            case 'western':
              path = 'the-loai/phuong-tay';
              break;
            case 'supporting lead':
              path = 'the-loai/nu-phu';
              break;
            case 'vietnamese':
              path = 'the-loai/viet-nam';
              break;
            case 'flash fiction':
              path = 'the-loai/doan-van';
              break;
            case 'short stories':
              path = 'the-loai/truyen-ngan';
              break;
            case 'general':
              path = 'the-loai/khac';
              break;
            default:
              path = 'the-loai/${_toSlug(query)}';
          }
        } else {
          path = 'the-loai/${_toSlug(query)}';
        }

        searchUrl = page <= 1
            ? '$baseUrl/$path/'
            : '$baseUrl/$path/trang-$page/';
      } else {
        // Sử dụng encodeQueryComponent để có dấu "+" thay vì %20 cho khoảng trắng
        final String tukhoa = Uri.encodeQueryComponent(query);
        searchUrl = page <= 1
            ? '$baseUrl/tim-kiem/?tukhoa=$tukhoa'
            : '$baseUrl/tim-kiem/?tukhoa=$tukhoa&page=$page';
      }

      final response = await http
          .get(Uri.parse(searchUrl), headers: headers)
          .timeout(requestTimeout);

      if (response.statusCode == 200) {
        var document = parser.parse(response.body);
        var bookElements = document.querySelectorAll('.list-truyen .row');

        int limit = bookElements.length > 15 ? 15 : bookElements.length;
        List<Future<Book?>> detailFutures = [];

        final baseUri = Uri.parse(baseUrl);
        for (int i = 0; i < limit; i++) {
          var element = bookElements[i];
          var titleElement = element.querySelector('h3[itemprop="name"] a') ?? 
              element.querySelector('h3 a') ?? 
              element.querySelector('.truyen-title a');
          String title = titleElement?.text.trim() ?? 'Không có tiêu đề';
          String rawDetailUrl = titleElement?.attributes['href']?.trim() ?? '';
          String detailUrl = rawDetailUrl.isNotEmpty ? baseUri.resolve(rawDetailUrl).toString() : '';
          
          var authorElement = element.querySelector('.author');
          String author = authorElement?.text.trim() ?? 'Đang cập nhật';
          
          var coverElement = element.querySelector('.lazyimg');
          String rawCoverUrl = coverElement?.attributes['data-image'] ??
              coverElement?.attributes['data-src'] ??
              coverElement?.attributes['src'] ?? '';
          String coverUrl = rawCoverUrl.trim().isNotEmpty ? baseUri.resolve(rawCoverUrl.trim()).toString() : '';

          var genreElement = element.querySelector('.col-cat') ?? element.querySelector('.cate');
          List<String> currentCategories = [];
          if (genreElement != null) {
              var catElements = genreElement.querySelectorAll('a');
              if (catElements.isNotEmpty) {
                currentCategories = catElements.map((e) => e.text.trim()).toList();
              } else {
                currentCategories = genreElement.text.split(',').map((e) => e.trim()).toList();
              }
          }
          if (currentCategories.isEmpty) currentCategories = [isGenre ? query : 'Truyện Chữ'];

          if (detailUrl.isNotEmpty) {
            if (fetchDetails) {
              detailFutures.add(_fetchBookDetails(detailUrl, title, author, coverUrl));
            } else {
              final bookId = 'tf_${Uri.parse(detailUrl).pathSegments.join('_')}';
              books.add(Book(
                id: bookId,
                title: title,
                authors: [author],
                description: 'Nhấn để xem chi tiết nội dung truyện...',
                thumbnail: coverUrl,
                previewLink: detailUrl,
                rating: 0.0,
                pageCount: 0,
                publishedDate: 'Đang cập nhật',
                categories: currentCategories,
                publisher: 'TruyenFull',
                language: 'vi',
              ));
            }
          }
        }

        if (fetchDetails) {
          var detailedBooks = await Future.wait(detailFutures);
          for (var book in detailedBooks) {
            if (book != null) books.add(book);
          }
        }
      }
    } catch (e) {
      print('Lỗi TruyenFull: $e');
    }

    return books;
  }

  Future<Book?> fetchDetailsFromUrl(String url, {String? title, String? author, String? coverUrl}) async {
    final safeTitle = title ?? 'Không có tiêu đề';
    final safeAuthor = author ?? 'Đang cập nhật';
    final safeCover = coverUrl ?? '';
    return _fetchBookDetails(url, safeTitle, safeAuthor, safeCover);
  }

  Future<Book?> _fetchBookDetails(String url, String title, String author, String coverUrl) async {
    try {
      final resolvedUrl = Uri.parse(baseUrl).resolve(url.trim()).toString();
      final response = await http.get(Uri.parse(resolvedUrl), headers: headers).timeout(requestTimeout);
      if (response.statusCode == 200) {
        var doc = parser.parse(response.body);

        var authorElement = doc.querySelector('.info a[itemprop="author"]') ?? doc.querySelector('.info a[href*="/tac-gia/"]');
        String detailedAuthor = authorElement?.text.trim() ?? author;

        var coverElement = doc.querySelector('.books .book img') ?? doc.querySelector('.info-holder .book img');
        String rawDetailedCover = coverElement?.attributes['src']?.trim() ?? coverUrl;
        String detailedCoverUrl = rawDetailedCover.isNotEmpty
            ? Uri.parse(baseUrl).resolve(rawDetailedCover).toString()
            : '';

        var genreElements = doc.querySelectorAll('.info a[itemprop="genre"]');
        List<String> categories = genreElements.map((e) => e.text.trim()).toList();
        if (categories.isEmpty) categories = ['Truyện Chữ'];

        var descElement = doc.querySelector('.desc-text');
        String description = descElement?.text.trim() ?? 'Đang cập nhật mô tả...';

        double rating = 0.0;
        var ratingElement = doc.querySelector('span[itemprop="ratingValue"]');
        if (ratingElement != null) {
          double rawRating = double.tryParse(ratingElement.text.trim()) ?? 0.0;
          rating = rawRating / 2;
        }

        String status = 'Đang cập nhật';
        var infoElements = doc.querySelectorAll('.info div');
        for (var el in infoElements) {
          if (el.text.contains('Trạng thái:')) {
            status = el.text.replaceAll('Trạng thái:', '').trim();
            break;
          }
        }

        return Book(
          id: 'tf_${Uri.parse(resolvedUrl).pathSegments.join('_')}',
          title: title,
          authors: [detailedAuthor],
          description: description,
          thumbnail: detailedCoverUrl,
          previewLink: resolvedUrl,
          rating: rating,
          pageCount: 0,
          publishedDate: status,
          categories: categories,
          publisher: 'TruyenFull',
          language: 'vi',
        );
      }
    } catch (e) {
      print('Lỗi _fetchBookDetails ($url): $e');
    }
    return null;
  }
}
