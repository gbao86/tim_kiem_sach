import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/search_history.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../utils/theme_provider.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/shimmer_box.dart';
import 'search_results_screen.dart';
import 'login_screen.dart';

class HistoryScreen extends StatefulWidget {
  final bool embedded;
  const HistoryScreen({Key? key, this.embedded = false}) : super(key: key);

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final DatabaseService _databaseService = DatabaseService();
  Stream<List<SearchHistory>>? _historyStream;
  String? _streamUid;

  Stream<List<SearchHistory>> _getOrCreateHistoryStream(String? uid) {
    if (_historyStream == null || _streamUid != uid) {
      _streamUid = uid;
      _historyStream = _databaseService.getSearchHistory();
    }
    return _historyStream!;
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget content;
    if (!authService.isLoggedIn) {
      content = AppEmptyState(
        icon: Icons.history_rounded,
        title: 'Đăng nhập để xem lịch sử',
        message: 'Theo dõi và tìm lại nhanh những từ khóa sách bạn đã tra cứu gần đây.',
        actionLabel: 'Đăng nhập ngay',
        onAction: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        ),
      );
    } else {
      content = StreamBuilder<List<SearchHistory>>(
        stream: _getOrCreateHistoryStream(authService.user?.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const BookListSkeleton(itemCount: 4);
          }
          if (snapshot.hasError) {
            return AppEmptyState(
              icon: Icons.error_outline_rounded,
              iconColor: AppColors.danger,
              title: 'Không thể tải lịch sử',
              message: '${snapshot.error}',
            );
          }

          final histories = snapshot.data ?? [];
          if (histories.isEmpty) {
            return const AppEmptyState(
              icon: Icons.manage_search_rounded,
              title: 'Chưa có lịch sử tìm kiếm',
              message: 'Các từ khóa tìm kiếm gần đây của bạn sẽ tự động được lưu tại đây.',
            );
          }

          final dateFormat = DateFormat('dd/MM/yyyy • HH:mm');
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${histories.length} lượt tìm gần đây',
                      style: TextStyle(fontSize: 12.5, color: AppColors.textMuted(isDark)),
                    ),
                    TextButton.icon(
                      onPressed: () => _showClearHistoryDialog(context),
                      icon: const Icon(Icons.delete_sweep_outlined, size: 17, color: AppColors.danger),
                      label: const Text(
                        'Xóa tất cả',
                        style: TextStyle(fontSize: 12.5, color: AppColors.danger, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: histories.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) =>
                      _buildHistoryItem(context, histories[index], dateFormat, isDark),
                ),
              ),
            ],
          );
        },
      );
    }

    if (widget.embedded) return content;

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: AppBar(
        title: const Text('Lịch sử tìm kiếm'),
        actions: [
          if (authService.isLoggedIn)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: 'Xóa tất cả lịch sử',
              onPressed: () => _showClearHistoryDialog(context),
            ),
        ],
      ),
      body: content,
    );
  }

  Widget _buildHistoryItem(
    BuildContext context,
    SearchHistory history,
    DateFormat dateFormat,
    bool isDark,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border(isDark)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Dismissible(
          key: Key(history.id.isNotEmpty ? history.id : '${history.query}_${history.timestamp}'),
          direction: DismissDirection.endToStart,
          background: Container(
            color: AppColors.danger,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 24),
          ),
          onDismissed: (_) async {
            final messenger = ScaffoldMessenger.of(context);
            try {
              await _databaseService.deleteSearchHistoryItem(history.id);
              if (mounted) {
                messenger.showSnackBar(
                  SnackBar(content: Text('Đã xóa "${history.query}" khỏi lịch sử')),
                );
              }
            } catch (e) {
              if (mounted) {
                messenger.showSnackBar(
                  SnackBar(content: Text('Không thể xóa lịch sử: $e'), backgroundColor: AppColors.danger),
                );
              }
            }
          },
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primarySoft(isDark),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.search_rounded, size: 20, color: AppColors.primary(isDark)),
            ),
            title: Text(
              history.query,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary(isDark),
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${dateFormat.format(history.timestamp)} • ${history.resultCount} kết quả',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted(isDark)),
              ),
            ),
            trailing: Icon(Icons.north_west_rounded, size: 18, color: AppColors.textMuted(isDark)),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => SearchResultsScreen(query: history.query)),
            ),
          ),
        ),
      ),
    );
  }

  void _showClearHistoryDialog(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa tất cả lịch sử?'),
        content: const Text('Toàn bộ lịch sử tìm kiếm sẽ bị xóa vĩnh viễn và không thể hoàn tác.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              try {
                await _databaseService.clearSearchHistory();
                if (mounted) {
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Đã xóa tất cả lịch sử tìm kiếm')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  messenger.showSnackBar(
                    SnackBar(content: Text('Lỗi khi xóa lịch sử: $e'), backgroundColor: AppColors.danger),
                  );
                }
              }
            },
            child: const Text('Xóa tất cả'),
          ),
        ],
      ),
    );
  }
}
