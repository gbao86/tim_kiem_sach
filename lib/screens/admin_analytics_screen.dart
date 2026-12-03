import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';
import '../models/stat_item.dart';
import '../utils/theme_provider.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/app_empty_state.dart';

class AdminAnalyticsScreen extends StatefulWidget {
  const AdminAnalyticsScreen({super.key});

  @override
  State<AdminAnalyticsScreen> createState() => _AdminAnalyticsScreenState();
}

class _AdminAnalyticsScreenState extends State<AdminAnalyticsScreen> {
  final AdminService _adminService = AdminService();
  UserModel? _selectedUser;
  List<UserModel> _allUsers = [];
  List<Map<String, dynamic>> _userSearchHistory = [];
  List<Map<String, dynamic>> _userFavoriteBooks = [];
  List<StatItem> _overallMostFrequentKeywords = [];
  List<StatItem> _overallMostFavoriteBooks = [];

  bool _isCheckingAdmin = true;
  bool _isLoadingOverall = true;
  bool _isLoadingUserSpecific = false;
  bool _isAdmin = false;

  int _touchedSearchIndex = -1;
  int _touchedBookIndex = -1;

  static const List<Color> _chartPalette = [
    Color(0xFFC85A32), // Terracotta
    Color(0xFF2E7D5B), // Deep Sage
    Color(0xFFD97706), // Warm Amber
    Color(0xFF3B6E8C), // Slate Blue
    Color(0xFF8B5CF6), // Muted Violet
  ];

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final isAdmin = await authService.isAdmin();
    if (!mounted) return;
    setState(() {
      _isAdmin = isAdmin;
      _isCheckingAdmin = false;
    });
    if (isAdmin) {
      await _fetchAllUsersAndOverallAnalytics();
    }
  }

  Future<void> _fetchAllUsersAndOverallAnalytics() async {
    if (!mounted) return;
    setState(() => _isLoadingOverall = true);
    try {
      final results = await Future.wait([
        _adminService.getAllUsers(),
        _adminService.getOverallMostFrequentKeywords(),
        _adminService.getOverallMostFavoriteBooks(),
      ]);
      if (!mounted) return;
      final fetchedUsers = results[0] as List<UserModel>;
      UserModel? refreshedSelected;
      if (_selectedUser != null) {
        final idx = fetchedUsers.indexWhere((u) => u.uid == _selectedUser!.uid);
        if (idx != -1) refreshedSelected = fetchedUsers[idx];
      }
      setState(() {
        _allUsers = fetchedUsers;
        _selectedUser = refreshedSelected;
        _overallMostFrequentKeywords = results[1] as List<StatItem>;
        _overallMostFavoriteBooks = results[2] as List<StatItem>;
      });
    } catch (e) {
      debugPrint('Lỗi khi lấy dữ liệu thống kê: $e');
    } finally {
      if (mounted) setState(() => _isLoadingOverall = false);
    }
  }

  Future<void> _fetchUserSpecificAnalytics(UserModel user) async {
    setState(() {
      _isLoadingUserSpecific = true;
      _selectedUser = user;
      _touchedSearchIndex = -1;
      _touchedBookIndex = -1;
      _userSearchHistory = [];
      _userFavoriteBooks = [];
    });
    try {
      final searchHistory = await _adminService.getUserSearchHistory(user.uid);
      final favoriteBooks = await _adminService.getUserFavoriteBooks(user.uid);
      if (!mounted || _selectedUser?.uid != user.uid) return;
      setState(() {
        _userSearchHistory = searchHistory;
        _userFavoriteBooks = favoriteBooks;
      });
    } catch (e) {
      debugPrint('Lỗi khi lấy dữ liệu người dùng: $e');
    } finally {
      if (mounted && _selectedUser?.uid == user.uid) {
        setState(() => _isLoadingUserSpecific = false);
      }
    }
  }

  Color _colorAt(int i) => _chartPalette[i % _chartPalette.length];

  String _formatDateTime(DateTime? dt) =>
      dt == null ? 'N/A' : DateFormat('HH:mm - dd/MM/yyyy').format(dt);

  List<MapEntry<String, int>> _toEntries(List<StatItem> items) {
    final sorted = items.toList()..sort((a, b) => b.count.compareTo(a.count));
    return sorted.map((e) => MapEntry(e.name, e.count)).toList();
  }

  List<MapEntry<String, int>> _sortedUserSearches() {
    final counts = <String, int>{};
    for (final h in _userSearchHistory) {
      final q = (h['query'] as String?)?.trim() ?? '';
      if (q.isNotEmpty) counts[q] = (counts[q] ?? 0) + 1;
    }
    return counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  List<MapEntry<String, int>> _sortedUserFavorites() {
    final counts = <String, int>{};
    for (final b in _userFavoriteBooks) {
      final t = (b['title'] as String?)?.trim() ?? '';
      if (t.isNotEmpty) counts[t] = (counts[t] ?? 0) + 1;
    }
    return counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  List<BarChartGroupData> _buildBarGroups(List<StatItem> items, bool isDark) {
    final top = items.take(5).toList();
    return top.asMap().entries.map((entry) {
      final idx = entry.key;
      final item = entry.value;
      return BarChartGroupData(
        x: idx,
        barRods: [
          BarChartRodData(
            toY: item.count.toDouble(),
            color: _colorAt(idx),
            width: 22,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: max(5, (top.first.count * 1.2)),
              color: AppColors.surfaceAlt(isDark),
            ),
          ),
        ],
      );
    }).toList();
  }

  List<PieChartSectionData> _buildPieSections(List<MapEntry<String, int>> data, int touched) {
    final top = data.take(5).toList();
    final total = top.fold<double>(0, (sum, e) => sum + e.value);
    if (total <= 0) return [];

    return top.asMap().entries.map((entry) {
      final idx = entry.key;
      final item = entry.value;
      final isTouched = idx == touched;
      final pct = (item.value / total) * 100;
      return PieChartSectionData(
        color: _colorAt(idx),
        value: item.value.toDouble(),
        radius: isTouched ? 58 : 48,
        title: isTouched ? '${item.value}' : '${pct.toStringAsFixed(0)}%',
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isCheckingAdmin) {
      return Scaffold(
        backgroundColor: AppColors.bg(isDark),
        body: const LoadingIndicator(),
      );
    }

    if (!_isAdmin) {
      return Scaffold(
        backgroundColor: AppColors.bg(isDark),
        appBar: AppBar(title: const Text('Thống kê & biểu đồ')),
        body: const AppEmptyState(
          icon: Icons.lock_outline_rounded,
          iconColor: AppColors.danger,
          title: 'Từ chối truy cập',
          message: 'Chỉ quản trị viên mới có quyền xem trang thống kê hệ thống.',
        ),
      );
    }

    final keywordMaxY = _overallMostFrequentKeywords.isEmpty
        ? 5.0
        : _overallMostFrequentKeywords.take(5).map((e) => e.count).reduce(max) * 1.25;
    final bookMaxY = _overallMostFavoriteBooks.isEmpty
        ? 5.0
        : _overallMostFavoriteBooks.take(5).map((e) => e.count).reduce(max) * 1.25;

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: AppBar(title: const Text('Thống kê & biểu đồ')),
      body: _isLoadingOverall
          ? const LoadingIndicator(message: 'Đang tổng hợp dữ liệu...')
          : RefreshIndicator(
              color: AppColors.primary(isDark),
              onRefresh: _fetchAllUsersAndOverallAnalytics,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // KPI Row
                    Row(
                      children: [
                        _kpiCard('Thành viên', '${_allUsers.length}', Icons.group_outlined, isDark),
                        const SizedBox(width: 12),
                        _kpiCard(
                          'Từ khóa nổi bật',
                          _overallMostFrequentKeywords.isNotEmpty
                              ? _overallMostFrequentKeywords.first.name
                              : '—',
                          Icons.search_rounded,
                          isDark,
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    _buildChartCard(
                      title: 'Top 5 từ khóa tìm kiếm',
                      icon: Icons.search_rounded,
                      isEmpty: _overallMostFrequentKeywords.isEmpty,
                      isDark: isDark,
                      chart: BarChart(
                        BarChartData(
                          maxY: keywordMaxY,
                          barGroups: _buildBarGroups(_overallMostFrequentKeywords, isDark),
                          borderData: FlBorderData(show: false),
                          gridData: const FlGridData(show: false),
                          titlesData: const FlTitlesData(show: false),
                          barTouchData: BarTouchData(
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipItem: (g, gi, rod, ri) => BarTooltipItem(
                                '${rod.toY.toInt()} lượt',
                                const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ),
                      ),
                      legend: _buildLegend(_toEntries(_overallMostFrequentKeywords), isDark),
                    ),
                    const SizedBox(height: 18),

                    _buildChartCard(
                      title: 'Top 5 sách được yêu thích',
                      icon: Icons.favorite_outline_rounded,
                      isEmpty: _overallMostFavoriteBooks.isEmpty,
                      isDark: isDark,
                      chart: BarChart(
                        BarChartData(
                          maxY: bookMaxY,
                          barGroups: _buildBarGroups(_overallMostFavoriteBooks, isDark),
                          borderData: FlBorderData(show: false),
                          gridData: const FlGridData(show: false),
                          titlesData: const FlTitlesData(show: false),
                          barTouchData: BarTouchData(
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipItem: (g, gi, rod, ri) => BarTooltipItem(
                                '${rod.toY.toInt()} lượt',
                                const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ),
                      ),
                      legend: _buildLegend(_toEntries(_overallMostFavoriteBooks), isDark),
                    ),
                    const SizedBox(height: 28),

                    Text(
                      'Phân tích theo người dùng',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary(isDark),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.surface(isDark),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border(isDark)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<UserModel>(
                          value: _selectedUser,
                          isExpanded: true,
                          dropdownColor: AppColors.surface(isDark),
                          hint: Text(
                            'Chọn người dùng để tra cứu...',
                            style: TextStyle(color: AppColors.textMuted(isDark), fontSize: 14),
                          ),
                          onChanged: (u) {
                            if (u != null) _fetchUserSpecificAnalytics(u);
                          },
                          items: _allUsers.map((user) {
                            final label = user.displayName?.trim().isNotEmpty == true
                                ? user.displayName!.trim()
                                : user.email;
                            return DropdownMenuItem<UserModel>(
                              value: user,
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary(isDark),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    if (_selectedUser != null)
                      _isLoadingUserSpecific
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: LoadingIndicator(),
                            )
                          : _buildUserSection(isDark),
                  ],
                ),
              ),
            ),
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary(isDark),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(fontSize: 12, color: AppColors.textMuted(isDark)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartCard({
    required String title,
    required IconData icon,
    required bool isEmpty,
    required bool isDark,
    required Widget chart,
    required Widget legend,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border(isDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary(isDark)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary(isDark),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Chưa có dữ liệu thống kê',
                  style: TextStyle(color: AppColors.textMuted(isDark)),
                ),
              ),
            )
          else ...[
            SizedBox(height: 180, child: chart),
            const SizedBox(height: 16),
            legend,
          ],
        ],
      ),
    );
  }

  Widget _buildLegend(List<MapEntry<String, int>> data, bool isDark) {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: data.take(5).toList().asMap().entries.map((entry) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: _colorAt(entry.key),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                '${entry.value.key} (${entry.value.value})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary(isDark)),
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildUserSection(bool isDark) {
    final searchData = _sortedUserSearches();
    final bookData = _sortedUserFavorites();
    final rawName = _selectedUser!.displayName?.trim() ?? '';
    final displayTitle = rawName.isNotEmpty ? rawName : 'Người dùng';
    final initialSource = rawName.isNotEmpty ? rawName : _selectedUser!.email.trim();
    final initial = initialSource.isNotEmpty ? initialSource[0].toUpperCase() : '?';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface(isDark),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border(isDark)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primarySoft(isDark),
                child: Text(
                  initial,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary(isDark),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary(isDark),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _selectedUser!.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary(isDark)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Đăng nhập gần nhất: ${_formatDateTime(_selectedUser!.lastSignInTime)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: AppColors.textMuted(isDark)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildChartCard(
          title: 'Tỉ trọng tìm kiếm',
          icon: Icons.pie_chart_outline_rounded,
          isEmpty: searchData.isEmpty,
          isDark: isDark,
          chart: PieChart(
            PieChartData(
              centerSpaceRadius: 36,
              sectionsSpace: 3,
              pieTouchData: PieTouchData(
                touchCallback: (event, response) {
                  setState(() {
                    if (!event.isInterestedForInteractions ||
                        response?.touchedSection == null) {
                      _touchedSearchIndex = -1;
                    } else {
                      _touchedSearchIndex = response!.touchedSection!.touchedSectionIndex;
                    }
                  });
                },
              ),
              sections: _buildPieSections(searchData, _touchedSearchIndex),
            ),
          ),
          legend: _buildLegend(searchData, isDark),
        ),
        const SizedBox(height: 16),
        _buildChartCard(
          title: 'Sách yêu thích của người dùng',
          icon: Icons.bookmark_border_rounded,
          isEmpty: bookData.isEmpty,
          isDark: isDark,
          chart: PieChart(
            PieChartData(
              centerSpaceRadius: 36,
              sectionsSpace: 3,
              pieTouchData: PieTouchData(
                touchCallback: (event, response) {
                  setState(() {
                    if (!event.isInterestedForInteractions ||
                        response?.touchedSection == null) {
                      _touchedBookIndex = -1;
                    } else {
                      _touchedBookIndex = response!.touchedSection!.touchedSectionIndex;
                    }
                  });
                },
              ),
              sections: _buildPieSections(bookData, _touchedBookIndex),
            ),
          ),
          legend: _buildLegend(bookData, isDark),
        ),
      ],
    );
  }
}
