import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/auth_service.dart';
import '../widgets/search_bar.dart';
import '../models/book.dart';
import '../api/google_books_api.dart';
import 'search_results_screen.dart';
import 'book_detail_screen.dart';

class CategoryItem {
  final String name;
  final String searchKey;
  CategoryItem({required this.name, required this.searchKey});
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeInAnimation;
  final TextEditingController _searchController = TextEditingController();

  Future<List<Book>>? _recommendedBooks;

  // DANH SÁCH 55+ THỂ LOẠI CHUẨN XÁC
  final List<CategoryItem> _categories = [
    CategoryItem(name: 'Truyện tranh', searchKey: 'comics'),
    CategoryItem(name: 'Truyện mới cập nhật', searchKey: 'new updates'),
    CategoryItem(name: 'Truyện Hot', searchKey: 'trending'),
    CategoryItem(name: 'Truyện Full', searchKey: 'completed'),
    CategoryItem(name: 'Tiên Hiệp Hay', searchKey: 'best xianxia'),
    CategoryItem(name: 'Kiếm Hiệp Hay', searchKey: 'best wuxia'),
    CategoryItem(name: 'Truyện Teen Hay', searchKey: 'best teen fiction'),
    CategoryItem(name: 'Ngôn Tình Hay', searchKey: 'best romance'),
    CategoryItem(name: 'Ngôn Tình Ngược', searchKey: 'sad romance'),
    CategoryItem(name: 'Ngôn Tình Sủng', searchKey: 'sweet romance'),
    CategoryItem(name: 'Ngôn Tình Hài', searchKey: 'romance comedy'),
    CategoryItem(name: 'Đam Mỹ Hài', searchKey: 'bl comedy'),
    CategoryItem(name: 'Đam Mỹ Hay', searchKey: 'best bl'),
    CategoryItem(name: 'Truyện Hay', searchKey: 'popular novels'),
    CategoryItem(name: 'Tiên Hiệp', searchKey: 'xianxia'),
    CategoryItem(name: 'Kiếm Hiệp', searchKey: 'wuxia'),
    CategoryItem(name: 'Ngôn Tình', searchKey: 'romance'),
    CategoryItem(name: 'Đam Mỹ', searchKey: 'bl romance'),
    CategoryItem(name: 'Quan Trường', searchKey: 'officialdom'),
    CategoryItem(name: 'Võng Du', searchKey: 'gaming'),
    CategoryItem(name: 'Khoa Huyễn', searchKey: 'science fiction'),
    CategoryItem(name: 'Hệ Thống', searchKey: 'litrpg'),
    CategoryItem(name: 'Huyền Huyễn', searchKey: 'high fantasy'),
    CategoryItem(name: 'Dị Giới', searchKey: 'isekai'),
    CategoryItem(name: 'Dị Năng', searchKey: 'superpower'),
    CategoryItem(name: 'Sắc', searchKey: 'erotica'),
    CategoryItem(name: 'Quân Sự', searchKey: 'military'),
    CategoryItem(name: 'Lịch Sử', searchKey: 'history'),
    CategoryItem(name: 'Xuyên Không', searchKey: 'reincarnation'),
    CategoryItem(name: 'Xuyên Nhanh', searchKey: 'fast travel'),
    CategoryItem(name: 'Trọng Sinh', searchKey: 'rebirth'),
    CategoryItem(name: 'Trinh Thám', searchKey: 'mystery'),
    CategoryItem(name: 'Thám Hiểm', searchKey: 'adventure'),
    CategoryItem(name: 'Linh Dị', searchKey: 'ghost story'),
    CategoryItem(name: 'Ngược', searchKey: 'angst'),
    CategoryItem(name: 'Sủng', searchKey: 'sweet love'),
    CategoryItem(name: 'Cung Đấu', searchKey: 'palace conflict'),
    CategoryItem(name: 'Nữ Cường', searchKey: 'strong female lead'),
    CategoryItem(name: 'Gia Đấu', searchKey: 'family conflict'),
    CategoryItem(name: 'Đông Phương', searchKey: 'eastern'),
    CategoryItem(name: 'Đô Thị', searchKey: 'urban'),
    CategoryItem(name: 'Bách Hợp', searchKey: 'gl romance'),
    CategoryItem(name: 'Hài Hước', searchKey: 'humor'),
    CategoryItem(name: 'Điền Văn', searchKey: 'farming life'),
    CategoryItem(name: 'Cổ Đại', searchKey: 'ancient'),
    CategoryItem(name: 'Mạt Thế', searchKey: 'apocalypse'),
    CategoryItem(name: 'Truyện Teen', searchKey: 'teen fiction'),
    CategoryItem(name: 'Phương Tây', searchKey: 'western'),
    CategoryItem(name: 'Nữ Phụ', searchKey: 'supporting lead'),
    CategoryItem(name: 'Light Novel', searchKey: 'light novel'),
    CategoryItem(name: 'Việt Nam', searchKey: 'vietnamese'),
    CategoryItem(name: 'Đoản Văn', searchKey: 'flash fiction'),
    CategoryItem(name: 'Review sách', searchKey: 'book review'),
    CategoryItem(name: 'Truyện Ngắn', searchKey: 'short stories'),
    CategoryItem(name: 'Khác', searchKey: 'general'),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
    _fadeInAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic));
    _animationController.forward();
    _recommendedBooks = _fetchRecommendedBooks();
  }

  Future<List<Book>> _fetchRecommendedBooks() {
    final cat = _categories[DateTime.now().millisecond % _categories.length];
    return GoogleBooksApi().searchBooks('subject:${cat.searchKey}');
  }

  void _refreshRecommendations() {
    setState(() {
      _recommendedBooks = _fetchRecommendedBooks();
    });
  }

  void _onSearch(String query, {String? categoryKey}) {
    String trimmedQuery = query.trim();
    if (trimmedQuery.isNotEmpty) {
      String? finalCategoryKey = categoryKey;
      String displayQuery = trimmedQuery;

      if (trimmedQuery.toLowerCase().startsWith('genre:')) {
        displayQuery = trimmedQuery.substring(6).trim();
        finalCategoryKey = _categories.firstWhere(
          (c) => c.name.toLowerCase() == displayQuery.toLowerCase(),
          orElse: () => CategoryItem(name: displayQuery, searchKey: displayQuery)
        ).searchKey;
      }

      Navigator.push(context, MaterialPageRoute(
        builder: (context) => SearchResultsScreen(
          query: displayQuery, 
          categorySearchKey: finalCategoryKey
        )
      ));
    }
  }



  Color _getTextColor(int index, {bool isDark = false}) {
    final colors = isDark
        ? [
            Colors.blue.shade300, Colors.pink.shade300, Colors.green.shade300,
            Colors.orange.shade300, Colors.purple.shade300, Colors.teal.shade300,
            Colors.indigo.shade300, Colors.red.shade300,
          ]
        : [
            Colors.blue.shade700, Colors.pink.shade700, Colors.green.shade700,
            Colors.orange.shade700, Colors.purple.shade700, Colors.teal.shade700,
            Colors.indigo.shade700, Colors.red.shade700,
          ];
    return colors[index % colors.length];
  }

  @override
  void dispose() {
    _animationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    return Scaffold(
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeInAnimation,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(auth),
                const SizedBox(height: 24),
                CustomSearchBar(
                  controller: _searchController, 
                  onSearch: (q) => _onSearch(q), 
                  hintText: 'Tìm truyện, sách hoặc genre:Thể loại'
                ),
                const SizedBox(height: 32),
                _buildCategoriesGrid(),
                const SizedBox(height: 32),
                _buildRecommendationsSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AuthService auth) {
    final rawName = auth.user?.displayName?.trim();
    final greeting = (auth.isLoggedIn && rawName != null && rawName.isNotEmpty)
        ? 'Chào, $rawName'
        : 'Chào bạn!';
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Khám phá ngay', style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
              Text(
                greeting,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        const CircleAvatar(radius: 24, backgroundColor: Colors.blueAccent, child: Icon(Icons.person, color: Colors.white)),
      ],
    );
  }

  IconData _getCategoryIcon(String key) {
    switch (key.toLowerCase()) {
      case 'comics':
        return Icons.color_lens_outlined;
      case 'new updates':
        return Icons.fiber_new_outlined;
      case 'trending':
        return Icons.local_fire_department_outlined;
      case 'completed':
        return Icons.assignment_turned_in_outlined;
      case 'best xianxia':
      case 'xianxia':
        return Icons.auto_awesome_outlined;
      case 'best wuxia':
      case 'wuxia':
        return Icons.sports_martial_arts_outlined;
      case 'best teen fiction':
      case 'teen fiction':
        return Icons.face_outlined;
      case 'best romance':
      case 'romance':
        return Icons.favorite_border_rounded;
      default:
        return Icons.menu_book_outlined;
    }
  }

  Widget _buildCategoriesGrid() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Thể loại hot',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.blueGrey.shade900,
              ),
            ),
            InkWell(
              onTap: _showAllCategoriesSheet,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  'Xem tất cả',
                  style: TextStyle(
                    color: Theme.of(context).primaryColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 102,
          ),
          itemCount: 8,
          itemBuilder: (context, index) {
            final cat = _categories[index];
            final textColor = _getTextColor(index, isDark: isDark);
            final iconBgColor = textColor.withOpacity(isDark ? 0.15 : 0.08);
            final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;

            return InkWell(
              onTap: () => _onSearch(cat.name, categoryKey: cat.searchKey),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? Colors.white.withOpacity(0.05) : Colors.blueGrey.shade100,
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isDark ? Colors.black.withOpacity(0.1) : Colors.black.withOpacity(0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    )
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: iconBgColor,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _getCategoryIcon(cat.searchKey),
                        color: textColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      cat.name,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isDark ? const Color(0xE6FFFFFF) : Colors.blueGrey.shade800,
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

  void _showAllCategoriesSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(
            color: isDark ? Colors.white.withOpacity(0.08) : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Tất cả 55+ Thể loại',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.blueGrey.shade900,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: isDark ? Colors.white38 : Colors.grey),
                    onPressed: () => Navigator.pop(context),
                  )
                ],
              ),
            ),
            Divider(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade200, height: 1),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(20),
                physics: const BouncingScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 3.5,
                ),
                itemCount: _categories.length,
                itemBuilder: (context, index) {
                  final cat = _categories[index];
                  return InkWell(
                    onTap: () {
                      Navigator.pop(context);
                      _onSearch(cat.name, categoryKey: cat.searchKey);
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark ? Colors.white.withOpacity(0.05) : Colors.blueGrey.shade100,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isDark ? Colors.black.withOpacity(0.1) : Colors.black.withOpacity(0.02),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          )
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _getCategoryIcon(cat.searchKey),
                            color: Theme.of(context).primaryColor,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              cat.name,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: isDark ? const Color(0xE6FFFFFF) : Colors.blueGrey.shade800,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendationsSection() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Gợi ý hôm nay',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.blueGrey.shade900,
              ),
            ),
            IconButton(
              icon: Icon(Icons.refresh_rounded, color: Theme.of(context).primaryColor),
              onPressed: _refreshRecommendations,
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 220,
          child: FutureBuilder<List<Book>>(
            future: _recommendedBooks,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Không thể tải gợi ý sách.'),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: _refreshRecommendations,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Thử lại'),
                      ),
                    ],
                  ),
                );
              }
              final books = snapshot.data ?? [];
              if (books.isEmpty) {
                return const Center(child: Text('Không có gợi ý hôm nay.'));
              }
              return ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: books.length,
                itemBuilder: (context, index) => _buildBookCard(books[index]),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBookCard(Book book) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 120,
      margin: const EdgeInsets.only(right: 16),
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => BookDetailScreen(book: book))),
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: isDark ? Colors.black.withOpacity(0.3) : Colors.black.withOpacity(0.12),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: book.thumbnail.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: book.thumbnail,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholder: (c, u) => Container(
                            color: isDark ? const Color(0xFF1E293B) : Colors.grey[200],
                            child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                          ),
                          errorWidget: (c, u, e) => Container(
                            color: isDark ? const Color(0xFF1E293B) : Colors.grey[200],
                            child: const Icon(Icons.book_rounded, color: Colors.grey),
                          ),
                        )
                      : Container(
                          width: double.infinity,
                          color: isDark ? const Color(0xFF1E293B) : Colors.grey[200],
                          child: const Icon(Icons.book_rounded, color: Colors.grey),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              book.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isDark ? const Color(0xE6FFFFFF) : const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              book.authors.isNotEmpty ? book.authors.first : 'Đang cập nhật',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
