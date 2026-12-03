import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../api/google_books_api.dart';
import '../api/truyenfull_scraper.dart';
import '../models/book.dart';
import '../services/database_service.dart';
import '../utils/theme_provider.dart';
import '../widgets/book_card.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/shimmer_box.dart';
import 'book_detail_screen.dart';

enum _SourceFilter { all, google, truyenFull }

class SearchResultsScreen extends StatefulWidget {
  final String query;
  final String? categorySearchKey;

  const SearchResultsScreen({
    Key? key,
    required this.query,
    this.categorySearchKey,
  }) : super(key: key);

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  final GoogleBooksApi _googleApi = GoogleBooksApi();
  final TruyenFullScraper _truyenFullScraper = TruyenFullScraper();
  final DatabaseService _databaseService = DatabaseService();
  final ScrollController _scrollController = ScrollController();
  late final TextEditingController _searchController;

  late String _currentQuery;
  String? _currentCategoryKey;

  List<Book> _allBooks = [];
  List<Book> _filteredBooks = [];
  _SourceFilter _sourceFilter = _SourceFilter.all;
  String? _selectedCategory;
  bool _isGridView = false;

  bool _isInitialLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;

  int _googleStartIndex = 0;
  int _truyenPage = 1;
  bool _googleExhausted = false;
  bool _truyenExhausted = false;
  int _requestId = 0;

  static const List<String> _categories = [
    'Tiên Hiệp',
    'Kiếm Hiệp',
    'Ngôn Tình',
    'Đô Thị',
    'Huyền Huyễn',
    'Trinh Thám',
    'Khoa Huyễn',
    'Lịch Sử',
    'Fiction',
    'Fantasy',
    'Romance',
    'Business',
    'Science',
  ];

