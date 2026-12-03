import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/admin_service.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../utils/theme_provider.dart';
import '../widgets/loading_indicator.dart';

class AdminUserManagementScreen extends StatefulWidget {
  @override
  _AdminUserManagementScreenState createState() => _AdminUserManagementScreenState();
}

class _AdminUserManagementScreenState extends State<AdminUserManagementScreen> {
  final AdminService _adminService = AdminService();

  List<UserModel> _allUsers = [];
  List<UserModel> _displayedUsers = [];
  bool _isCheckingAdmin = true;
  bool _isAdmin = false;
  bool _isLoadingUsers = true;
  String _currentFilter = 'none';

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
      await _loadUsers();
    }
  }

  List<UserModel> _computeFilteredUsers(List<UserModel> users, String filterType) {
    List<UserModel> tempList = List.from(users);
    switch (filterType) {
      case 'az':
        tempList.sort((a, b) {
          String nameA = (a.displayName?.trim().isNotEmpty == true ? a.displayName!.trim() : a.email).toLowerCase();
          String nameB = (b.displayName?.trim().isNotEmpty == true ? b.displayName!.trim() : b.email).toLowerCase();
          return nameA.compareTo(nameB);
        });
        break;
      case 'newest':
        tempList.sort((a, b) {
          DateTime dateA = a.createdAt ?? DateTime(1970);
          DateTime dateB = b.createdAt ?? DateTime(1970);
          return dateB.compareTo(dateA);
        });
        break;
      case 'oldest':
        tempList.sort((a, b) {
          DateTime dateA = a.createdAt ?? DateTime(9999);
          DateTime dateB = b.createdAt ?? DateTime(9999);
          return dateA.compareTo(dateB);
        });
        break;
      case 'admin_only':
        tempList = tempList.where((u) => u.role == 'admin').toList();
        break;
      case 'none':
      default:
        break;
    }
    return tempList;
  }

  Future<void> _loadUsers() async {
    if (!mounted) return;
    setState(() => _isLoadingUsers = true);
    try {
      final users = await _adminService.getAllUsers();
      if (mounted) {
        setState(() {
          _allUsers = users;
          _displayedUsers = _computeFilteredUsers(users, _currentFilter);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi tải dữ liệu: $e'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingUsers = false);
    }
  }

  void _applyFilter(String filterType) {
    setState(() {
      _currentFilter = filterType;
      _displayedUsers = _computeFilteredUsers(_allUsers, filterType);
    });
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Chưa xác định';
    return DateFormat('HH:mm - dd/MM/yyyy').format(date.toLocal());
  }

  PopupMenuItem<String> _buildFilterMenuItem(String value, IconData icon, String text, bool isDark) {
    final isSelected = _currentFilter == value;
    final primaryColor = Theme.of(context).primaryColor;
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(
            icon, 
            color: isSelected ? primaryColor : (isDark ? Colors.white38 : Colors.grey.shade600), 
            size: 20,
          ),
          const SizedBox(width: 12),
          Text(
            text,
            style: TextStyle(
              color: isSelected ? primaryColor : (isDark ? Colors.white70 : Colors.black87),
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  void _showRoleUpdateDialog(UserModel user) {
    final currentUid = Provider.of<AuthService>(context, listen: false).user?.uid;
    if (user.uid == currentUid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bạn không thể tự thay đổi quyền của chính mình.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    String? selectedRole = user.role;
    bool isSubmitting = false;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext sbContext, StateSetter dialogSetState) {
            return Dialog(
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
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.primaryColor.withOpacity(0.1),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: theme.primaryColor.withOpacity(0.2),
                              width: 1.5,
                            ),
                          ),
                          child: Icon(
                            Icons.admin_panel_settings_rounded,
                            color: theme.primaryColor,
                            size: 32,
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Cập Nhật Phân Quyền',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          user.displayName?.trim().isNotEmpty == true ? user.displayName!.trim() : user.email,
                          style: TextStyle(color: isDark ? Colors.white60 : const Color(0xFF475569), fontSize: 13),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 24),
                        Column(
                          children: <Widget>[
                            Container(
                              decoration: BoxDecoration(
                                color: selectedRole == 'user'
                                    ? (isDark ? const Color(0xFF3B82F6).withOpacity(0.12) : const Color(0xFF2563EB).withOpacity(0.08))
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: selectedRole == 'user'
                                      ? (isDark ? const Color(0xFF3B82F6) : const Color(0xFF2563EB))
                                      : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                                  width: 1.5,
                                ),
                              ),
                              child: RadioListTile<String>(
                                title: const Text('Người dùng (User)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                value: 'user',
                                groupValue: selectedRole,
                                activeColor: isDark ? const Color(0xFF3B82F6) : theme.primaryColor,
                                onChanged: isSubmitting ? null : (String? value) => dialogSetState(() => selectedRole = value),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              decoration: BoxDecoration(
                                color: selectedRole == 'admin'
                                    ? Colors.green.withOpacity(isDark ? 0.12 : 0.08)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: selectedRole == 'admin'
                                      ? Colors.green
                                      : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                                  width: 1.5,
                                ),
                              ),
                              child: RadioListTile<String>(
                                title: const Text('Quản trị viên (Admin)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.green)),
                                value: 'admin',
                                groupValue: selectedRole,
                                activeColor: Colors.green,
                                onChanged: isSubmitting ? null : (String? value) => dialogSetState(() => selectedRole = value),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: isSubmitting ? null : () => Navigator.of(dialogContext).pop(),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  side: BorderSide(
                                    color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                                  ),
                                ),
                                child: Text(
                                  'Hủy',
                                  style: TextStyle(
                                    color: isDark ? Colors.white70 : const Color(0xFF475569),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: theme.primaryColor,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: isSubmitting
                                    ? null
                                    : () async {
                                        if (selectedRole != null && selectedRole != user.role) {
                                          dialogSetState(() => isSubmitting = true);
                                          try {
                                            await _adminService.updateUserRole(user.uid, selectedRole!);
                                            if (mounted) {
                                              scaffoldMessenger.showSnackBar(
                                                SnackBar(
                                                  content: Text('Đã cập nhật quyền thành: ${selectedRole!.toUpperCase()}'),
                                                  behavior: SnackBarBehavior.floating,
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                                  backgroundColor: Colors.green,
                                                ),
                                              );
                                              _loadUsers();
                                            }
                                          } catch (e) {
                                            if (mounted) {
                                              scaffoldMessenger.showSnackBar(
                                                SnackBar(
                                                  content: Text('Lỗi: $e'),
                                                  behavior: SnackBarBehavior.floating,
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                                ),
                                              );
                                            }
                                          }
                                        }
                                        if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                                      },
                                child: isSubmitting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : const Text('Cập nhật', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _confirmDeleteUser(UserModel user) {
    final currentUid = Provider.of<AuthService>(context, listen: false).user?.uid;
    if (user.uid == currentUid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bạn không thể tự xóa tài khoản của chính mình.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final userLabel = user.displayName?.trim().isNotEmpty == true ? user.displayName!.trim() : user.email;
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext sbContext, StateSetter dialogSetState) {
            return Dialog(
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
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withOpacity(0.1),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.redAccent.withOpacity(0.2),
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.warning_amber_rounded,
                            color: Colors.redAccent,
                            size: 32,
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Cảnh Báo Xóa',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.redAccent),
                        ),
                        const SizedBox(height: 12),
                        RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: TextStyle(color: isDark ? Colors.white70 : Colors.grey.shade800, fontSize: 14, height: 1.5),
                            children: [
                              const TextSpan(text: 'Bạn có chắc chắn muốn xóa vĩnh viễn người dùng\n'),
                              TextSpan(
                                text: '"$userLabel"',
                                style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
                              ),
                              const TextSpan(text: ' khỏi hệ thống không? Hành động này không thể hoàn tác.'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: isSubmitting ? null : () => Navigator.of(dialogContext).pop(),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  side: BorderSide(
                                    color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                                  ),
                                ),
                                child: Text(
                                  'Hủy',
                                  style: TextStyle(
                                    color: isDark ? Colors.white70 : const Color(0xFF475569),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.redAccent,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: isSubmitting
                                    ? null
                                    : () async {
                                        dialogSetState(() => isSubmitting = true);
                                        try {
                                          await _adminService.deleteUser(user.uid);
                                          if (mounted) {
                                            scaffoldMessenger.showSnackBar(
                                              const SnackBar(
                                                content: Text('Đã xóa người dùng khỏi hệ thống'),
                                                behavior: SnackBarBehavior.floating,
                                                backgroundColor: Colors.redAccent,
                                              ),
                                            );
                                            _loadUsers();
                                          }
                                        } catch (e) {
                                          if (mounted) {
                                            scaffoldMessenger.showSnackBar(SnackBar(content: Text('Lỗi: $e')));
                                          }
                                        }
                                        if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                                      },
                                child: isSubmitting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : const Text('Xóa vĩnh viễn', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final authService = Provider.of<AuthService>(context, listen: false);
    final currentUid = authService.user?.uid;
    final isDark = themeProvider.isDarkMode;
    final theme = Theme.of(context);

    if (_isCheckingAdmin) {
      return const Scaffold(body: Center(child: LoadingIndicator()));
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
                                  'Chỉ quản trị viên mới có thể quản lý người dùng.',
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

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            title: const Text(
              'Quản lý người dùng',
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
            actions: [
              PopupMenuButton<String>(
                icon: const Icon(Icons.filter_list_rounded, color: Colors.white),
                tooltip: 'Sắp xếp & Lọc',
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                offset: const Offset(0, 50),
                onSelected: _applyFilter,
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  _buildFilterMenuItem('none', Icons.clear_all_rounded, 'Mặc định (Tất cả)', isDark),
                  const PopupMenuDivider(),
                  _buildFilterMenuItem('az', Icons.sort_by_alpha_rounded, 'Tên A-Z', isDark),
                  _buildFilterMenuItem('newest', Icons.new_releases_rounded, 'Tài khoản mới nhất', isDark),
                  _buildFilterMenuItem('oldest', Icons.history_rounded, 'Tài khoản cũ nhất', isDark),
                  const PopupMenuDivider(),
                  _buildFilterMenuItem('admin_only', Icons.admin_panel_settings_rounded, 'Chỉ hiện Quản trị viên', isDark),
                ],
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Stack(
            children: [
              _buildAmbientBackground(context, isDark),
              _isLoadingUsers
                  ? const Center(child: LoadingIndicator())
                  : _displayedUsers.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.search_off_rounded, size: 64, color: Colors.grey.shade400),
                    const SizedBox(height: 16),
                    Text('Không tìm thấy người dùng nào phù hợp', style: TextStyle(color: isDark ? Colors.white60 : Colors.grey.shade600, fontSize: 16)),
                  ],
                ),
              )
                  : RefreshIndicator(
                onRefresh: _loadUsers,
                child: ListView.separated(
                  physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                  padding: const EdgeInsets.all(16),
                  itemCount: _displayedUsers.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final user = _displayedUsers[index];
                    final isAdmin = user.role == 'admin';

                    return Container(
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF1F5F9),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isDark ? Colors.black.withOpacity(0.15) : Colors.black.withOpacity(0.02),
                            blurRadius: 15,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: (isAdmin ? Colors.green : theme.primaryColor).withOpacity(0.25),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: CircleAvatar(
                                    radius: 24,
                                    backgroundColor: isAdmin ? Colors.green.withOpacity(0.1) : theme.primaryColor.withOpacity(0.1),
                                    child: Text(
                                      user.displayName?.isNotEmpty == true
                                          ? user.displayName![0].toUpperCase()
                                          : user.email.isNotEmpty
                                          ? user.email[0].toUpperCase()
                                          : '?',
                                      style: TextStyle(
                                        color: isAdmin ? Colors.green.shade600 : theme.primaryColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 20,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        user.displayName?.trim().isNotEmpty == true
                                            ? user.displayName!.trim()
                                            : 'Chưa cập nhật tên',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold, 
                                          fontSize: 16,
                                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        user.email,
                                        style: TextStyle(color: isDark ? Colors.white54 : Colors.grey.shade600, fontSize: 13),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isAdmin ? Colors.green.withOpacity(0.12) : Colors.blue.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: (isAdmin ? Colors.green : Colors.blue).withOpacity(0.25),
                                      width: 0.5,
                                    ),
                                  ),
                                  child: Text(
                                    user.role.toUpperCase(),
                                    style: TextStyle(
                                      color: isAdmin
                                          ? (isDark ? Colors.green.shade300 : Colors.green.shade700)
                                          : (isDark ? Colors.blue.shade300 : Colors.blue.shade700),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 10,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Divider(
                                height: 1, 
                                thickness: 1,
                                color: isDark ? Colors.white.withOpacity(0.06) : const Color(0xFFF1F5F9),
                              ),
                            ),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildInfoRow(Icons.history_rounded, 'Online: ${_formatDate(user.lastSignInTime)}', isDark),
                                      const SizedBox(height: 6),
                                      _buildInfoRow(Icons.app_registration_rounded, 'Tạo lúc: ${_formatDate(user.createdAt)}', isDark),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (user.uid == currentUid)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: theme.primaryColor.withOpacity(isDark ? 0.18 : 0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      'Bạn',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? const Color(0xFF818CF8) : theme.primaryColor,
                                      ),
                                    ),
                                  )
                                else
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Phân quyền',
                                        icon: Icon(Icons.shield_rounded, color: isDark ? const Color(0xFF818CF8) : theme.primaryColor, size: 20),
                                        onPressed: () => _showRoleUpdateDialog(user),
                                        style: IconButton.styleFrom(
                                          backgroundColor: theme.primaryColor.withOpacity(isDark ? 0.15 : 0.08),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          padding: const EdgeInsets.all(10),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      IconButton(
                                        tooltip: 'Xóa người dùng',
                                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                                        onPressed: () => _confirmDeleteUser(user),
                                        style: IconButton.styleFrom(
                                          backgroundColor: Colors.redAccent.withOpacity(isDark ? 0.15 : 0.08),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          padding: const EdgeInsets.all(10),
                                        ),
                                      ),
                                    ],
                                  )
                              ],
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
        );
  }

  Widget _buildInfoRow(IconData icon, String text, bool isDark) {
    return Row(
      children: [
        Icon(icon, size: 14, color: isDark ? Colors.white30 : Colors.grey.shade500),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 12, color: isDark ? Colors.white60 : Colors.grey.shade600, fontWeight: FontWeight.w500),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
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