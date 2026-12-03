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
import '../widgets/app_empty_state.dart';
import '../widgets/shimmer_box.dart';
import 'login_screen.dart';
import 'book_detail_screen.dart';

class FavoriteBooksScreen extends StatefulWidget {
  final bool embedded;
  const FavoriteBooksScreen({Key? key, this.embedded = false}) : super(key: key);

  @override
  State<FavoriteBooksScreen> createState() => _FavoriteBooksScreenState();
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget content;
    if (!authService.isLoggedIn || authService.user == null) {
      content = AppEmptyState(
        icon: Icons.favorite_border_rounded,
        title: 'Đăng nhập để xem tủ sách',
        message: 'Lưu giữ và đồng bộ các cuốn sách bạn yêu thích trên mọi thiết bị.',
        actionLabel: 'Đăng nhập ngay',
        onAction: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        ),
      );
    } else {
      final currentUserId = authService.user!.uid;
      content = StreamBuilder<QuerySnapshot>(
        stream: _getFavoritesStream(currentUserId),
        builder: (context, streamSnapshot) {
          if (streamSnapshot.connectionState == ConnectionState.waiting) {
            return const BookListSkeleton(itemCount: 4);
          }
          if (streamSnapshot.hasError) {
            return AppEmptyState(
              icon: Icons.error_outline_rounded,
              iconColor: AppColors.danger,
              title: 'Không thể tải danh sách',
              message: '${streamSnapshot.error}',
            );
          }

          final docs = streamSnapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const AppEmptyState(
              icon: Icons.collections_bookmark_outlined,
              title: 'Tủ sách yêu thích đang trống',
              message: 'Nhấn biểu tượng trái tim ở trang chi tiết sách để lưu vào đây.',
            );
          }

          return ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final book = FavoriteBook.fromMap(doc.data() as Map<String, dynamic>);
              return _buildBookCard(context, book, doc.id, currentUserId, isDark);
            },
          );
        },
      );
    }

    if (widget.embedded) return content;

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: AppBar(title: const Text('Sách yêu thích')),
      body: content,
    );
  }

  Future<void> _navigateToBookDetail(BuildContext context, FavoriteBook favBook) async {
    bool isDialogOpen = true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.surface(Theme.of(dialogContext).brightness == Brightness.dark),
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
        previewLink: isTruyenFull
            ? 'https://truyenfullmoi.com/${favBook.bookId.substring(3).replaceAll('_', '/')}/'
            : '',
        rating: 0.0,
      );

      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => BookDetailScreen(book: detailedBook!)),
      );
    }
  }

  Future<void> _deleteFavorite(String docId, String userId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(docId)
          .delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã xóa khỏi sách yêu thích')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi xóa sách: $e'), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  Future<bool?> _showConfirmDeleteDialog(BuildContext context, FavoriteBook book) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bỏ yêu thích'),
        content: Text('Xóa "${book.title}" khỏi tủ sách yêu thích?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  Widget _buildBookCard(
    BuildContext context,
    FavoriteBook book,
    String docId,
    String userId,
    bool isDark,
  ) {
    final cover = book.coverUrl?.trim() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border(isDark)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Dismissible(
          key: Key(docId),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) => _showConfirmDeleteDialog(context, book),
          onDismissed: (_) => _deleteFavorite(docId, userId),
          background: Container(
            color: AppColors.danger,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 22),
            child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 26),
          ),
          child: InkWell(
            onTap: () => _navigateToBookDetail(context, book),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Hero(
                    tag: 'book_cover_${book.bookId}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: cover.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: cover,
                              width: 60,
                              height: 90,
                              fit: BoxFit.cover,
                              errorWidget: (_, __, ___) => _coverPlaceholder(isDark),
                            )
                          : _coverPlaceholder(isDark),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary(isDark),
                            height: 1.28,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          book.author?.trim().isNotEmpty == true ? book.author! : 'Không rõ tác giả',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary(isDark),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Bỏ yêu thích',
                    icon: Icon(Icons.delete_outline_rounded, color: AppColors.textMuted(isDark), size: 21),
                    onPressed: () async {
                      final confirmed = await _showConfirmDeleteDialog(context, book);
                      if (confirmed == true) {
                        await _deleteFavorite(docId, userId);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _coverPlaceholder(bool isDark) {
    return Container(
      width: 60,
      height: 90,
      color: AppColors.surfaceAlt(isDark),
      child: Icon(Icons.menu_book_rounded, color: AppColors.textMuted(isDark), size: 24),
    );
  }
}
