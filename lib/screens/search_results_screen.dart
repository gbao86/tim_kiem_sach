import 'package:flutter/material.dart';
import '../api/google_books_api.dart';
import '../api/truyenfull_scraper.dart';
import '../models/book.dart';
import '../services/database_service.dart';
import '../widgets/book_card.dart';
import '../widgets/loading_indicator.dart';
import 'book_detail_screen.dart';

class SearchResultsScreen extends StatefulWidget {
  final String query;
  final String? categorySearchKey;

  const SearchResultsScreen({super.key, required this.query, this.categorySearchKey});

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  final GoogleBooksApi _googleApi = GoogleBooksApi();
  final TruyenFullScraper _truyenFullScraper = TruyenFullScraper();
  
  final DatabaseService _databaseService = DatabaseService();
  final ScrollController _scrollController = ScrollController();

  List<Book> _allBooks = [];
  List<Book> _filteredBooks = [];

  String? _selectedCategory;

  final List<String> _quickFilterCategories = [
    'Tiên Hiệp', 'Kiếm Hiệp', 'Ngôn Tình', 'Đam Mỹ', 'Xuyên Không', 'Hệ Thống', 
    'Đô Thị', 'Trinh Thám', 'Kinh Dị', 'Lịch Sử', 'Quân Sự', 'Võng Du', 'Mạt Thế'
  ];

  int _googleStartIndex = 0;
  int _truyenPage = 1;

  bool _googleExhausted = false;
  bool _truyenExhausted = false;

  bool _isInitialLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadInitial();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasMore || _isLoadingMore || _isInitialLoading || _selectedCategory != null) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 240) {
      _loadMore();
    }
  }

  int _requestId = 0;

  void _updateFilteredBooks() {
    if (_selectedCategory == null) {
      _filteredBooks = List.from(_allBooks);
    } else {
      _filteredBooks = _allBooks.where((book) {
        return book.categories.any((cat) =>
            cat.toLowerCase().contains(_selectedCategory!.toLowerCase()));
      }).toList();
    }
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
      String googleQuery = widget.query;
      bool isGenreSearch = widget.categorySearchKey != null;
      String scraperQuery = widget.query;

      if (isGenreSearch) {
        googleQuery = 'subject:${widget.categorySearchKey}';
      }

      bool googleFailed = false;
      bool truyenFailed = false;

      // Tăng maxResults cho Google Books ở lần đầu để đảm bảo nó xuất hiện
      final results = await Future.wait([
        _googleApi.searchBooks(googleQuery, startIndex: 0, maxResults: 20).catchError((e) {
          googleFailed = true;
          debugPrint('Google Books error: $e');
          return <Book>[];
        }),
        _truyenFullScraper
            .searchBooks(
              scraperQuery,
              page: 1,
              isGenre: isGenreSearch,
              categorySearchKey: widget.categorySearchKey,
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

      // Sắp xếp xen kẽ và khử trùng lặp theo book.id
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
        await _databaseService.saveSearchHistory(widget.query, _allBooks.length);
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
      String googleQuery = widget.query;
      bool isGenreSearch = widget.categorySearchKey != null;
      if (isGenreSearch) googleQuery = 'subject:${widget.categorySearchKey}';

      final List<Book> nextBatch = [];

      // Tải song song từ các nguồn chưa cạn kiệt
      final List<Future<List<Book>>> futures = [];
      final bool fetchGoogle = !_googleExhausted;
      final bool fetchTruyen = !_truyenExhausted;

      if (fetchGoogle) {
        futures.add(_googleApi.searchBooks(googleQuery, startIndex: _googleStartIndex, maxResults: 15));
      }
      if (fetchTruyen) {
        futures.add(_truyenFullScraper.searchBooks(
          widget.query,
          page: _truyenPage,
          isGenre: isGenreSearch,
          categorySearchKey: widget.categorySearchKey,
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
      appBar: AppBar(
        title: Text(
          widget.categorySearchKey != null ? 'Thể loại: ${widget.query}' : 'Kết quả: "${widget.query}"',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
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
        bottom: _isInitialLoading ? null : PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Container(
            color: Colors.transparent,
            child: _buildFilterBar(),
          ),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildFilterBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 56,
      padding: const EdgeInsets.only(bottom: 12, top: 4),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _quickFilterCategories.length,
        itemBuilder: (context, index) {
          final category = _quickFilterCategories[index];
          final isSelected = _selectedCategory == category;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(category),
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : (isDark ? Colors.white70 : const Color(0xFF334155)),
              ),
              selected: isSelected,
              selectedColor: isDark ? const Color(0xFF3B82F6) : const Color(0xFF2563EB),
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              shadowColor: Colors.black12,
              elevation: isSelected ? 4 : 0,
              pressElevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: isSelected
                      ? Colors.transparent
                      : (isDark ? Colors.white.withOpacity(0.08) : const Color(0xFFE2E8F0)),
                ),
              ),
              onSelected: (selected) {
                setState(() {
                  _selectedCategory = selected ? category : null;
                  _updateFilteredBooks();
                });
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    if (_isInitialLoading) {
      return const Center(child: LoadingIndicator());
    }
    
    if (_errorMessage != null) {
      return Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isDark ? Colors.redAccent.withOpacity(0.1) : Colors.red.shade100,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  size: 40,
                  color: Colors.redAccent,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Đã xảy ra lỗi',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.redAccent,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _loadInitial,
                icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 18),
                label: const Text('Thử lại', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    
    if (_filteredBooks.isEmpty) {
      final bool hasFilter = _selectedCategory != null;
      return Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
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
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  hasFilter ? Icons.filter_list_off_rounded : Icons.search_off_rounded,
                  size: 48,
                  color: Theme.of(context).primaryColor,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Không tìm thấy sách',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                hasFilter
                    ? 'Không tìm thấy cuốn sách nào khớp với bộ lọc thể loại của bạn.'
                    : 'Không tìm thấy kết quả nào cho "${widget.query}". Hãy thử từ khóa khác.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? Colors.white60 : const Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: hasFilter
                    ? () {
                        setState(() {
                          _selectedCategory = null;
                          _updateFilteredBooks();
                        });
                      }
                    : _loadInitial,
                icon: Icon(
                  hasFilter ? Icons.clear_rounded : Icons.refresh_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                label: Text(
                  hasFilter ? 'Xóa bộ lọc' : 'Thử lại',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(vertical: 12),
      itemCount: _filteredBooks.length + (_hasMore && _selectedCategory == null ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= _filteredBooks.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 20.0),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }
        final book = _filteredBooks[index];
        return BookCard(
          book: book,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => BookDetailScreen(book: book)),
            );
          },
        );
      },
    );
  }
}
