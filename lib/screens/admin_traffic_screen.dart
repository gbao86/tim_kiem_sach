import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/analytics.dart';
import '../services/auth_service.dart';
import '../utils/theme_provider.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/app_empty_state.dart';

enum TimeFilter { day, month, year }

class AdminTrafficScreen extends StatefulWidget {
  const AdminTrafficScreen({Key? key}) : super(key: key);

  @override
  State<AdminTrafficScreen> createState() => _AdminTrafficScreenState();
}

class _AdminTrafficScreenState extends State<AdminTrafficScreen> {
  bool _isLoading = true;
  bool _isAdmin = false;

  final Map<String, String> _userMap = {};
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
        if (!_isAdmin) _isLoading = false;
      });
    }
  }

  Future<void> _fetchUserMap() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('users').get();
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final name = (data['displayName'] as String?)?.trim();
        final email = data['email'] as String?;
        _userMap[doc.id] = (name != null && name.isNotEmpty) ? name : (email ?? 'Khách');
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

      for (final querySnapshot in results) {
        for (final doc in querySnapshot.docs) {
          final data = doc.data();
          final rawTs = data['timestamp'];
          DateTime? dt;
          if (rawTs is Timestamp) {
            dt = rawTs.toDate();
          } else if (rawTs is String) {
            dt = DateTime.tryParse(rawTs);
          }

          if (dt != null) {
            timestamps.add(dt);
            final queryText = (data['query'] as String?) ?? (data['bookTitle'] as String?);
            final userId = (data['userId'] as String?) ??
                (doc.reference.parent.parent != null ? doc.reference.parent.parent!.id : '');
            final displayUser = userId.isNotEmpty ? (_userMap[userId] ?? userId) : 'Khách';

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

      _rawTimestamps = timestamps;
      _allSearchDetails = details;
      _aggregateData();
    } catch (e) {
      debugPrint('Lỗi tải dữ liệu lưu lượng: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _aggregateData() {
    final groupedCount = <DateTime, int>{};
    for (final ts in _rawTimestamps) {
      DateTime key;
      switch (_selectedFilter) {
        case TimeFilter.year:
          key = DateTime(ts.year);
          break;
        case TimeFilter.month:
          key = DateTime(ts.year, ts.month);
          break;
        case TimeFilter.day:
          key = DateTime(ts.year, ts.month, ts.day);
          break;
      }
      groupedCount[key] = (groupedCount[key] ?? 0) + 1;
    }

    final list = groupedCount.entries
        .map((e) => AnalyticsData(
              id: '',
              bookId: '',
              bookTitle: '',
              searchCount: e.value,
              timestamp: e.key,
            ))
        .toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    if (mounted) {
      setState(() {
        _analytics = list;
        _isLoading = false;
      });
    }
  }

  void _onFilterChanged(TimeFilter filter) {
    if (_selectedFilter != filter) {
      _selectedFilter = filter;
      _aggregateData();
    }
  }

  Future<void> _fetchFavoriteBooks() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collectionGroup('favorites').get();
      final fetched = <Map<String, dynamic>>[];
      for (final doc in snapshot.docs) {
        final data = Map<String, dynamic>.from(doc.data());
        final userId = (data['userId'] as String?) ??
            (doc.reference.parent.parent != null ? doc.reference.parent.parent!.id : '');
        data['userName'] = userId.isNotEmpty ? (_userMap[userId] ?? userId) : 'Khách';
        fetched.add(data);
      }
      fetched.sort((a, b) =>
          ((a['title'] as String?) ?? '').toLowerCase().compareTo(((b['title'] as String?) ?? '').toLowerCase()));
      if (mounted) setState(() => _favoriteBooks = fetched);
    } catch (e) {
      debugPrint('Error fetching favorites: $e');
    }
  }

  String _formatChartDate(DateTime dt) {
    switch (_selectedFilter) {
      case TimeFilter.year:
        return DateFormat('yyyy').format(dt);
      case TimeFilter.month:
        return DateFormat('MM/yy').format(dt);
      case TimeFilter.day:
        return DateFormat('dd/MM').format(dt);
    }
  }

  String _formatListDate(DateTime dt) {
    switch (_selectedFilter) {
      case TimeFilter.year:
        return 'Năm ${DateFormat('yyyy').format(dt)}';
      case TimeFilter.month:
        return 'Tháng ${DateFormat('MM/yyyy').format(dt)}';
      case TimeFilter.day:
        return DateFormat('dd/MM/yyyy').format(dt);
    }
  }

  List<Map<String, dynamic>> _queriesFor(DateTime date) {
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
    final items = _queriesFor(selectedDate);
    final timeFormat = _selectedFilter == TimeFilter.day ? 'HH:mm' : 'dd/MM HH:mm';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_formatListDate(selectedDate)),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.5,
            minWidth: 280,
          ),
          child: SizedBox(
            width: double.maxFinite,
            child: items.isEmpty
                ? const Center(child: Text('Không có dữ liệu tìm kiếm.'))
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (_, __) => Divider(color: AppColors.border(isDark)),
                    itemBuilder: (_, index) {
                      final data = items[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(
                          data['query'],
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        subtitle: Text(
                          'User: ${data['userName']}',
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted(isDark)),
                        ),
                        trailing: Text(
                          DateFormat(timeFormat).format(data['timestamp']),
                          style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary(isDark)),
                        ),
                      );
                    },
                  ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Đóng')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);

    if (!_isAdmin && !_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.bg(isDark),
        appBar: AppBar(title: const Text('Lưu lượng truy cập')),
        body: const AppEmptyState(
          icon: Icons.lock_outline_rounded,
          iconColor: AppColors.danger,
          title: 'Từ chối truy cập',
          message: 'Chỉ quản trị viên mới có quyền truy cập mục này.',
        ),
      );
    }

    final maxY = _analytics.isEmpty
        ? 5.0
        : _analytics.map((e) => e.searchCount).reduce(max).toDouble() * 1.25;
    final yInterval = max(1.0, (maxY / 4).ceilToDouble());

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: AppBar(title: const Text('Lưu lượng truy cập')),
      body: _isLoading
          ? const LoadingIndicator(message: 'Đang tải lưu lượng...')
          : RefreshIndicator(
              color: primary,
              onRefresh: _refreshAllData,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // KPI Summary Row
                    Row(
                      children: [
                        _kpiCard('Tổng lượt tìm', '${_rawTimestamps.length}', Icons.search_rounded, isDark),
                        const SizedBox(width: 12),
                        _kpiCard('Sách yêu thích', '${_favoriteBooks.length}', Icons.favorite_outline_rounded, isDark),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Segmented Filter
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceAlt(isDark),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          _filterTab('Ngày', TimeFilter.day, isDark),
                          _filterTab('Tháng', TimeFilter.month, isDark),
                          _filterTab('Năm', TimeFilter.year, isDark),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Line Chart Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface(isDark),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border(isDark)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Biểu đồ lượt tìm kiếm',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary(isDark),
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (_analytics.isEmpty)
                            const SizedBox(
                              height: 180,
                              child: Center(child: Text('Chưa có dữ liệu.')),
                            )
                          else
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              child: Padding(
                                padding: const EdgeInsets.only(top: 16, right: 16, left: 4, bottom: 8),
                                child: SizedBox(
                                  width: max(MediaQuery.of(context).size.width - 88, _analytics.length * 64.0),
                                  height: 220,
                                  child: LineChart(
                                    LineChartData(
                                      minY: 0,
                                      maxY: maxY,
                                      gridData: FlGridData(
                                        show: true,
                                        drawVerticalLine: false,
                                        horizontalInterval: yInterval,
                                        getDrawingHorizontalLine: (_) => FlLine(
                                          color: AppColors.border(isDark),
                                          strokeWidth: 1,
                                        ),
                                      ),
                                      titlesData: FlTitlesData(
                                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                        leftTitles: AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: true,
                                            reservedSize: 30,
                                            interval: yInterval,
                                            getTitlesWidget: (v, _) {
                                              if (v != v.roundToDouble()) return const SizedBox.shrink();
                                              return Text(
                                                v.toInt().toString(),
                                                style: TextStyle(fontSize: 10, color: AppColors.textMuted(isDark)),
                                              );
                                            },
                                          ),
                                        ),
                                        bottomTitles: AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: true,
                                            interval: 1,
                                            getTitlesWidget: (v, _) {
                                              if (v < 0 || v >= _analytics.length) return const SizedBox.shrink();
                                              return Padding(
                                                padding: const EdgeInsets.only(top: 8),
                                                child: Text(
                                                  _formatChartDate(_analytics[v.toInt()].timestamp),
                                                  style: TextStyle(fontSize: 10, color: AppColors.textMuted(isDark)),
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                      borderData: FlBorderData(show: false),
                                      lineBarsData: [
                                        LineChartBarData(
                                          spots: _analytics
                                              .asMap()
                                              .entries
                                              .map((e) => FlSpot(e.key.toDouble(), e.value.searchCount.toDouble()))
                                              .toList(),
                                          isCurved: true,
                                          preventCurveOverShooting: true,
                                          color: primary,
                                          barWidth: 3,
                                          belowBarData: BarAreaData(
                                            show: true,
                                            gradient: LinearGradient(
                                              colors: [primary.withOpacity(0.22), primary.withOpacity(0)],
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                            ),
                                          ),
                                          dotData: FlDotData(
                                            show: true,
                                            getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                                              radius: 4,
                                              color: AppColors.surface(isDark),
                                              strokeColor: primary,
                                              strokeWidth: 2.2,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    Text(
                      'Chi tiết theo mốc thời gian',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary(isDark),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ..._analytics.reversed.take(15).map((item) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: AppColors.surface(isDark),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border(isDark)),
                        ),
                        child: ListTile(
                          title: Text(
                            _formatListDate(item.timestamp),
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                              color: AppColors.textPrimary(isDark),
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.primarySoft(isDark),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${item.searchCount} lượt',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textMuted(isDark)),
                            ],
                          ),
                          onTap: () => _showDetailsDialog(item.timestamp),
                        ),
                      );
                    }),

                    if (_favoriteBooks.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      Text(
                        'Sách người dùng đã yêu thích',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary(isDark),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ..._favoriteBooks.take(20).map((book) {
                        final cover = (book['coverUrl'] as String?)?.trim() ?? '';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: AppColors.surface(isDark),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border(isDark)),
                          ),
                          child: ListTile(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: cover.isNotEmpty
                                  ? CachedNetworkImage(
                                      imageUrl: cover,
                                      width: 36,
                                      height: 52,
                                      fit: BoxFit.cover,
                                      errorWidget: (_, __, ___) => _thumbFallback(isDark),
                                    )
                                  : _thumbFallback(isDark),
                            ),
                            title: Text(
                              (book['title'] as String?) ?? 'Không có tiêu đề',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary(isDark),
                              ),
                            ),
                            subtitle: Text(
                              'Lưu bởi: ${book['userName']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, color: AppColors.textMuted(isDark)),
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _thumbFallback(bool isDark) {
    return Container(
      width: 36,
      height: 52,
      color: AppColors.surfaceAlt(isDark),
      child: Icon(Icons.menu_book_rounded, size: 18, color: AppColors.textMuted(isDark)),
    );
  }

  Widget _kpiCard(String label, String value, IconData icon, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface(isDark),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border(isDark)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: AppColors.primary(isDark)),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary(isDark),
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 12, color: AppColors.textMuted(isDark))),
          ],
        ),
      ),
    );
  }

  Widget _filterTab(String label, TimeFilter filter, bool isDark) {
    final selected = _selectedFilter == filter;
    return Expanded(
      child: GestureDetector(
        onTap: () => _onFilterChanged(filter),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.surface(isDark) : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.textPrimary(isDark) : AppColors.textSecondary(isDark),
            ),
          ),
        ),
      ),
    );
  }
}
