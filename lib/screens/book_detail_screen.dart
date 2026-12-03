import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import 'book_reader_screen.dart';
import '../api/truyenfull_scraper.dart';
import '../models/book.dart';
import '../widgets/loading_indicator.dart';
import '../services/auth_service.dart';
import '../models/favorite_book.dart';

class BookDetailScreen extends StatefulWidget {
  final Book book;
  const BookDetailScreen({super.key, required this.book});

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  bool _isFavorite = false;
  bool _isTogglingFavorite = false;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Uuid _uuid = Uuid();
  late Book _book;
  bool _isLoadingTruyenFullDetails = false;
  final TruyenFullScraper _truyenFullScraper = TruyenFullScraper();

  @override
  void initState() {
    super.initState();
    _book = widget.book;
    _checkIfFavorite();
    _maybeLoadTruyenFullDetails();
  }

  Future<void> _maybeLoadTruyenFullDetails() async {
    if (_book.publisher != 'TruyenFull') return;
    if (_book.previewLink.isEmpty) return;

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
    final authService = Provider.of<AuthService>(context, listen: false);
    final currentUser = authService.user;

    if (currentUser != null) {
      try {
        final querySnapshot = await _firestore
            .collection('users')
            .doc(currentUser.uid)
            .collection('favorites')
            .where('bookId', isEqualTo: widget.book.id)
            .limit(1)
            .get();

        if (mounted) {
          setState(() {
            _isFavorite = querySnapshot.docs.isNotEmpty;
          });
        }
      } catch (e) {
        debugPrint('Lỗi kiểm tra trạng thái yêu thích: $e');
      }
    }
  }

