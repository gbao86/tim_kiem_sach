import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'dart:math';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/analytics.dart';
import '../services/auth_service.dart';
import '../utils/theme_provider.dart';
import '../widgets/loading_indicator.dart';

enum TimeFilter { day, month, year }

class AdminTrafficScreen extends StatefulWidget {
  const AdminTrafficScreen({Key? key}) : super(key: key);

  @override
  _AdminTrafficScreenState createState() => _AdminTrafficScreenState();
}

class _AdminTrafficScreenState extends State<AdminTrafficScreen> {
  bool _isLoading = true;
  bool _isAdmin = false;

  Map<String, String> _userMap = {};
  List<DateTime> _rawTimestamps = [];
  List<Map<String, dynamic>> _allSearchDetails = [];
  List<AnalyticsData> _analytics = [];
  List<Map<String, dynamic>> _favoriteBooks = [];

  TimeFilter _selectedFilter = TimeFilter.day;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    await _checkAdminStatus();
    if (!mounted || !_isAdmin) return;
    await _refreshAllData();
  }

  Future<void> _refreshAllData() async {
    await _fetchUserMap();
    if (!mounted) return;
    await Future.wait([
      _fetchRawAnalyticsData(),
      _fetchFavoriteBooks(),
    ]);
  }

  Future<void> _checkAdminStatus() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final isAdmin = await authService.isAdmin();
    if (mounted) {
      setState(() {
        _isAdmin = isAdmin;
        if (!_isAdmin) {
          _isLoading = false;
        }
      });
    }
  }

  Future<void> _fetchUserMap() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('users').get();
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final name = data['displayName'] as String?;
        final email = data['email'] as String?;
        _userMap[doc.id] = (name != null && name.trim().isNotEmpty) ? name : (email ?? 'Khách');
      }
    } catch (e) {
      debugPrint('Lỗi tải danh sách user: $e');
    }
  }

  Future<void> _fetchRawAnalyticsData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        FirebaseFirestore.instance.collectionGroup('search_history').get(),
        FirebaseFirestore.instance.collection('analytics').get(),
      ]);

      final List<DateTime> timestamps = [];
      final List<Map<String, dynamic>> details = [];

      for (var querySnapshot in results) {
        for (var doc in querySnapshot.docs) {
          final data = doc.data();
          if (data['timestamp'] != null) {
            DateTime? dt;
            if (data['timestamp'] is Timestamp) {
              dt = (data['timestamp'] as Timestamp).toDate();
            } else if (data['timestamp'] is String) {
              try {
                dt = DateTime.parse(data['timestamp'] as String);
              } catch (_) {}
            }

            if (dt != null) {
              timestamps.add(dt);
              String? queryText = data['query'] as String? ?? data['bookTitle'] as String?;
              String userId = data['userId'] as String? ??
                  (doc.reference.parent.parent != null ? doc.reference.parent.parent!.id : '');
              String displayUser = userId.isNotEmpty ? (_userMap[userId] ?? userId) : 'Khách';

              if (queryText != null && queryText.trim().isNotEmpty) {
                details.add({
                  'query': queryText,
                  'timestamp': dt,
                  'userName': displayUser,
                });
              }
            }
          }
        }
      }

      _rawTimestamps = timestamps;
      _allSearchDetails = details;
      _aggregateData();
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _aggregateData() {
    final Map<DateTime, int> groupedCount = {};
    for (var timestamp in _rawTimestamps) {
      DateTime groupKey;
      switch (_selectedFilter) {
        case TimeFilter.year: groupKey = DateTime(timestamp.year); break;
        case TimeFilter.month: groupKey = DateTime(timestamp.year, timestamp.month); break;
        default: groupKey = DateTime(timestamp.year, timestamp.month, timestamp.day); break;
      }
      groupedCount[groupKey] = (groupedCount[groupKey] ?? 0) + 1;
    }

    final list = groupedCount.entries.map((e) => AnalyticsData(id: '', bookId: '', bookTitle: '', searchCount: e.value, timestamp: e.key)).toList();
    list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    if (mounted) setState(() { _analytics = list; _isLoading = false; });
  }

  void _onFilterChanged(TimeFilter filter) {
    if (_selectedFilter != filter) {
      _selectedFilter = filter;
      _aggregateData();
    }
  }

  Future<void> _fetchFavoriteBooks() async {
    try {
      final querySnapshot = await FirebaseFirestore.instance.collectionGroup('favorites').get();
      final List<Map<String, dynamic>> fetchedBooks = [];
      for (var doc in querySnapshot.docs) {
        final data = Map<String, dynamic>.from(doc.data());
        String userId = (data['userId'] as String?) ??
            (doc.reference.parent.parent != null ? doc.reference.parent.parent!.id : '');
        data['userName'] = userId.isNotEmpty ? (_userMap[userId] ?? userId) : 'Khách';
        fetchedBooks.add(data);
      }
      fetchedBooks.sort((a, b) =>
          ((a['title'] as String?) ?? '').toLowerCase().compareTo(((b['title'] as String?) ?? '').toLowerCase()));
      if (mounted) setState(() => _favoriteBooks = fetchedBooks);
    } catch (e) {
      debugPrint('Error fetching favorites: $e');
    }
  }

  String _formatChartDate(DateTime dateTime) {
    switch (_selectedFilter) {
      case TimeFilter.year: return DateFormat('yyyy').format(dateTime);
      case TimeFilter.month: return DateFormat('MM/yy').format(dateTime);
      default: return DateFormat('dd/MM').format(dateTime);
    }
  }

  String _formatListDate(DateTime dateTime) {
    switch (_selectedFilter) {
      case TimeFilter.year: return 'Năm ${DateFormat('yyyy').format(dateTime)}';
      case TimeFilter.month: return 'Tháng ${DateFormat('MM/yyyy').format(dateTime)}';
      default: return DateFormat('dd/MM/yyyy').format(dateTime);
    }
  }

  Future<List<Map<String, dynamic>>> _fetchQueries(DateTime date) async {
    return _allSearchDetails.where((e) {
      final t = e['timestamp'] as DateTime;
      switch (_selectedFilter) {
        case TimeFilter.year:
          return t.year == date.year;
        case TimeFilter.month:
          return t.year == date.year && t.month == date.month;
        case TimeFilter.day:
          return t.year == date.year && t.month == date.month && t.day == date.day;
      }
    }).toList();
  }

  void _showDetailsDialog(DateTime selectedDate) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B).withOpacity(0.85) : Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isDark ? Colors.white.withOpacity(0.08) : const Color(0xFFE2E8F0),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.25),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.person_search_rounded, color: Theme.of(context).primaryColor, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _formatListDate(selectedDate),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.5,
                    ),
                    child: SizedBox(
                      width: double.maxFinite,
                      child: FutureBuilder<List<Map<String, dynamic>>>(
                        future: _fetchQueries(selectedDate),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: LoadingIndicator());
                          }
                          if (!snapshot.hasData || snapshot.data!.isEmpty) {
                            return const Center(child: Text('Không có dữ liệu tìm kiếm.'));
                          }
                          return ListView.separated(
                            shrinkWrap: true,
                            physics: const BouncingScrollPhysics(),
                            itemCount: snapshot.data!.length,
                            separatorBuilder: (_, __) => Divider(color: isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF1F5F9)),
                            itemBuilder: (context, index) {
                              final data = snapshot.data![index];
                              final timeFormat = _selectedFilter == TimeFilter.day
                                  ? 'HH:mm'
                                  : 'dd/MM HH:mm';
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).primaryColor.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(Icons.search_rounded, color: Theme.of(context).primaryColor, size: 18),
                                ),
                                title: Text(data['query'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                subtitle: Text('User: ${data['userName']}', style: TextStyle(color: isDark ? Colors.white60 : const Color(0xFF64748B), fontSize: 12)),
                                trailing: Text(
                                  DateFormat(timeFormat).format(data['timestamp']),
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      ),
                      child: const Text('Đóng', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = Theme.of(context);
    final isDark = themeProvider.isDarkMode;

    if (!_isAdmin && !_isLoading) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: const Text('Truy cập từ chối', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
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
        ),
        body: Stack(
          children: [
            _buildAmbientBackground(context, isDark),
            Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                      child: Container(
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B).withOpacity(0.7) : Colors.white.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: isDark ? Colors.white.withOpacity(0.08) : const Color(0xFFE2E8F0),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            )
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.redAccent.withOpacity(0.1),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.redAccent.withOpacity(0.2),
                                  width: 1.5,
                                ),
                              ),
                              child: const Icon(
                                Icons.security_rounded,
                                size: 56,
                                color: Colors.redAccent,
                              ),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              'Từ Chối Truy Cập',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Bạn không có quyền quản trị viên để xem thống kê lưu lượng này.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isDark ? Colors.white70 : const Color(0xFF475569),
                                height: 1.5,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 32),
                            ElevatedButton.icon(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 18),
                              label: const Text('Quay lại', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                backgroundColor: isDark ? const Color(0xFF3B82F6) : theme.primaryColor,
                                elevation: 4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    double maxY = 5;
    if (_analytics.isNotEmpty) {
      maxY = _analytics.map((e) => e.searchCount).reduce(max).toDouble() * 1.3;
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Thống kê hệ thống',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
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
      ),
      body: _isLoading
          ? const Center(child: LoadingIndicator())
          : Stack(
        children: [
          _buildAmbientBackground(context, isDark),
          RefreshIndicator(
            onRefresh: _refreshAllData,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Filter Toggle Segment
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: isDark ? Colors.white.withOpacity(0.05) : Colors.transparent,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildFilterBtn('Ngày', TimeFilter.day, isDark),
                          _buildFilterBtn('Tháng', TimeFilter.month, isDark),
                          _buildFilterBtn('Năm', TimeFilter.year, isDark),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Chart Card
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blueAccent.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.insights_rounded, color: Colors.blueAccent, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Biểu đồ lượng tìm kiếm',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(24),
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
                    child: _analytics.isEmpty
                        ? const SizedBox(
                      height: 250,
                      child: Center(
                        child: Text(
                          'Trống',
                          style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
                        ),
                      ),
                    )
                        : SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 24, right: 16, left: 8, bottom: 8),
                        child: SizedBox(
                          width: max(MediaQuery.of(context).size.width - 64, _analytics.length * 68.0),
                          height: 250,
                          child: LineChart(LineChartData(
                            minY: 0,
                            maxY: maxY,
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: false,
                              horizontalInterval: max(1, (maxY / 4).ceilToDouble()),
                              getDrawingHorizontalLine: (_) => FlLine(
                                color: isDark ? Colors.white.withOpacity(0.08) : Colors.black12,
                                strokeWidth: 1,
                              ),
                            ),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 32,
                                  interval: max(1, (maxY / 4).ceilToDouble()),
                                  getTitlesWidget: (v, _) {
                                    if (v != v.roundToDouble()) return const SizedBox.shrink();
                                    return Text(
                                      v.toInt().toString(),
                                      style: TextStyle(color: theme.hintColor, fontSize: 10),
                                    );
                                  },
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  interval: 1,
                                  getTitlesWidget: (v, _) {
                                    if (v < 0 || v >= _analytics.length) return const SizedBox();
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Text(
                                        _formatChartDate(_analytics[v.toInt()].timestamp),
                                        style: TextStyle(fontSize: 10, color: theme.hintColor, fontWeight: FontWeight.w500),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            lineBarsData: [
                              LineChartBarData(
                                spots: _analytics.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.searchCount.toDouble())).toList(),
                                isCurved: true,
                                preventCurveOverShooting: true,
                                color: Colors.blueAccent,

                                barWidth: 4,
                                belowBarData: BarAreaData(
                                  show: true,
                                  gradient: LinearGradient(
                                    colors: [Colors.blueAccent.withOpacity(0.35), Colors.blueAccent.withOpacity(0)],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                                ),
                                dotData: FlDotData(
                                  show: true,
                                  getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                                    radius: 4.5,
                                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                                    strokeColor: Colors.blueAccent,
                                    strokeWidth: 2.5,
                                  ),
                                ),
                              ),
                            ],
                          )),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Detail List Section
                  Text(
                    'Chi tiết lưu lượng',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 12),

                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _analytics.length,
                    itemBuilder: (context, index) {
                      final analytic = _analytics[_analytics.length - 1 - index];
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
                              color: isDark ? Colors.black.withOpacity(0.15) : Colors.black.withOpacity(0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => _showDetailsDialog(analytic.timestamp),
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.blueAccent.withOpacity(0.08),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(Icons.calendar_today_rounded, color: Colors.blueAccent, size: 20),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Text(
                                      _formatListDate(analytic.timestamp),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: Colors.blueAccent.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '${analytic.searchCount} lượt',
                                      style: const TextStyle(
                                        color: Colors.blueAccent,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 32),

                  // Favorites Section
                  Text(
                    'Sách được yêu thích',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 12),

                  _favoriteBooks.isEmpty
                      ? const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Center(child: Text('Trống', style: TextStyle(color: Colors.grey))),
                    ),
                  )
                      : ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _favoriteBooks.length,
                    itemBuilder: (context, index) {
                      final b = _favoriteBooks[index];
                      final coverUrl = b['coverUrl'] as String?;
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
                              color: isDark ? Colors.black.withOpacity(0.15) : Colors.black.withOpacity(0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Row(
                            children: [
                              // Cover Book Image
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: coverUrl != null && coverUrl.isNotEmpty
                                    ? CachedNetworkImage(
                                  imageUrl: coverUrl,
                                  width: 44,
                                  height: 64,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Container(
                                    width: 44,
                                    height: 64,
                                    color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                                    child: const Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 1.5))),
                                  ),
                                  errorWidget: (context, url, error) => Container(
                                    width: 44,
                                    height: 64,
                                    color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                                    child: const Icon(Icons.book_rounded, color: Colors.grey, size: 20),
                                  ),
                                )
                                    : Container(
                                  width: 44,
                                  height: 64,
                                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                                  child: const Icon(Icons.book_rounded, color: Colors.grey, size: 20),
                                ),
                              ),
                              const SizedBox(width: 16),

                              // Book Info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      b['title'] ?? 'N/A',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Icon(Icons.edit_rounded, size: 12, color: isDark ? Colors.white38 : const Color(0xFF94A3B8)),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            'Tác giả: ${b['author'] ?? 'Không rõ'}',
                                            style: TextStyle(color: isDark ? Colors.white60 : const Color(0xFF475569), fontSize: 12),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(Icons.person_rounded, size: 12, color: isDark ? Colors.white38 : const Color(0xFF94A3B8)),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            'Người thích: ${b['userName'] ?? 'Khách'}',
                                            style: TextStyle(color: isDark ? Colors.white60 : const Color(0xFF475569), fontSize: 12),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBtn(String label, TimeFilter filter, bool isDark) {
    bool sel = _selectedFilter == filter;
    return GestureDetector(
      onTap: () => _onFilterChanged(filter),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? Theme.of(context).primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          boxShadow: sel
              ? [
            BoxShadow(
              color: Theme.of(context).primaryColor.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 3),
            )
          ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: sel
                ? Colors.white
                : (isDark ? Colors.white60 : const Color(0xFF475569)),
            fontWeight: sel ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildAmbientBackground(BuildContext context, bool isDark) {
    return Stack(
      children: [
        Positioned(
          top: -120,
          left: -120,
          width: 320,
          height: 320,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  isDark
                      ? const Color(0xFF6366F1).withOpacity(0.08)
                      : const Color(0xFF3B82F6).withOpacity(0.05),
                  isDark
                      ? const Color(0xFF6366F1).withOpacity(0.005)
                      : const Color(0xFF3B82F6).withOpacity(0.005),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -150,
          right: -150,
          width: 380,
          height: 380,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  isDark
                      ? const Color(0xFFEC4899).withOpacity(0.06)
                      : const Color(0xFF818CF8).withOpacity(0.03),
                  isDark
                      ? const Color(0xFFEC4899).withOpacity(0.005)
                      : const Color(0xFF818CF8).withOpacity(0.005),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}