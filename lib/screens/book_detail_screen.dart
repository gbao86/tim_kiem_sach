import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import 'book_reader_screen.dart';
import 'search_results_screen.dart';
import '../api/truyenfull_scraper.dart';
import '../models/book.dart';
import '../models/favorite_book.dart';
import '../services/auth_service.dart';
import '../utils/theme_provider.dart';

class BookDetailScreen extends StatefulWidget {
  final Book book;
  const BookDetailScreen({super.key, required this.book});

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  bool _isFavorite = false;
  bool _isTogglingFavorite = false;
  bool _isDescriptionExpanded = false;
  bool _isLoadingTruyenFullDetails = false;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();
  final TruyenFullScraper _truyenFullScraper = TruyenFullScraper();
  late Book _book;

  @override
  void initState() {
    super.initState();
    _book = widget.book;
    _checkIfFavorite();
    _maybeLoadTruyenFullDetails();
  }

  Future<void> _maybeLoadTruyenFullDetails() async {
    if (_book.publisher != 'TruyenFull' || _book.previewLink.isEmpty) return;

    setState(() => _isLoadingTruyenFullDetails = true);
    try {
      final detailed = await _truyenFullScraper.fetchDetailsFromUrl(
        _book.previewLink,
        title: _book.title,
        author: _book.authors.isNotEmpty ? _book.authors.first : null,
        coverUrl: _book.thumbnail,
      );
      if (!mounted) return;
      if (detailed != null) {
        setState(() => _book = detailed);
      }
    } catch (e) {
      debugPrint('Lỗi tải chi tiết TruyenFull: $e');
    } finally {
      if (mounted) setState(() => _isLoadingTruyenFullDetails = false);
    }
  }

  Future<void> _checkIfFavorite() async {
    final currentUser = Provider.of<AuthService>(context, listen: false).user;
    if (currentUser == null) return;

    try {
      final querySnapshot = await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .collection('favorites')
          .where('bookId', isEqualTo: widget.book.id)
          .limit(1)
          .get();

      if (mounted) {
        setState(() => _isFavorite = querySnapshot.docs.isNotEmpty);
      }
    } catch (e) {
      debugPrint('Lỗi kiểm tra trạng thái yêu thích: $e');
    }
  }

  Future<void> _toggleFavorite() async {
    if (_isTogglingFavorite) return;
    final currentUser = Provider.of<AuthService>(context, listen: false).user;

    if (currentUser == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bạn cần đăng nhập để lưu sách yêu thích.')),
      );
      return;
    }

    _isTogglingFavorite = true;
    HapticFeedback.mediumImpact();

    final userFavoritesRef = _firestore
        .collection('users')
        .doc(currentUser.uid)
        .collection('favorites');

    try {
      if (_isFavorite) {
        final querySnapshot = await userFavoritesRef
            .where('bookId', isEqualTo: _book.id)
            .get();
        for (final doc in querySnapshot.docs) {
          await doc.reference.delete();
        }
        if (mounted) {
          setState(() => _isFavorite = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã xóa khỏi tủ sách yêu thích')),
          );
        }
      } else {
        final existing = await userFavoritesRef
            .where('bookId', isEqualTo: _book.id)
            .limit(1)
            .get();
        if (existing.docs.isEmpty) {
          final favoriteBook = FavoriteBook(
            id: _uuid.v4(),
            userId: currentUser.uid,
            bookId: _book.id,
            title: _book.title,
            author: _book.authors.isNotEmpty ? _book.authors.join(', ') : 'Đang cập nhật',
            coverUrl: _book.thumbnail,
          );
          await userFavoritesRef.add(favoriteBook.toMap());
        }
        if (mounted) {
          setState(() => _isFavorite = true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã lưu vào tủ sách yêu thích')),
          );
        }
      }
    } catch (e) {
      debugPrint('Lỗi cập nhật yêu thích: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể cập nhật danh sách yêu thích. Vui lòng thử lại.'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      _isTogglingFavorite = false;
    }
  }

  Future<void> _shareBook() async {
    try {
      final authors = _book.authors.isNotEmpty ? _book.authors.join(', ') : 'Không rõ tác giả';
      final desc = _book.description.length > 180
          ? '${_book.description.substring(0, 180)}...'
          : _book.description;
      await Share.share(
        '${_book.title} – $authors\n\n$desc\n\n${_book.previewLink}',
        subject: _book.title,
      );
    } catch (e) {
      debugPrint('Lỗi chia sẻ sách: $e');
    }
  }

