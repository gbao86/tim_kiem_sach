import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';
import '../models/stat_item.dart';
import '../widgets/loading_indicator.dart';
import '../utils/theme_provider.dart';


class AdminAnalyticsScreen extends StatefulWidget {
  @override
  _AdminAnalyticsScreenState createState() => _AdminAnalyticsScreenState();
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

  final List<Color> _chartColors = [
    const Color(0xFF6366F1), // Indigo
    const Color(0xFF3B82F6), // Blue
    const Color(0xFFEC4899), // Pink
    const Color(0xFF14B8A6), // Teal
    const Color(0xFFF59E0B), // Amber
    const Color(0xFF8B5CF6), // Purple
    const Color(0xFFEF4444), // Red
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
        final matchIndex = fetchedUsers.indexWhere((u) => u.uid == _selectedUser!.uid);
        if (matchIndex != -1) {
          refreshedSelected = fetchedUsers[matchIndex];
        }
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

  String _formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return 'N/A';
    return DateFormat('HH:mm - dd/MM/yyyy').format(dateTime);
  }

  Color _getColor(int index) => _chartColors[index % _chartColors.length];

  List<MapEntry<String, int>> _statItemsToMapEntries(List<StatItem> items) {
    final sorted = items.toList()..sort((a, b) => b.count.compareTo(a.count));
    return sorted.map((e) => MapEntry(e.name, e.count)).toList();
  }