  @override
  void initState() {
    super.initState();
    _currentQuery = widget.query;
    _currentCategoryKey = widget.categorySearchKey;
    _searchController = TextEditingController(text: _currentQuery);
    _scrollController.addListener(_onScroll);
    _loadInitial();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasMore || _isLoadingMore || _isInitialLoading || _selectedCategory != null) {
      return;
    }
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 240) {
      _loadMore();
    }
  }

  void _updateFilteredBooks() {
    _filteredBooks = _allBooks.where((book) {
      if (_sourceFilter == _SourceFilter.google && book.publisher == 'TruyenFull') {
        return false;
      }
      if (_sourceFilter == _SourceFilter.truyenFull && book.publisher != 'TruyenFull') {
        return false;
      }
      if (_selectedCategory != null) {
        final matchCat = book.categories.any(
          (cat) => cat.toLowerCase().contains(_selectedCategory!.toLowerCase()),
        );
        if (!matchCat) return false;
      }
      return true;
    }).toList();
  }

  void _submitNewSearch(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    _currentQuery = trimmed;
    _currentCategoryKey = null;
    _selectedCategory = null;
    _sourceFilter = _SourceFilter.all;
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    final int currentRequest = ++_requestId;
    setState(() {
      _isInitialLoading = true;
      _errorMessage = null;
      _allBooks = [];
      _filteredBooks = [];
      _googleStartIndex = 0;
      _truyenPage = 1;
      _googleExhausted = false;
      _truyenExhausted = false;
      _hasMore = true;
    });

    try {
      String googleQuery = _currentQuery;
      final bool isGenreSearch = _currentCategoryKey != null;
      if (isGenreSearch) {
        googleQuery = 'subject:$_currentCategoryKey';
      }

      bool googleFailed = false;
      bool truyenFailed = false;

      final results = await Future.wait([
        _googleApi.searchBooks(googleQuery, startIndex: 0, maxResults: 20).catchError((e) {
          googleFailed = true;
          debugPrint('Google Books error: $e');
          return <Book>[];
        }),
        _truyenFullScraper
            .searchBooks(
              _currentQuery,
              page: 1,
              isGenre: isGenreSearch,
              categorySearchKey: _currentCategoryKey,
            )
            .catchError((e) {
          truyenFailed = true;
          debugPrint('TruyenFull error: $e');
          return <Book>[];
        }),
      ]);

      if (!mounted || currentRequest != _requestId) return;

      final List<Book> googleBooks = results[0];
      final List<Book> truyenBooks = results[1];

      if (googleFailed && truyenFailed) {
        setState(() {
          _errorMessage = 'Không thể tải dữ liệu sách. Vui lòng kiểm tra kết nối mạng và thử lại.';
        });
        return;
      }

      final List<Book> merged = [];
      final Set<String> seenIds = {};
      int i = 0, j = 0;
      while (i < googleBooks.length || j < truyenBooks.length) {
        if (i < googleBooks.length) {
          final b = googleBooks[i++];
          if (b.id.isEmpty || seenIds.add(b.id)) merged.add(b);
        }
        if (j < truyenBooks.length) {
          final b = truyenBooks[j++];
          if (b.id.isEmpty || seenIds.add(b.id)) merged.add(b);
        }
      }

      _googleStartIndex = googleBooks.length;
      _truyenPage = 2;
      _googleExhausted = googleBooks.isEmpty || googleBooks.length < 20;
      _truyenExhausted = truyenBooks.isEmpty;

      setState(() {
        _allBooks = merged;
        _updateFilteredBooks();
        _hasMore = !_googleExhausted || !_truyenExhausted;
      });

      try {
        await _databaseService.saveSearchHistory(_currentQuery, _allBooks.length);
      } catch (e) {
        debugPrint('Error saving search history: $e');
      }
    } catch (e) {
      if (mounted && currentRequest == _requestId) {
        setState(() => _errorMessage = e.toString());
      }
    } finally {
      if (mounted && currentRequest == _requestId) {
        setState(() => _isInitialLoading = false);
      }
    }
  }

  Future<void> _loadMore() async {
    if (!_hasMore || _isLoadingMore || _isInitialLoading) return;
    final int currentRequest = _requestId;
    setState(() => _isLoadingMore = true);

    try {
      String googleQuery = _currentQuery;
      final bool isGenreSearch = _currentCategoryKey != null;
      if (isGenreSearch) googleQuery = 'subject:$_currentCategoryKey';

      final List<Book> nextBatch = [];
      final List<Future<List<Book>>> futures = [];
      final bool fetchGoogle = !_googleExhausted;
      final bool fetchTruyen = !_truyenExhausted;

      if (fetchGoogle) {
        futures.add(_googleApi.searchBooks(googleQuery, startIndex: _googleStartIndex, maxResults: 15));
      }
      if (fetchTruyen) {
        futures.add(_truyenFullScraper.searchBooks(
          _currentQuery,
          page: _truyenPage,
          isGenre: isGenreSearch,
          categorySearchKey: _currentCategoryKey,
        ));
      }

      final results = await Future.wait(futures.map((f) => f.catchError((e) => <Book>[])));
      if (!mounted || currentRequest != _requestId) return;

      int resultIdx = 0;
      if (fetchGoogle) {
        final books = results[resultIdx++];
        nextBatch.addAll(books);
        _googleStartIndex += books.length;
        if (books.length < 15) _googleExhausted = true;
      }
      if (fetchTruyen) {
        final books = results[resultIdx++];
        nextBatch.addAll(books);
        _truyenPage++;
        if (books.isEmpty) _truyenExhausted = true;
      }

      final existingIds = _allBooks.map((b) => b.id).where((id) => id.isNotEmpty).toSet();
      final uniqueNew = nextBatch.where((b) => b.id.isEmpty || existingIds.add(b.id)).toList();

      setState(() {
        if (uniqueNew.isNotEmpty) {
          _allBooks.addAll(uniqueNew);
          _updateFilteredBooks();
        }
        _hasMore = !_googleExhausted || !_truyenExhausted;
      });
    } finally {
      if (mounted && currentRequest == _requestId) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: AppBar(
        backgroundColor: AppColors.bg(isDark),
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 4),
          child: SizedBox(
            height: 42,
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: _submitNewSearch,
              style: TextStyle(fontSize: 14.5, color: AppColors.textPrimary(isDark)),
              decoration: InputDecoration(
                hintText: 'Tìm kiếm sách, truyện...',
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
                filled: true,
                fillColor: AppColors.surface(isDark),
                suffixIcon: IconButton(
                  icon: Icon(Icons.search_rounded, size: 20, color: AppColors.primary(isDark)),
                  onPressed: () => _submitNewSearch(_searchController.text),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.border(isDark)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.border(isDark)),
                ),
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: _isGridView ? 'Xem dạng danh sách' : 'Xem dạng lưới',
            icon: Icon(
              _isGridView ? Icons.view_list_rounded : Icons.grid_view_rounded,
              color: AppColors.textPrimary(isDark),
            ),
            onPressed: () => setState(() => _isGridView = !_isGridView),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterStrip(isDark),
          if (!_isInitialLoading && _errorMessage == null && _filteredBooks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Row(
                children: [
                  Text(
                    'Tìm thấy ${_filteredBooks.length} kết quả',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted(isDark),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(child: _buildBody(isDark)),
        ],
      ),
    );
  }

  Widget _buildFilterStrip(bool isDark) {
    final primary = AppColors.primary(isDark);

    return Container(
      padding: const EdgeInsets.only(top: 6, bottom: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border(isDark))),
      ),
      child: Column(
        children: [
          // Lọc nguồn
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildSourceChip('Tất cả', _SourceFilter.all, isDark, primary),
                const SizedBox(width: 8),
                _buildSourceChip('Google Books', _SourceFilter.google, isDark, primary),
                const SizedBox(width: 8),
                _buildSourceChip('Truyện Chữ', _SourceFilter.truyenFull, isDark, primary),
                const SizedBox(width: 12),
                ..._categories.map((cat) {
                  final selected = _selectedCategory == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat),
                      selected: selected,
                      showCheckmark: false,
                      selectedColor: AppColors.primarySoft(isDark),
                      backgroundColor: AppColors.surface(isDark),
                      side: BorderSide(
                        color: selected ? primary : AppColors.border(isDark),
                      ),
                      labelStyle: TextStyle(
                        fontSize: 12.5,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? primary : AppColors.textSecondary(isDark),
                      ),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      onSelected: (val) {
                        setState(() {
                          _selectedCategory = val ? cat : null;
                          _updateFilteredBooks();
                        });
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSourceChip(String label, _SourceFilter filter, bool isDark, Color primary) {
    final selected = _sourceFilter == filter;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: primary,
      backgroundColor: AppColors.surface(isDark),
      side: BorderSide(color: selected ? primary : AppColors.border(isDark)),
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: selected
            ? (isDark ? const Color(0xFF1C1917) : Colors.white)
            : AppColors.textPrimary(isDark),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      onSelected: (_) {
        setState(() {
          _sourceFilter = filter;
          _updateFilteredBooks();
        });
      },
    );
  }

  Widget _buildBody(bool isDark) {
    if (_isInitialLoading) {
      return const BookListSkeleton();
    }

    if (_errorMessage != null) {
      return AppEmptyState(
        icon: Icons.wifi_off_rounded,
        iconColor: AppColors.danger,
        title: 'Không thể tải kết quả',
        message: _errorMessage!,
        actionLabel: 'Thử lại',
        onAction: _loadInitial,
      );
    }

    if (_filteredBooks.isEmpty) {
      final hasFilter = _selectedCategory != null || _sourceFilter != _SourceFilter.all;
      return AppEmptyState(
        icon: hasFilter ? Icons.filter_list_off_rounded : Icons.search_off_rounded,
        title: 'Không tìm thấy sách',
        message: hasFilter
            ? 'Không có cuốn sách nào khớp với bộ lọc hiện tại.'
            : 'Không tìm thấy kết quả nào cho "$_currentQuery". Hãy thử từ khóa khác.',
        actionLabel: hasFilter ? 'Xóa bộ lọc' : 'Thử lại',
        onAction: hasFilter
            ? () {
                setState(() {
                  _selectedCategory = null;
                  _sourceFilter = _SourceFilter.all;
                  _updateFilteredBooks();
                });
              }
            : _loadInitial,
      );
    }

    if (_isGridView) {
      return GridView.builder(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 0.58,
        ),
        itemCount: _filteredBooks.length,
        itemBuilder: (context, index) => _buildGridCard(_filteredBooks[index], isDark),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(top: 6, bottom: 24),
      itemCount: _filteredBooks.length + (_hasMore && _selectedCategory == null ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _filteredBooks.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: _isLoadingMore
                  ? SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.primary(isDark),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          );
        }
        final book = _filteredBooks[index];
        return BookCard(
          book: book,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => BookDetailScreen(book: book)),
          ),
        );
      },
    );
  }

  Widget _buildGridCard(Book book, bool isDark) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => BookDetailScreen(book: book)),
      ),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface(isDark),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border(isDark)),
        ),
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: book.thumbnail.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: book.thumbnail,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => Container(
                          color: AppColors.surfaceAlt(isDark),
                          child: Icon(Icons.menu_book_rounded, color: AppColors.textMuted(isDark)),
                        ),
                      )
                    : Container(
                        width: double.infinity,
                        color: AppColors.surfaceAlt(isDark),
                        child: Icon(Icons.menu_book_rounded, color: AppColors.textMuted(isDark)),
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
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
              style: TextStyle(fontSize: 11.5, color: AppColors.textMuted(isDark)),
            ),
          ],
        ),
      ),
    );
  }
}