  void _openReader() {
    if (_book.previewLink.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cuốn sách này chưa hỗ trợ đọc trực tuyến.')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookReaderScreen(title: _book.title, url: _book.previewLink),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);
    final desc = _book.description.trim().isNotEmpty
        ? _book.description.trim()
        : 'Chưa có mô tả cho cuốn sách này.';
    final isLongDesc = desc.length > 220;

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: AppBar(
        backgroundColor: AppColors.bg(isDark),
        title: const Text('Chi tiết sách'),
        actions: [
          IconButton(
            tooltip: 'Chia sẻ',
            icon: const Icon(Icons.ios_share_rounded, size: 21),
            onPressed: _shareBook,
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Header bìa sách nổi khối phong cách Editorial
            _buildCoverHeader(isDark),
            const SizedBox(height: 20),

            // Tên sách & Tác giả
            Text(
              _book.title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary(isDark),
                height: 1.25,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _book.authors.isNotEmpty ? _book.authors.join(', ') : 'Không rõ tác giả',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: primary,
              ),
            ),
            if (_book.publisher.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '${_book.publisher} • ${_book.publishedDate}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMuted(isDark),
                ),
              ),
            ],
            const SizedBox(height: 22),

            // Thanh thông số tối giản
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
              decoration: BoxDecoration(
                color: AppColors.surface(isDark),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border(isDark)),
              ),
              child: Row(
                children: [
                  _buildStatCell(
                    isDark: isDark,
                    value: _book.rating > 0 ? _book.rating.toStringAsFixed(1) : '—',
                    label: 'Đánh giá',
                    icon: Icons.star_rounded,
                    iconColor: AppColors.star,
                  ),
                  _statDivider(isDark),
                  _buildStatCell(
                    isDark: isDark,
                    value: _book.pageCount > 0 ? '${_book.pageCount}' : '—',
                    label: 'Số trang',
                  ),
                  _statDivider(isDark),
                  _buildStatCell(
                    isDark: isDark,
                    value: _book.language.trim().isNotEmpty ? _book.language.toUpperCase() : 'VI',
                    label: 'Ngôn ngữ',
                  ),
                  _statDivider(isDark),
                  _buildStatCell(
                    isDark: isDark,
                    value: _book.publisher == 'TruyenFull' ? 'Truyện' : 'Google',
                    label: 'Nguồn',
                  ),
                ],
              ),
            ),

            if (_isLoadingTruyenFullDetails) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: primary),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Đang cập nhật thêm chi tiết...',
                    style: TextStyle(fontSize: 12.5, color: AppColors.textMuted(isDark)),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 26),

            // Phần Giới thiệu
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Giới thiệu',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary(isDark),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                desc,
                maxLines: _isDescriptionExpanded ? null : 5,
                overflow: _isDescriptionExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.5,
                  color: AppColors.textSecondary(isDark),
                  height: 1.65,
                ),
              ),
            ),
            if (isLongDesc)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => setState(() => _isDescriptionExpanded = !_isDescriptionExpanded),
                  child: Text(
                    _isDescriptionExpanded ? 'Thu gọn' : 'Xem thêm',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                ),
              ),

            if (_book.categories.isNotEmpty) ...[
              const SizedBox(height: 22),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Thể loại',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary(isDark),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _book.categories.map((cat) {
                    return ActionChip(
                      label: Text(cat),
                      backgroundColor: AppColors.surface(isDark),
                      side: BorderSide(color: AppColors.border(isDark)),
                      labelStyle: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary(isDark),
                      ),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SearchResultsScreen(query: cat),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
          decoration: BoxDecoration(
            color: AppColors.surface(isDark),
            border: Border(top: BorderSide(color: AppColors.border(isDark))),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 52,
                height: 52,
                child: OutlinedButton(
                  onPressed: _toggleFavorite,
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    backgroundColor: _isFavorite ? AppColors.primarySoft(isDark) : null,
                    side: BorderSide(
                      color: _isFavorite ? primary : AppColors.border(isDark),
                      width: 1.3,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Icon(
                    _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: _isFavorite ? primary : AppColors.textSecondary(isDark),
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _openReader,
                    icon: const Icon(Icons.menu_book_rounded, size: 20),
                    label: Text(
                      _book.previewLink.isNotEmpty ? 'Bắt đầu đọc' : 'Chưa có bản đọc',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCoverHeader(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 22),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt(isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border(isDark)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (_book.thumbnail.isNotEmpty)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Opacity(
                  opacity: isDark ? 0.18 : 0.14,
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                    child: CachedNetworkImage(
                      imageUrl: _book.thumbnail,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
          Hero(
            tag: 'book_cover_${_book.id}',
            child: Container(
              width: 146,
              height: 218,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(isDark ? 0.5 : 0.22),
                    blurRadius: 22,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: _book.thumbnail.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: _book.thumbnail,
                        width: 146,
                        height: 218,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => _coverFallback(isDark),
                        errorWidget: (_, __, ___) => _coverFallback(isDark),
                      )
                    : _coverFallback(isDark),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _coverFallback(bool isDark) {
    return Container(
      width: 146,
      height: 218,
      color: AppColors.surface(isDark),
      child: Icon(Icons.menu_book_rounded, size: 48, color: AppColors.textMuted(isDark)),
    );
  }

  Widget _buildStatCell({
    required bool isDark,
    required String value,
    required String label,
    IconData? icon,
    Color? iconColor,
  }) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: iconColor),
                const SizedBox(width: 2),
              ],
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary(isDark),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(fontSize: 11.5, color: AppColors.textMuted(isDark)),
          ),
        ],
      ),
    );
  }

  Widget _statDivider(bool isDark) {
    return Container(
      width: 1,
      height: 28,
      color: AppColors.border(isDark),
    );
  }
}
