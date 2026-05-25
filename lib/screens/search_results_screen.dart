import 'package:flutter/material.dart';
import '../api/google_books_api.dart';
import '../api/truyenfull_scraper.dart';
import '../api/metruyenchu_scraper.dart';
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
  final MetruyenchuScraper _metruyenchuScraper = MetruyenchuScraper();
  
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
  int _metruyenPage = 1;

  bool _googleExhausted = false;
  bool _truyenExhausted = false;
  bool _metruyenExhausted = false;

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

  void _applyLocalFilter() {
    setState(() {
      if (_selectedCategory == null) {
        _filteredBooks = List.from(_allBooks);
      } else {
        _filteredBooks = _allBooks.where((book) {
          return book.categories.any((cat) => 
            cat.toLowerCase().contains(_selectedCategory!.toLowerCase()));
        }).toList();
      }
    });
  }

  Future<void> _loadInitial() async {
    setState(() {
      _isInitialLoading = true;
      _errorMessage = null;
      _allBooks = [];
      _filteredBooks = [];
      _googleStartIndex = 0;
      _truyenPage = 1;
      _metruyenPage = 1;
      _googleExhausted = false;
      _truyenExhausted = false;
      _metruyenExhausted = false;
      _hasMore = true;
    });

    try {
      String googleQuery = widget.query;
      bool isGenreSearch = widget.categorySearchKey != null;
      String scraperQuery = widget.query;

      if (isGenreSearch) {
        googleQuery = 'subject:${widget.categorySearchKey}';
      }

      // Tăng maxResults cho Google Books ở lần đầu để đảm bảo nó xuất hiện
      final results = await Future.wait([
        _googleApi.searchBooks(googleQuery, startIndex: 0, maxResults: 20).catchError((e) => <Book>[]),
        _truyenFullScraper.searchBooks(scraperQuery, page: 1, isGenre: isGenreSearch).catchError((e) => <Book>[]),
        _metruyenchuScraper.searchBooks(scraperQuery, page: 1, isGenre: isGenreSearch).catchError((e) => <Book>[]),
      ]);

      final List<Book> googleBooks = results[0];
      final List<Book> truyenBooks = results[1];
      final List<Book> metruyenBooks = results[2];

      // Sắp xếp xen kẽ: 1 Sách - 1 Truyện để người dùng thấy đa dạng nguồn ngay lập tức
      final List<Book> merged = [];
      int i = 0, j = 0, k = 0;
      while (i < googleBooks.length || j < truyenBooks.length || k < metruyenBooks.length) {
        if (i < googleBooks.length) merged.add(googleBooks[i++]);
        if (j < truyenBooks.length) merged.add(truyenBooks[j++]);
        if (k < metruyenBooks.length) merged.add(metruyenBooks[k++]);
      }
      
      _googleStartIndex = googleBooks.length;
      _truyenPage = 2;
      _metruyenPage = 2;

      _googleExhausted = googleBooks.isEmpty || googleBooks.length < 20;
      _truyenExhausted = truyenBooks.isEmpty;
      _metruyenExhausted = metruyenBooks.isEmpty;

      // Lần đầu tiên hiển thị toàn bộ 40-50 kết quả thay vì batch size nhỏ
      _allBooks = merged;
      _applyLocalFilter();

      _hasMore = !_googleExhausted || !_truyenExhausted || !_metruyenExhausted;

      try {
        await _databaseService.saveSearchHistory(widget.query, _allBooks.length);
      } catch (e) {
        debugPrint('Error saving search history: $e');
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      if (mounted) {
        setState(() => _isInitialLoading = false);
      }
    }
  }

  Future<void> _loadMore() async {
    if (!_hasMore || _isLoadingMore || _isInitialLoading) return;
    setState(() => _isLoadingMore = true);
    
    try {
      String googleQuery = widget.query;
      bool isGenreSearch = widget.categorySearchKey != null;
      if (isGenreSearch) googleQuery = 'subject:${widget.categorySearchKey}';
      
      final List<Book> nextBatch = [];

      // Tải song song từ các nguồn chưa cạn kiệt
      final List<Future<List<Book>>> futures = [];
      if (!_googleExhausted) futures.add(_googleApi.searchBooks(googleQuery, startIndex: _googleStartIndex, maxResults: 15));
      if (!_truyenExhausted) futures.add(_truyenFullScraper.searchBooks(widget.query, page: _truyenPage, isGenre: isGenreSearch));
      if (!_metruyenExhausted) futures.add(_metruyenchuScraper.searchBooks(widget.query, page: _metruyenPage, isGenre: isGenreSearch));

      final results = await Future.wait(futures.map((f) => f.catchError((e) => <Book>[])));

      int resultIdx = 0;
      if (!_googleExhausted) {
        final books = results[resultIdx++];
        nextBatch.addAll(books);
        _googleStartIndex += books.length;
        if (books.length < 15) _googleExhausted = true;
      }
      if (!_truyenExhausted) {
        final books = results[resultIdx++];
        nextBatch.addAll(books);
        _truyenPage++;
        if (books.isEmpty) _truyenExhausted = true;
      }
      if (!_metruyenExhausted) {
        final books = results[resultIdx++];
        nextBatch.addAll(books);
        _metruyenPage++;
        if (books.isEmpty) _metruyenExhausted = true;
      }

      if (nextBatch.isNotEmpty) {
        _allBooks.addAll(nextBatch);
        _applyLocalFilter();
      }

      _hasMore = !_googleExhausted || !_truyenExhausted || !_metruyenExhausted;
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.categorySearchKey != null ? 'Thể loại: ${widget.query}' : 'Kết quả: "${widget.query}"'),
        elevation: 0,
        bottom: _isInitialLoading ? null : PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: _buildFilterBar(),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      height: 50,
      padding: const EdgeInsets.only(bottom: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _quickFilterCategories.length,
        itemBuilder: (context, index) {
          final category = _quickFilterCategories[index];
          final isSelected = _selectedCategory == category;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(category, style: TextStyle(fontSize: 12, color: isSelected ? Colors.white : Colors.black87)),
              selected: isSelected,
              selectedColor: Colors.blue,
              checkmarkColor: Colors.white,
              onSelected: (selected) {
                setState(() {
                  _selectedCategory = selected ? category : null;
                  _applyLocalFilter();
                });
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody() {
    if (_isInitialLoading) {
      return const Center(child: LoadingIndicator());
    }
    if (_errorMessage != null) {
      return Center(
        child: Padding(padding: const EdgeInsets.all(16.0), child: Text('Lỗi: $_errorMessage')),
      );
    }
    if (_filteredBooks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.filter_list_off, size: 60, color: Colors.grey),
            const SizedBox(height: 16),
            const Text('Không tìm thấy sách phù hợp bộ lọc.'),
            TextButton(
              onPressed: () {
                setState(() {
                  _selectedCategory = null;
                  _applyLocalFilter();
                });
              }, 
              child: const Text('Xóa bộ lọc')
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: _filteredBooks.length + (_hasMore && _selectedCategory == null ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= _filteredBooks.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16.0),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }
        final book = _filteredBooks[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16.0),
          child: BookCard(
            book: book,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => BookDetailScreen(book: book)),
              );
            },
          ),
        );
      },
    );
  }
}