  List<MapEntry<String, int>> _getSortedSearchHistory() {
    final Map<String, int> counts = {};
    for (var h in _userSearchHistory) {
      final q = h['query'] as String? ?? 'Khác';
      if (q.isNotEmpty) counts[q] = (counts[q] ?? 0) + 1;
    }
    return counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  List<MapEntry<String, int>> _getSortedFavoriteBooks() {
    final Map<String, int> counts = {};
    for (var b in _userFavoriteBooks) {
      final t = b['title'] as String? ?? 'Khác';
      if (t.isNotEmpty) counts[t] = (counts[t] ?? 0) + 1;
    }
    return counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  List<PieChartSectionData> _buildPieSections(List<MapEntry<String, int>> sortedData, int touchedIndex) {
    if (sortedData.isEmpty) return [];
    final topFive = sortedData.take(5).toList();
    final double total = topFive.fold(0, (sum, e) => sum + e.value);
    if (total <= 0) return [];

    return topFive.asMap().entries.map((entry) {
      final index = entry.key;
      final data = entry.value;
      final pct = (data.value / total) * 100;

      final isTouched = index == touchedIndex;
      final fontSize = isTouched ? 16.0 : 12.0;
      final radius = isTouched ? 62.0 : 52.0;
      final titleText = isTouched ? '${data.value} lượt' : '${pct.toStringAsFixed(0)}%';

      return PieChartSectionData(
        color: _getColor(index),
        value: data.value.toDouble(),
        title: titleText,
        radius: radius,
        titleStyle: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();
  }

  Widget _buildLegend(List<MapEntry<String, int>> sortedData) {
    return Wrap(
      spacing: 12,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: sortedData.take(5).toList().asMap().entries.map((entry) {
        final index = entry.key;
        final label = entry.value.key;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: _getColor(index), shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text(
              label.length > 20 ? '${label.substring(0, 20)}...' : label,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
        );
      }).toList(),
    );
  }

  List<BarChartGroupData> _getOverallKeywordsBarChartData(bool isDark) {
    final top5 = _overallMostFrequentKeywords.toList()..sort((a, b) => b.count.compareTo(a.count));
    double maxVal = top5.isNotEmpty ? top5.first.count.toDouble() : 10;

    return top5.take(5).toList().asMap().entries.map((e) {
      return BarChartGroupData(
        x: e.key,
        barRods: [
          BarChartRodData(
            toY: e.value.count.toDouble(),
            color: _getColor(e.key),
            width: 32,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: maxVal * 1.2,
              color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.03),
            ),
          ),
        ],
      );
    }).toList();
  }

  List<BarChartGroupData> _getOverallFavoriteBooksBarChartData(bool isDark) {
    final top5 = _overallMostFavoriteBooks.toList()..sort((a, b) => b.count.compareTo(a.count));
    double maxVal = top5.isNotEmpty ? top5.first.count.toDouble() : 10;

    return top5.take(5).toList().asMap().entries.map((e) {
      return BarChartGroupData(
        x: e.key,
        barRods: [
          BarChartRodData(
            toY: e.value.count.toDouble(),
            color: _getColor(e.key),
            width: 32,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: maxVal * 1.2,
              color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.03),
            ),
          ),
        ],
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final theme = Theme.of(context);

    if (_isCheckingAdmin) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: const Center(child: LoadingIndicator()),
      );
    }

    if (!_isAdmin) {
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
                colors: isDarkMode 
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
            _buildAmbientBackground(context, isDarkMode),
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
                          color: isDarkMode ? const Color(0xFF1E293B).withOpacity(0.7) : Colors.white.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: isDarkMode ? Colors.white.withOpacity(0.08) : const Color(0xFFE2E8F0),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(isDarkMode ? 0.2 : 0.05),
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
                              'Bạn không có quyền quản trị viên để xem màn hình thống kê này.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isDarkMode ? Colors.white70 : const Color(0xFF475569),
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
                                backgroundColor: isDarkMode ? const Color(0xFF3B82F6) : theme.primaryColor,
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

    double keywordMaxY = _overallMostFrequentKeywords.isNotEmpty
        ? _overallMostFrequentKeywords.first.count.toDouble() * 1.4 : 10;
    double bookMaxY = _overallMostFavoriteBooks.isNotEmpty
        ? _overallMostFavoriteBooks.first.count.toDouble() * 1.4 : 10;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Thống Kê Analytics',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDarkMode 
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
          _buildAmbientBackground(context, isDarkMode),
          _isLoadingOverall
              ? const Center(child: LoadingIndicator())
              : RefreshIndicator(
            onRefresh: _fetchAllUsersAndOverallAnalytics,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Tổng Quan Hệ Thống', isDarkMode),
                  const SizedBox(height: 16),

                  // --- TỪ KHÓA TÌM KIẾM ---
                  _buildChartCard(
                    title: 'Top 5 Từ Khóa Tìm Kiếm',
                    icon: Icons.search_rounded,
                    isEmpty: _overallMostFrequentKeywords.isEmpty,
                    isDarkMode: isDarkMode,
                    chartWidget: BarChart(
                      BarChartData(
                        maxY: keywordMaxY,
                        barTouchData: BarTouchData(
                          touchTooltipData: BarTouchTooltipData(
                            fitInsideHorizontally: true,
                            fitInsideVertically: true,
                            getTooltipItem: (group, groupIndex, rod, rodIndex) {
                              return BarTooltipItem(
                                '${rod.toY.toInt()} lượt',
                                const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                              );
                            },
                          ),
                        ),
                        barGroups: _getOverallKeywordsBarChartData(isDarkMode),
                        borderData: FlBorderData(show: false),
                        gridData: FlGridData(show: false),
                        titlesData: const FlTitlesData(show: false),
                      ),
                    ),
                    legendWidget: _buildLegend(_statItemsToMapEntries(_overallMostFrequentKeywords)),
                  ),
                  const SizedBox(height: 24),

                  // --- SÁCH YÊU THÍCH ---
                  _buildChartCard(
                    title: 'Top 5 Sách Yêu Thích',
                    icon: Icons.favorite_rounded,
                    isEmpty: _overallMostFavoriteBooks.isEmpty,
                    isDarkMode: isDarkMode,
                    chartWidget: BarChart(
                      BarChartData(
                        maxY: bookMaxY,
                        barTouchData: BarTouchData(
                          touchTooltipData: BarTouchTooltipData(
                            fitInsideHorizontally: true,
                            fitInsideVertically: true,
                            getTooltipItem: (group, groupIndex, rod, rodIndex) {
                              return BarTooltipItem(
                                '${rod.toY.toInt()} lượt',
                                const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                              );
                            },
                          ),
                        ),
                        barGroups: _getOverallFavoriteBooksBarChartData(isDarkMode),
                        borderData: FlBorderData(show: false),
                        gridData: FlGridData(show: false),
                        titlesData: const FlTitlesData(show: false),
                      ),
                    ),
                    legendWidget: _buildLegend(_statItemsToMapEntries(_overallMostFavoriteBooks)),
                  ),

                  const SizedBox(height: 32),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Divider(
                      height: 1, 
                      thickness: 1, 
                      color: isDarkMode ? Colors.white.withOpacity(0.08) : const Color(0xFFE2E8F0),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // --- PHÂN TÍCH THEO USER ---
                  _buildSectionTitle('Phân Tích Người Dùng', isDarkMode),
                  const SizedBox(height: 16),

                  Container(
                    decoration: BoxDecoration(
                      color: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isDarkMode ? Colors.white.withOpacity(0.05) : const Color(0xFFF1F5F9),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isDarkMode ? Colors.black.withOpacity(0.15) : Colors.black.withOpacity(0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<UserModel>(
                        value: _selectedUser,
                        hint: Row(
                          children: [
                            Icon(Icons.person_search_rounded, color: isDarkMode ? Colors.white38 : const Color(0xFF94A3B8), size: 20),
                            const SizedBox(width: 10),
                            const Text('Tra cứu theo người dùng...'),
                          ],
                        ),
                        isExpanded: true,
                        icon: Icon(Icons.keyboard_arrow_down_rounded, color: isDarkMode ? Colors.white60 : const Color(0xFF64748B)),
                        dropdownColor: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        onChanged: (UserModel? newValue) {
                          if (newValue != null) _fetchUserSpecificAnalytics(newValue);
                        },
                        items: _allUsers.map((UserModel user) {
                          return DropdownMenuItem<UserModel>(
                            value: user,
                            child: Text(
                              user.displayName?.trim().isNotEmpty == true
                                  ? user.displayName!.trim()
                                  : user.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  if (_selectedUser != null)
                    _isLoadingUserSpecific
                        ? const Center(child: LoadingIndicator())
                        : _buildUserSpecificView(isDarkMode, theme),
                ],
              ),
            ),
          ),
        ],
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

  Widget _buildSectionTitle(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18, 
          fontWeight: FontWeight.bold, 
          letterSpacing: 0.5,
          color: isDark ? Colors.white : const Color(0xFF0F172A),
        ),
      ),
    );
  }

  Widget _buildChartCard({
    required String title, 
    required IconData icon, 
    required bool isEmpty, 
    required bool isDarkMode,
    required Widget chartWidget, 
    Widget? legendWidget,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDarkMode ? Colors.white.withOpacity(0.05) : const Color(0xFFF1F5F9),
        ),
        boxShadow: [
          BoxShadow(
            color: isDarkMode ? Colors.black.withOpacity(0.15) : Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDarkMode
                        ? [const Color(0xFF6366F1).withOpacity(0.15), const Color(0xFF3B82F6).withOpacity(0.15)]
                        : [const Color(0xFF4F46E5).withOpacity(0.08), const Color(0xFF2563EB).withOpacity(0.08)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (isDarkMode ? const Color(0xFF6366F1) : const Color(0xFF2563EB)).withOpacity(0.2),
                  ),
                ),
                child: Icon(
                  icon, 
                  color: isDarkMode ? const Color(0xFF818CF8) : const Color(0xFF2563EB), 
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDarkMode ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          isEmpty
              ? _buildEmptyState()
              : Column(
            children: [
              SizedBox(height: 200, child: chartWidget),
              if (legendWidget != null) ...[
                const SizedBox(height: 24),
                legendWidget,
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          children: [
            Icon(Icons.data_usage_rounded, size: 48, color: Colors.grey.withOpacity(0.4)),
            const SizedBox(height: 12),
            const Text('Chưa có dữ liệu thống kê', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildUserSpecificView(bool isDark, ThemeData theme) {
    final searchData = _getSortedSearchHistory();
    final bookData = _getSortedFavoriteBooks();
    final rawName = _selectedUser!.displayName?.trim() ?? '';
    final displayTitle = rawName.isNotEmpty ? rawName : 'Người dùng';
    final avatarSource = rawName.isNotEmpty ? rawName : _selectedUser!.email.trim();
    final avatarInitial = avatarSource.isNotEmpty ? avatarSource[0].toUpperCase() : '?';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF4F46E5), const Color(0xFF7C3AED)]
                  : [const Color(0xFF2563EB), const Color(0xFF4F46E5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: (isDark ? const Color(0xFF4F46E5) : const Color(0xFF2563EB)).withOpacity(0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
                ),
                child: CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  child: Text(
                    avatarInitial,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _selectedUser!.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withOpacity(0.2), width: 0.5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.access_time_rounded, size: 12, color: Colors.white70),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'Online: ${_formatDateTime(_selectedUser!.lastSignInTime)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    )
                  ],
                ),
              )
            ],
          ),
        ),
        const SizedBox(height: 24),

        _buildChartCard(
          title: 'Tỉ trọng Tìm kiếm',
          icon: Icons.pie_chart_rounded,
          isEmpty: searchData.isEmpty,
          isDarkMode: isDark,
          chartWidget: PieChart(
            PieChartData(
              pieTouchData: PieTouchData(
                touchCallback: (FlTouchEvent event, pieTouchResponse) {
                  setState(() {
                    if (!event.isInterestedForInteractions ||
                        pieTouchResponse == null ||
                        pieTouchResponse.touchedSection == null) {
                      _touchedSearchIndex = -1;
                      return;
                    }
                    _touchedSearchIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
                  });
                },
              ),
              sections: _buildPieSections(searchData, _touchedSearchIndex),
              centerSpaceRadius: 40,
              sectionsSpace: 4,
            ),
          ),
          legendWidget: _buildLegend(searchData),
        ),
        const SizedBox(height: 24),

        _buildChartCard(
          title: 'Sách Yêu Thích Của Người Dùng',
          icon: Icons.bookmark_added_rounded,
          isEmpty: bookData.isEmpty,
          isDarkMode: isDark,
          chartWidget: PieChart(
            PieChartData(
              pieTouchData: PieTouchData(
                touchCallback: (FlTouchEvent event, pieTouchResponse) {
                  setState(() {
                    if (!event.isInterestedForInteractions ||
                        pieTouchResponse == null ||
                        pieTouchResponse.touchedSection == null) {
                      _touchedBookIndex = -1;
                      return;
                    }
                    _touchedBookIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
                  });
                },
              ),
              sections: _buildPieSections(bookData, _touchedBookIndex),
              centerSpaceRadius: 40,
              sectionsSpace: 4,
            ),
          ),
          legendWidget: _buildLegend(bookData),
        ),
      ],
    );
  }
}