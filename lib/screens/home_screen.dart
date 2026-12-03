import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/auth_service.dart';
import '../api/google_books_api.dart';
import '../models/book.dart';
import '../utils/theme_provider.dart';
import '../widgets/search_bar.dart';
import '../widgets/shimmer_box.dart';
import 'search_results_screen.dart';
import 'book_detail_screen.dart';

class CategoryItem {
  final String name;
  final String searchKey;
  final IconData icon;

  const CategoryItem({
    required this.name,
    required this.searchKey,
    required this.icon,
  });
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  late Future<List<Book>> _recommendedBooks;
  late CategoryItem _currentRecCategory;

  static const List<CategoryItem> _quickCategories = [
    CategoryItem(name: 'Truyện Hot', searchKey: 'trending', icon: Icons.local_fire_department_outlined),
    CategoryItem(name: 'Tiên Hiệp', searchKey: 'xianxia', icon: Icons.auto_awesome_outlined),
    CategoryItem(name: 'Kiếm Hiệp', searchKey: 'wuxia', icon: Icons.sports_martial_arts_outlined),
    CategoryItem(name: 'Ngôn Tình', searchKey: 'romance', icon: Icons.favorite_border_rounded),
    CategoryItem(name: 'Huyền Huyễn', searchKey: 'fantasy', icon: Icons.auto_fix_high_outlined),
    CategoryItem(name: 'Trinh Thám', searchKey: 'mystery', icon: Icons.search_rounded),
    CategoryItem(name: 'Khoa Huyễn', searchKey: 'science fiction', icon: Icons.rocket_launch_outlined),
    CategoryItem(name: 'Lịch Sử', searchKey: 'history', icon: Icons.account_balance_outlined),
    CategoryItem(name: 'Truyện Ngắn', searchKey: 'short stories', icon: Icons.short_text_rounded),
    CategoryItem(name: 'Truyện tranh', searchKey: 'comics', icon: Icons.palette_outlined),
  ];

  static const List<Map<String, String>> _curatedCollections = [
    {
      'title': 'Kinh điển & Văn học',
      'subtitle': 'Những tác phẩm vượt thời gian',
      'query': 'classic literature',
      'key': 'literature',
    },
    {
      'title': 'Phát triển bản thân',
      'subtitle': 'Tư duy, thói quen và kỹ năng sống',
      'query': 'self improvement',
      'key': 'self-help',
    },
    {
      'title': 'Truyện Full đã hoàn',
      'subtitle': 'Đọc trọn bộ không cần chờ chương',
      'query': 'Truyện Full',
      'key': 'completed',
    },
    {
      'title': 'Công nghệ & Khoa học',
      'subtitle': 'Khám phá tri thức hiện đại',
      'query': 'technology science',
      'key': 'science',
    },
  ];

  @override
  void initState() {
    super.initState();
    _currentRecCategory = _pickRandomCategory();
    _recommendedBooks = _fetchRecommendedBooks(_currentRecCategory);
  }

  CategoryItem _pickRandomCategory() {
    return _quickCategories[DateTime.now().millisecond % _quickCategories.length];
  }

  Future<List<Book>> _fetchRecommendedBooks(CategoryItem cat) {
    return GoogleBooksApi().searchBooks('subject:${cat.searchKey}', maxResults: 12);
  }

  void _refreshRecommendations() {
    setState(() {
      final next = _quickCategories[
          (_quickCategories.indexOf(_currentRecCategory) + 1) % _quickCategories.length];
      _currentRecCategory = next;
      _recommendedBooks = _fetchRecommendedBooks(next);
    });
  }