  Future<void> _toggleFavorite() async {
    if (_isTogglingFavorite) return;
    final authService = Provider.of<AuthService>(context, listen: false);
    final currentUser = authService.user;

    if (currentUser == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bạn cần đăng nhập để thêm vào yêu thích.')),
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
            const SnackBar(content: Text('Đã xóa khỏi danh sách yêu thích')),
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
            const SnackBar(content: Text('Đã thêm vào danh sách yêu thích')),
          );
        }
      }
    } catch (e) {
      debugPrint('Lỗi cập nhật yêu thích: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể cập nhật danh sách yêu thích. Vui lòng thử lại.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      _isTogglingFavorite = false;
    }
  }

  Future<void> _shareBook() async {
    try {
      final String title = _book.title;
      final String authors = _book.authors.isNotEmpty ? _book.authors.join(', ') : 'Tác giả không rõ';
      final String description = _book.description.isNotEmpty
          ? (_book.description.length > 200 ? '${_book.description.substring(0, 200)}...' : _book.description)
          : 'Không có mô tả';
      final String previewLink = _book.previewLink.isNotEmpty ? _book.previewLink : 'Không có liên kết';

      final String shareText =
          "Hãy xem cuốn sách này: '$title' của $authors.\n"
          "Mô tả: $description\n"
          "Link preview: $previewLink";

      await Share.share(
        shareText,
        subject: 'Đề xuất sách: $title',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi khi chia sẻ: $e')),
      );
    }
  }

  Future<void> _launchPreviewLink() async {
    if (_book.previewLink.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không có bản đọc thử cho cuốn sách này.')),
      );
      return;
    }

    String secureUrl = _book.previewLink;
    if (secureUrl.startsWith('http://')) {
      secureUrl = secureUrl.replaceFirst('http://', 'https://');
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BookReaderScreen(
          title: _book.title,
          url: secureUrl,
        ),
      ),
    );
  }

  Widget _buildInfoBlock(BuildContext context, IconData icon, String label, String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF1F5F9),
          ),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black.withOpacity(0.1) : Colors.black.withOpacity(0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: Theme.of(context).primaryColor, size: 20),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isDark ? const Color(0xE6FFFFFF) : const Color(0xFF1E293B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 280.0,
            floating: false,
            pinned: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsetsDirectional.only(start: 56, end: 56, bottom: 16),
              title: Text(
                _book.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  shadows: [
                    Shadow(
                      offset: Offset(0, 1),
                      blurRadius: 4.0,
                      color: Colors.black87,
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Ambient blur background
                  Positioned.fill(
                    child: _book.thumbnail.isNotEmpty
                        ? ImageFiltered(
                            imageFilter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                            child: CachedNetworkImage(
                              imageUrl: _book.thumbnail,
                              fit: BoxFit.cover,
                              color: Colors.black.withOpacity(0.35),
                              colorBlendMode: BlendMode.srcOver,
                              placeholder: (_, __) => Container(color: const Color(0xFF1E293B)),
                              errorWidget: (_, __, ___) => Container(color: const Color(0xFF1E293B)),
                            ),
                          )
                        : Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                          ),
                  ),
                  // Dark gradient overlay
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.85),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.share_rounded, color: Colors.white),
                onPressed: _shareBook,
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title and Cover Layout
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Book Cover with glowing shadow
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: isDark ? Colors.black.withOpacity(0.4) : Colors.black.withOpacity(0.15),
                              blurRadius: 16,
                              spreadRadius: -2,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Hero(
                          tag: 'book_cover_${_book.id}',
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: _book.thumbnail.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: _book.thumbnail,
                                    width: 110,
                                    height: 160,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) => Container(
                                      width: 110,
                                      height: 160,
                                      color: isDark ? const Color(0xFF1E293B) : Colors.grey[200],
                                      child: const Center(child: LoadingIndicator()),
                                    ),
                                    errorWidget: (context, url, error) => Container(
                                      width: 110,
                                      height: 160,
                                      color: isDark ? const Color(0xFF1E293B) : Colors.grey[200],
                                      child: const Icon(Icons.book_rounded, color: Colors.grey, size: 40),
                                    ),
                                  )
                                : Container(
                                    width: 110,
                                    height: 160,
                                    color: isDark ? const Color(0xFF1E293B) : Colors.grey[200],
                                    child: const Icon(Icons.book_rounded, color: Colors.grey, size: 40),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      // Meta text fields
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _book.title,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Tác giả: ${_book.authors.isNotEmpty ? _book.authors.join(', ') : 'Đang cập nhật'}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white60 : const Color(0xFF475569),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Nhà XB: ${_book.publisher}',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Xuất bản: ${_book.publishedDate}',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // Metadata Info Row (Cards)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildInfoBlock(
                        context, 
                        Icons.star_rounded, 
                        'ĐÁNH GIÁ', 
                        _book.rating > 0 ? '${_book.rating}/5.0' : 'N/A'
                      ),
                      const SizedBox(width: 8),
                      _buildInfoBlock(
                        context, 
                        Icons.auto_stories_rounded, 
                        'SỐ TRANG', 
                        _book.pageCount > 0 ? '${_book.pageCount}' : 'N/A'
                      ),
                      const SizedBox(width: 8),
                      _buildInfoBlock(
                        context, 
                        Icons.language_rounded, 
                        'NGÔN NGỮ', 
                        _book.language.trim().isNotEmpty ? _book.language.toUpperCase() : 'N/A'
                      ),
                      const SizedBox(width: 8),
                      _buildInfoBlock(
                        context, 
                        Icons.source_rounded, 
                        'NGUỒN', 
                        _book.publisher == 'TruyenFull' ? 'Truyện Chữ' : 'Google'
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  if (_isLoadingTruyenFullDetails)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 20.0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 16, 
                              height: 16, 
                              child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).primaryColor)
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Đang tải thêm chi tiết...',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  
                  // Description Section
                  Text(
                    'Giới thiệu sách',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _book.description.trim().isNotEmpty
                        ? _book.description
                        : 'Chưa có mô tả cho cuốn sách này.',
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.white70 : const Color(0xFF334155),
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Categories Wrap Section
                  if (_book.categories.isNotEmpty) ...[
                    Text(
                      'Thể loại',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _book.categories.map((cat) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Theme.of(context).primaryColor.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Theme.of(context).primaryColor.withOpacity(0.15),
                            ),
                          ),
                          child: Text(
                            cat,
                            style: TextStyle(
                              color: Theme.of(context).primaryColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 28),
                  ],
                  const SizedBox(height: 100), // Spacing for floating bottom bar
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A).withOpacity(0.8) : Colors.white.withOpacity(0.9),
          border: Border(
            top: BorderSide(
              color: isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF1F5F9),
              width: 1.2,
            ),
          ),
        ),
        child: SafeArea(
          child: Row(
            children: [
              // Favorite button container
              Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: IconButton(
                  onPressed: _toggleFavorite,
                  icon: Icon(
                    _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: _isFavorite ? Colors.redAccent : (isDark ? Colors.white60 : const Color(0xFF475569)),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Start reading gradient button
              Expanded(
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF3B82F6),
                        Color(0xFF6366F1),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF3B82F6).withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _launchPreviewLink,
                    icon: const Icon(Icons.auto_stories_rounded, color: Colors.white, size: 20),
                    label: const Text(
                      'BẮT ĐẦU ĐỌC',
                      style: TextStyle(
                        fontWeight: FontWeight.bold, 
                        letterSpacing: 0.8,
                        color: Colors.white,
                        fontSize: 15,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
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
}
