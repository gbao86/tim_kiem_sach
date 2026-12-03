import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/favorite_book.dart';
import '../models/book.dart';
import '../services/auth_service.dart';
import '../utils/theme_provider.dart';
import '../api/google_books_api.dart';
import '../api/truyenfull_scraper.dart';
import '../widgets/loading_indicator.dart';
import 'login_screen.dart';
import 'book_detail_screen.dart';

class FavoriteBooksScreen extends StatefulWidget {
  const FavoriteBooksScreen({Key? key}) : super(key: key);

  @override
  _FavoriteBooksScreenState createState() => _FavoriteBooksScreenState();
}

class _FavoriteBooksScreenState extends State<FavoriteBooksScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  Stream<QuerySnapshot>? _favoritesStream;
  String? _streamUid;

  Stream<QuerySnapshot> _getFavoritesStream(String userId) {
    if (_favoritesStream == null || _streamUid != userId) {
      _streamUid = userId;
      _favoritesStream = _firestore
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .snapshots();
    }
    return _favoritesStream!;
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = Theme.of(context);
    final isDark = themeProvider.isDarkMode;

    if (!authService.isLoggedIn || authService.user == null) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: _buildAppBar(isDark),
        body: _buildNotLoggedInView(context, theme),
      );
    }

    final String currentUserId = authService.user!.uid;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: _buildAppBar(isDark),
      body: StreamBuilder<QuerySnapshot>(
        stream: _getFavoritesStream(currentUserId),
        builder: (context, streamSnapshot) {
          if (streamSnapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: theme.primaryColor));
          }

          if (streamSnapshot.hasError) {
            return _buildErrorView(context, theme, streamSnapshot.error.toString());
          }

          final docs = streamSnapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return _buildEmptyView(context, theme);
          }

          return ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final book = FavoriteBook.fromMap(doc.data() as Map<String, dynamic>);
              return _buildBookCard(context, book, doc.id, currentUserId, isDark);
            },
          );
        },
      ),
    );
  }

  // --- WIDGETS ---

  Future<void> _navigateToBookDetail(BuildContext context, FavoriteBook favBook) async {
    bool isDialogOpen = true;
    // Hiển thị dialog đang tải (chặn nút Back đóng ngang)
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(dialogContext).brightness == Brightness.dark
                  ? const Color(0xFF1E293B)
                  : Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const CircularProgressIndicator(),
          ),
        ),
      ),
    ).whenComplete(() => isDialogOpen = false);

    Book? detailedBook;
    final bool isTruyenFull = favBook.bookId.startsWith('tf_');

    try {
      if (isTruyenFull) {
        final path = favBook.bookId.substring(3).replaceAll('_', '/');
        final detailUrl = 'https://truyenfullmoi.com/$path/';
        detailedBook = await TruyenFullScraper().fetchDetailsFromUrl(
          detailUrl,
          title: favBook.title,
          author: favBook.author,
          coverUrl: favBook.coverUrl,
        );
      } else {
        detailedBook = await GoogleBooksApi().getBookDetails(favBook.bookId);
      }
    } catch (e) {
      debugPrint('Error fetching detailed book: $e');
    }

    if (mounted) {
      if (isDialogOpen) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      // Nếu không lấy được chi tiết, tạo Book tạm thời
      detailedBook ??= Book(
        id: favBook.bookId,
        title: favBook.title,
        authors: favBook.author != null && favBook.author!.trim().isNotEmpty
            ? [favBook.author!]
            : ['Không rõ tác giả'],
        description: 'Không tải được chi tiết truyện. Vui lòng kiểm tra kết nối mạng của bạn.',
        thumbnail: favBook.coverUrl ?? '',
        publisher: isTruyenFull ? 'TruyenFull' : 'Google Books',
        publishedDate: 'Đang cập nhật',
        pageCount: 0,
        categories: [],
        language: 'vi',
        previewLink: isTruyenFull ? 'https://truyenfullmoi.com/${favBook.bookId.substring(3).replaceAll('_', '/')}/' : '',
        rating: 0.0,
      );

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => BookDetailScreen(book: detailedBook!),
        ),
      );
    }
  }

  // --- WIDGETS ---

  AppBar _buildAppBar(bool isDark) {
    return AppBar(
      title: const Text(
        'Sách Yêu Thích',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: Colors.white,
          fontSize: 18,
        ),
      ),
      centerTitle: true,
      elevation: 0,
      backgroundColor: Colors.transparent,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark 
              ? [const Color(0xFF0F172A), const Color(0xFF1E293B)] 
              : [const Color(0xFF2563EB), const Color(0xFF4F46E5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      ),
    );
  }

  Widget _buildBookCard(BuildContext context, FavoriteBook book, String docId, String userId, bool isDark) {
    final primaryColor = Theme.of(context).primaryColor;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF1F5F9),
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withOpacity(0.15) : Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Dismissible(
          key: Key(docId),
          direction: DismissDirection.endToStart,
          confirmDismiss: (direction) async {
            return await _showConfirmDeleteDialog(context, book);
          },
          background: Container(
            color: Colors.redAccent,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            child: const Icon(Icons.delete_sweep_rounded, color: Colors.white, size: 28),
          ),
          onDismissed: (direction) => _deleteFavorite(book, userId),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _navigateToBookDetail(context, book),
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    // Book Cover
                    Hero(
                      tag: 'book_cover_${book.bookId}',
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: isDark ? Colors.black.withOpacity(0.3) : Colors.black.withOpacity(0.1),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: book.coverUrl != null && book.coverUrl!.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: book.coverUrl!,
                                  width: 64,
                                  height: 96,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Container(
                                    width: 64,
                                    height: 96,
                                    color: isDark ? const Color(0xFF0F172A) : Colors.grey[100],
                                    child: const Center(child: LoadingIndicator()),
                                  ),
                                  errorWidget: (context, url, error) => _buildPlaceholderImage(isDark),
                                )
                              : _buildPlaceholderImage(isDark),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Metadata
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            book.title,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: isDark ? Colors.white : const Color(0xFF0F172A),
                              height: 1.25,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            book.author?.isNotEmpty == true ? book.author! : 'Tác giả không rõ',
                            style: TextStyle(
                              color: isDark ? Colors.white60 : const Color(0xFF475569),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          // Badge source
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: primaryColor.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: primaryColor.withOpacity(0.15),
                              ),
                            ),
                            child: Text(
                              book.bookId.startsWith('tf_') ? 'Truyện Chữ' : 'Google Books',
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: primaryColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Favorite Heart Red Button
                    IconButton(
                      icon: Icon(Icons.favorite_rounded, color: Colors.redAccent.shade200),
                      tooltip: 'Bỏ yêu thích',
                      onPressed: () async {
                        final confirm = await _showConfirmDeleteDialog(context, book);
                        if (confirm == true) {
                          _deleteFavorite(book, userId);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Hộp thoại xác nhận xóa
  Future<bool?> _showConfirmDeleteDialog(BuildContext context, FavoriteBook book) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: Theme.of(context).cardTheme.color,
        title: const Text(
          'Bỏ yêu thích',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text('Bạn có chắc chắn muốn xóa sách "${book.title}" khỏi danh sách yêu thích không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).brightness == Brightness.dark
                  ? Colors.redAccent.withOpacity(0.18)
                  : Colors.red.shade50,
              foregroundColor: Colors.redAccent,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Xác nhận xóa'),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderImage(bool isDark) {
    return Container(
      width: 64,
      height: 96,
      color: isDark ? const Color(0xFF0F172A) : Colors.grey[100],
      child: const Icon(Icons.book_rounded, color: Colors.grey, size: 28),
    );
  }

  Widget _buildEmptyView(BuildContext context, ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF1F5F9),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
            )
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.redAccent.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.favorite_border_rounded, size: 56, color: Colors.redAccent),
            ),
            const SizedBox(height: 24),
            Text(
              'Chưa có sách yêu thích',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Hãy thả tim những cuốn sách yêu thích của bạn để lưu và đọc lại bất kỳ lúc nào nhé!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? Colors.white60 : const Color(0xFF475569),
                height: 1.5,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotLoggedInView(BuildContext context, ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF1F5F9),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
            )
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: theme.primaryColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.lock_person_rounded, size: 56, color: theme.primaryColor),
            ),
            const SizedBox(height: 24),
            Text(
              'Chưa đăng nhập',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Bạn cần đăng nhập để đồng bộ và quản lý danh sách sách yêu thích của mình trên mọi thiết bị.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? Colors.white60 : const Color(0xFF475569),
                height: 1.5,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => LoginScreen())),
              icon: const Icon(Icons.login_rounded, color: Colors.white, size: 18),
              label: const Text('Đăng nhập ngay', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                backgroundColor: theme.primaryColor,
                elevation: 4,
                shadowColor: theme.primaryColor.withOpacity(0.3),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView(BuildContext context, ThemeData theme, String? errorMsg) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline_rounded, size: 60, color: Colors.redAccent),
          const SizedBox(height: 16),
          Text(
            'Lỗi tải dữ liệu người dùng.\nVui lòng thử đăng xuất và đăng nhập lại.',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
        ],
      ),
    );
  }

  // --- LOGIC ---

  Future<void> _deleteFavorite(FavoriteBook book, String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .where('bookId', isEqualTo: book.bookId)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        await querySnapshot.docs.first.reference.delete();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Đã bỏ yêu thích "${book.title}"'),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi khi xóa: $e')),
        );
      }
    }
  }
}