  String _timeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Chào buổi sáng';
    if (hour < 18) return 'Chào buổi chiều';
    return 'Chào buổi tối';
  }

  void _onSearch(String query, {String? categoryKey}) {
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) return;

    String? finalCategoryKey = categoryKey;
    String displayQuery = trimmedQuery;

    if (trimmedQuery.toLowerCase().startsWith('genre:')) {
      displayQuery = trimmedQuery.substring(6).trim();
      final matched = _quickCategories.where(
        (c) => c.name.toLowerCase() == displayQuery.toLowerCase(),
      );
      finalCategoryKey = matched.isNotEmpty ? matched.first.searchKey : displayQuery;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SearchResultsScreen(
          query: displayQuery,
          categorySearchKey: finalCategoryKey,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary(isDark),
          onRefresh: () async => _refreshRecommendations(),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(auth, themeProvider, isDark),
                const SizedBox(height: 20),
                CustomSearchBar(
                  controller: _searchController,
                  onSearch: (q) => _onSearch(q),
                  hintText: 'Tìm tên sách, tác giả hoặc genre:Thể loại...',
                ),
                const SizedBox(height: 24),
                _buildQuickCategories(isDark),
                const SizedBox(height: 28),
                _buildRecommendationsSection(isDark),
                const SizedBox(height: 28),
                _buildCuratedCollections(isDark),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AuthService auth, ThemeProvider themeProvider, bool isDark) {
    final rawName = auth.user?.displayName?.trim();
    final name = (auth.isLoggedIn && rawName != null && rawName.isNotEmpty)
        ? rawName
        : 'bạn đọc';
    final photoUrl = auth.user?.photoURL?.trim() ?? '';
    final hasPhoto = photoUrl.isNotEmpty;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _timeGreeting(),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted(isDark),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Chào, $name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary(isDark),
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: isDark ? 'Chuyển sang chế độ sáng' : 'Chuyển sang chế độ tối',
          onPressed: themeProvider.toggleTheme,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface(isDark),
            side: BorderSide(color: AppColors.border(isDark)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          icon: Icon(
            isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            size: 20,
            color: AppColors.textPrimary(isDark),
          ),
        ),
        const SizedBox(width: 10),
        CircleAvatar(
          radius: 20,
          backgroundColor: AppColors.primarySoft(isDark),
          backgroundImage: hasPhoto ? NetworkImage(photoUrl) : null,
          onBackgroundImageError: hasPhoto ? (_, __) {} : null,
          child: !hasPhoto
              ? Icon(Icons.person_rounded, size: 20, color: AppColors.primary(isDark))
              : null,
        ),
      ],
    );
  }

  Widget _buildQuickCategories(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Chủ đề phổ biến',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary(isDark),
                letterSpacing: -0.2,
              ),
            ),
            Text(
              'Kéo để xem thêm',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textMuted(isDark),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _quickCategories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final cat = _quickCategories[index];
              return ActionChip(
                avatar: Icon(cat.icon, size: 16, color: AppColors.primary(isDark)),
                label: Text(cat.name),
                labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary(isDark),
                ),
                backgroundColor: AppColors.surface(isDark),
                side: BorderSide(color: AppColors.border(isDark)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onPressed: () => _onSearch(cat.name, categoryKey: cat.searchKey),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRecommendationsSection(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Gợi ý hôm nay',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary(isDark),
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Chủ đề: ${_currentRecCategory.name}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textMuted(isDark),
                    ),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: _refreshRecommendations,
              icon: Icon(Icons.refresh_rounded, size: 17, color: AppColors.primary(isDark)),
              label: Text(
                'Đổi gợi ý',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary(isDark),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 252,
          child: FutureBuilder<List<Book>>(
            future: _recommendedBooks,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const BookPosterRowSkeleton();
              }
              if (snapshot.hasError) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface(isDark),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border(isDark)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.wifi_off_rounded, size: 32, color: AppColors.textMuted(isDark)),
                      const SizedBox(height: 10),
                      Text(
                        'Không thể tải gợi ý sách lúc này.',
                        style: TextStyle(color: AppColors.textSecondary(isDark)),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _refreshRecommendations,
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('Thử lại'),
                      ),
                    ],
                  ),
                );
              }

              final books = snapshot.data ?? [];
              if (books.isEmpty) {
                return Center(
                  child: Text(
                    'Chưa có gợi ý cho chủ đề này.',
                    style: TextStyle(color: AppColors.textMuted(isDark)),
                  ),
                );
              }

              return ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: books.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (context, index) => _buildPosterCard(books[index], isDark),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPosterCard(Book book, bool isDark) {
    return SizedBox(
      width: 126,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => BookDetailScreen(book: book)),
        ),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Hero(
              tag: 'book_cover_${book.id}',
              child: Container(
                width: 126,
                height: 184,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(isDark ? 0.4 : 0.14),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: book.thumbnail.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: book.thumbnail,
                          width: 126,
                          height: 184,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => const ShimmerBox(
                            width: 126,
                            height: 184,
                            borderRadius: 12,
                          ),
                          errorWidget: (_, __, ___) => _posterFallback(isDark),
                        )
                      : _posterFallback(isDark),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary(isDark),
                height: 1.25,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              book.authors.isNotEmpty ? book.authors.first : 'Không rõ tác giả',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                color: AppColors.textMuted(isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _posterFallback(bool isDark) {
    return Container(
      width: 126,
      height: 184,
      color: AppColors.surfaceAlt(isDark),
      child: Icon(Icons.menu_book_rounded, size: 32, color: AppColors.textMuted(isDark)),
    );
  }

  Widget _buildCuratedCollections(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bộ sưu tập chọn lọc',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary(isDark),
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 98,
          ),
          itemCount: _curatedCollections.length,
          itemBuilder: (context, index) {
            final item = _curatedCollections[index];
            return InkWell(
              onTap: () => _onSearch(item['query']!, categoryKey: item['key']),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface(isDark),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border(isDark)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item['title']!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary(isDark),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item['subtitle']!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary(isDark),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
