import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../utils/theme_provider.dart';
import 'history_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _confirmSignOut(AuthService authService) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Đăng xuất'),
        content: const Text('Bạn có chắc chắn muốn đăng xuất khỏi tài khoản này không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await authService.signOut();
      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đăng xuất thất bại: $e'), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final authService = Provider.of<AuthService>(context);
    final isDark = themeProvider.isDarkMode;
    final userRole = authService.firestoreRole ?? 'user';

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cá nhân',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary(isDark),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 18),

              // Profile card
              _buildProfileCard(authService, isDark, userRole),
              const SizedBox(height: 24),

              // Giao diện
              _buildSectionLabel('GIAO DIỆN', isDark),
              _buildCard(
                isDark: isDark,
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    secondary: _iconBox(
                      isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                      AppColors.primary(isDark),
                      isDark,
                    ),
                    title: Text(
                      'Chế độ tối',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: AppColors.textPrimary(isDark),
                      ),
                    ),
                    subtitle: Text(
                      isDark ? 'Nền tối dịu mắt khi đọc đêm' : 'Nền giấy ấm Warm Paper',
                      style: TextStyle(fontSize: 12.5, color: AppColors.textMuted(isDark)),
                    ),
                    value: isDark,
                    activeTrackColor: AppColors.primary(isDark),
                    onChanged: (_) => themeProvider.toggleTheme(),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Tài khoản & Tủ sách
              _buildSectionLabel('TÀI KHOẢN', isDark),
              _buildCard(
                isDark: isDark,
                children: [
                  _buildRowTile(
                    icon: Icons.favorite_outline_rounded,
                    title: 'Sách yêu thích',
                    isDark: isDark,
                    onTap: () => Navigator.pushNamed(context, '/favorites'),
                  ),
                  Divider(height: 1, indent: 56, color: AppColors.border(isDark)),
                  _buildRowTile(
                    icon: Icons.history_rounded,
                    title: 'Lịch sử tìm kiếm',
                    isDark: isDark,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const HistoryScreen()),
                    ),
                  ),
                  Divider(height: 1, indent: 56, color: AppColors.border(isDark)),
                  _buildRowTile(
                    icon: Icons.logout_rounded,
                    title: 'Đăng xuất',
                    isDark: isDark,
                    accent: AppColors.danger,
                    onTap: () => _confirmSignOut(authService),
                  ),
                ],
              ),

              // Quản trị viên
              if (userRole == 'admin') ...[
                const SizedBox(height: 22),
                _buildSectionLabel('QUẢN TRỊ HỆ THỐNG', isDark),
                _buildCard(
                  isDark: isDark,
                  children: [
                    _buildRowTile(
                      icon: Icons.group_outlined,
                      title: 'Quản lý người dùng',
                      isDark: isDark,
                      onTap: () => Navigator.pushNamed(context, '/admin/users'),
                    ),
                    Divider(height: 1, indent: 56, color: AppColors.border(isDark)),
                    _buildRowTile(
                      icon: Icons.bar_chart_rounded,
                      title: 'Thống kê & biểu đồ',
                      isDark: isDark,
                      onTap: () => Navigator.pushNamed(context, '/admin/analytics'),
                    ),
                    Divider(height: 1, indent: 56, color: AppColors.border(isDark)),
                    _buildRowTile(
                      icon: Icons.notifications_none_rounded,
                      title: 'Gửi thông báo',
                      isDark: isDark,
                      onTap: () => Navigator.pushNamed(context, '/admin/notifications'),
                    ),
                    Divider(height: 1, indent: 56, color: AppColors.border(isDark)),
                    _buildRowTile(
                      icon: Icons.show_chart_rounded,
                      title: 'Lưu lượng truy cập',
                      isDark: isDark,
                      onTap: () => Navigator.pushNamed(context, '/admin/traffic'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileCard(AuthService auth, bool isDark, String userRole) {
    final photoUrl = auth.user?.photoURL?.trim() ?? '';
    final hasPhoto = photoUrl.isNotEmpty;
    final rawName = auth.user?.displayName?.trim() ?? '';
    final displayName = rawName.isNotEmpty ? rawName : 'Người dùng';
    final primary = AppColors.primary(isDark);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border(isDark)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.primarySoft(isDark),
            backgroundImage: hasPhoto ? NetworkImage(photoUrl) : null,
            onBackgroundImageError: hasPhoto ? (_, __) {} : null,
            child: !hasPhoto ? Icon(Icons.person_rounded, size: 30, color: primary) : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary(isDark),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  auth.user?.email ?? 'Chưa đăng nhập',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary(isDark)),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: userRole == 'admin'
                        ? AppColors.primarySoft(isDark)
                        : AppColors.surfaceAlt(isDark),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    userRole == 'admin' ? 'QUẢN TRỊ VIÊN' : 'THÀNH VIÊN',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: userRole == 'admin' ? primary : AppColors.textSecondary(isDark),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String text, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          color: AppColors.textMuted(isDark),
        ),
      ),
    );
  }

  Widget _buildCard({required bool isDark, required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border(isDark)),
      ),
      child: Column(children: children),
    );
  }

  Widget _iconBox(IconData icon, Color color, bool isDark) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withOpacity(isDark ? 0.16 : 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 20, color: color),
    );
  }

  Widget _buildRowTile({
    required IconData icon,
    required String title,
    required bool isDark,
    required VoidCallback onTap,
    Color? accent,
  }) {
    final color = accent ?? AppColors.primary(isDark);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: _iconBox(icon, color, isDark),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: accent ?? AppColors.textPrimary(isDark),
        ),
      ),
      trailing: Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textMuted(isDark)),
      onTap: onTap,
    );
  }
}
