import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/admin_service.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../utils/theme_provider.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/app_empty_state.dart';

class AdminUserManagementScreen extends StatefulWidget {
  const AdminUserManagementScreen({super.key});

  @override
  State<AdminUserManagementScreen> createState() => _AdminUserManagementScreenState();
}

class _AdminUserManagementScreenState extends State<AdminUserManagementScreen> {
  final AdminService _adminService = AdminService();
  final TextEditingController _searchController = TextEditingController();

  List<UserModel> _allUsers = [];
  List<UserModel> _displayedUsers = [];
  bool _isCheckingAdmin = true;
  bool _isAdmin = false;
  bool _isLoadingUsers = true;
  String _currentFilter = 'none';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
      await _loadUsers();
    }
  }

  List<UserModel> _computeFilteredUsers(List<UserModel> users, String filterType, String query) {
    final q = query.trim().toLowerCase();
    List<UserModel> list = users.where((u) {
      if (q.isEmpty) return true;
      final name = (u.displayName ?? '').toLowerCase();
      return name.contains(q) || u.email.toLowerCase().contains(q);
    }).toList();

    switch (filterType) {
      case 'az':
        list.sort((a, b) {
          final nameA = (a.displayName?.trim().isNotEmpty == true ? a.displayName!.trim() : a.email).toLowerCase();
          final nameB = (b.displayName?.trim().isNotEmpty == true ? b.displayName!.trim() : b.email).toLowerCase();
          return nameA.compareTo(nameB);
        });
        break;
      case 'newest':
        list.sort((a, b) => (b.createdAt ?? DateTime(1970)).compareTo(a.createdAt ?? DateTime(1970)));
        break;
      case 'oldest':
        list.sort((a, b) => (a.createdAt ?? DateTime(9999)).compareTo(b.createdAt ?? DateTime(9999)));
        break;
      case 'admin_only':
        list = list.where((u) => u.role == 'admin').toList();
        break;
    }
    return list;
  }

  Future<void> _loadUsers() async {
    if (!mounted) return;
    setState(() => _isLoadingUsers = true);
    try {
      final users = await _adminService.getAllUsers();
      if (mounted) {
        setState(() {
          _allUsers = users;
          _displayedUsers = _computeFilteredUsers(users, _currentFilter, _searchQuery);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi tải dữ liệu: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingUsers = false);
    }
  }

  void _applyFilter(String filterType) {
    setState(() {
      _currentFilter = filterType;
      _displayedUsers = _computeFilteredUsers(_allUsers, _currentFilter, _searchQuery);
    });
  }

  String _formatDate(DateTime? date) =>
      date == null ? 'N/A' : DateFormat('HH:mm • dd/MM/yyyy').format(date.toLocal());

  void _showRoleUpdateDialog(UserModel user) {
    final currentUid = Provider.of<AuthService>(context, listen: false).user?.uid;
    if (user.uid == currentUid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bạn không thể tự thay đổi quyền của chính mình.')),
      );
      return;
    }

    String selectedRole = user.role;
    bool isSubmitting = false;
    final messenger = ScaffoldMessenger.of(context);
    final label = user.displayName?.trim().isNotEmpty == true ? user.displayName!.trim() : user.email;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (_, dialogSetState) => AlertDialog(
          title: const Text('Cập nhật phân quyền'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                title: const Text('Người dùng (User)'),
                value: 'user',
                groupValue: selectedRole,
                onChanged: isSubmitting ? null : (v) => dialogSetState(() => selectedRole = v!),
              ),
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                title: const Text('Quản trị viên (Admin)'),
                value: 'admin',
                groupValue: selectedRole,
                onChanged: isSubmitting ? null : (v) => dialogSetState(() => selectedRole = v!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      if (selectedRole != user.role) {
                        dialogSetState(() => isSubmitting = true);
                        try {
                          await _adminService.updateUserRole(user.uid, selectedRole);
                          if (mounted) {
                            messenger.showSnackBar(
                              SnackBar(content: Text('Đã cập nhật quyền thành ${selectedRole.toUpperCase()}')),
                            );
                            _loadUsers();
                          }
                        } catch (e) {
                          if (mounted) {
                            messenger.showSnackBar(
                              SnackBar(content: Text('Lỗi: $e'), backgroundColor: AppColors.danger),
                            );
                          }
                        }
                      }
                      if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                    },
              child: isSubmitting
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Cập nhật'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteUser(UserModel user) {
    final currentUid = Provider.of<AuthService>(context, listen: false).user?.uid;
    if (user.uid == currentUid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bạn không thể tự xóa tài khoản của chính mình.')),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final label = user.displayName?.trim().isNotEmpty == true ? user.displayName!.trim() : user.email;
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (_, dialogSetState) => AlertDialog(
          title: const Text('Xóa người dùng'),
          content: Text('Bạn có chắc chắn muốn xóa "$label" khỏi hệ thống? Hành động này không thể hoàn tác.'),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
              ),
              onPressed: isSubmitting
                  ? null
                  : () async {
                      dialogSetState(() => isSubmitting = true);
                      try {
                        await _adminService.deleteUser(user.uid);
                        if (mounted) {
                          messenger.showSnackBar(
                            const SnackBar(content: Text('Đã xóa người dùng khỏi hệ thống')),
                          );
                          _loadUsers();
                        }
                      } catch (e) {
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(content: Text('Lỗi: $e'), backgroundColor: AppColors.danger),
                          );
                        }
                      }
                      if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                    },
              child: isSubmitting
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Xóa'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentUid = Provider.of<AuthService>(context, listen: false).user?.uid;

    if (_isCheckingAdmin) {
      return Scaffold(backgroundColor: AppColors.bg(isDark), body: const LoadingIndicator());
    }

    if (!_isAdmin) {
      return Scaffold(
        backgroundColor: AppColors.bg(isDark),
        appBar: AppBar(title: const Text('Quản lý người dùng')),
        body: const AppEmptyState(
          icon: Icons.lock_outline_rounded,
          iconColor: AppColors.danger,
          title: 'Từ chối truy cập',
          message: 'Chỉ quản trị viên mới có quyền quản lý người dùng.',
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: AppBar(
        title: Text('Người dùng (${_displayedUsers.length})'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: TextField(
              controller: _searchController,
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                  _displayedUsers = _computeFilteredUsers(_allUsers, _currentFilter, _searchQuery);
                });
              },
              decoration: InputDecoration(
                hintText: 'Tìm theo tên hoặc email...',
                prefixIcon: Icon(Icons.search_rounded, size: 20, color: AppColors.textMuted(isDark)),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                            _displayedUsers = _computeFilteredUsers(_allUsers, _currentFilter, '');
                          });
                        },
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _filterChip('Tất cả', 'none', isDark),
                const SizedBox(width: 8),
                _filterChip('Tên A–Z', 'az', isDark),
                const SizedBox(width: 8),
                _filterChip('Mới nhất', 'newest', isDark),
                const SizedBox(width: 8),
                _filterChip('Cũ nhất', 'oldest', isDark),
                const SizedBox(width: 8),
                _filterChip('Quản trị viên', 'admin_only', isDark),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _isLoadingUsers
                ? const LoadingIndicator(message: 'Đang tải danh sách...')
                : _displayedUsers.isEmpty
                    ? const AppEmptyState(
                        icon: Icons.person_search_rounded,
                        title: 'Không tìm thấy người dùng',
                        message: 'Thử thay đổi bộ lọc hoặc từ khóa tìm kiếm.',
                      )
                    : RefreshIndicator(
                        color: AppColors.primary(isDark),
                        onRefresh: _loadUsers,
                        child: ListView.separated(
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                          itemCount: _displayedUsers.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (_, index) =>
                              _buildUserCard(_displayedUsers[index], currentUid, isDark),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String key, bool isDark) {
    final selected = _currentFilter == key;
    final primary = AppColors.primary(isDark);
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
      onSelected: (_) => _applyFilter(key),
    );
  }

  Widget _buildUserCard(UserModel user, String? currentUid, bool isDark) {
    final isAdmin = user.role == 'admin';
    final isSelf = user.uid == currentUid;
    final rawName = user.displayName?.trim() ?? '';
    final displayName = rawName.isNotEmpty ? rawName : 'Chưa cập nhật tên';
    final initialSource = rawName.isNotEmpty ? rawName : user.email.trim();
    final initial = initialSource.isNotEmpty ? initialSource[0].toUpperCase() : '?';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border(isDark)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: isAdmin
                    ? AppColors.success.withOpacity(0.15)
                    : AppColors.primarySoft(isDark),
                child: Text(
                  initial,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isAdmin ? AppColors.success : AppColors.primary(isDark),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppColors.textPrimary(isDark),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary(isDark)),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isAdmin
                      ? AppColors.success.withOpacity(0.14)
                      : AppColors.surfaceAlt(isDark),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  user.role.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: isAdmin ? AppColors.success : AppColors.textSecondary(isDark),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(height: 1, color: AppColors.border(isDark)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Online: ${_formatDate(user.lastSignInTime)}',
                      style: TextStyle(fontSize: 11.5, color: AppColors.textMuted(isDark)),
                    ),
                    Text(
                      'Tạo lúc: ${_formatDate(user.createdAt)}',
                      style: TextStyle(fontSize: 11.5, color: AppColors.textMuted(isDark)),
                    ),
                  ],
                ),
              ),
              if (isSelf)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft(isDark),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Bạn',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary(isDark),
                    ),
                  ),
                )
              else ...[
                IconButton(
                  tooltip: 'Phân quyền',
                  icon: Icon(Icons.shield_outlined, size: 20, color: AppColors.primary(isDark)),
                  onPressed: () => _showRoleUpdateDialog(user),
                ),
                IconButton(
                  tooltip: 'Xóa người dùng',
                  icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.danger),
                  onPressed: () => _confirmDeleteUser(user),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
