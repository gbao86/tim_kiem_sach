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
  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final authService = Provider.of<AuthService>(context);
    final isDarkMode = themeProvider.isDarkMode;

    // Tránh khóa toàn bộ màn hình Cài đặt khi role đang tải hoặc offline; mặc định 'user' cho đến khi đồng bộ xong.
    final userRole = authService.firestoreRole ?? 'user';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Cài đặt',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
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
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
        child: Column(
          children: [
            // 1. Profile Header
            _buildProfileHeader(authService, isDarkMode, userRole),
            const SizedBox(height: 24),

            // 2. Giao diện Section
            _buildSectionTitle('GIAO DIỆN'),
            _buildSettingsCard(children: [
              SwitchListTile.adaptive(
                secondary: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (isDarkMode ? Colors.amber : Colors.blue).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    color: isDarkMode ? Colors.amber[600] : Colors.blue[600],
                    size: 22,
                  ),
                ),
                title: const Text('Chế độ tối', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                subtitle: Text(isDarkMode ? 'Đang bật' : 'Đang tắt', style: const TextStyle(fontSize: 12)),
                value: isDarkMode,
                onChanged: (val) => themeProvider.toggleTheme(),
                activeColor: isDarkMode ? Colors.amber[600] : Colors.blue[600],
              ),
            ]),

            const SizedBox(height: 24),

            // 3. Quản lý cá nhân Section
            _buildSectionTitle('QUẢN LÝ CÁ NHÂN'),
            _buildSettingsCard(children: [
              _buildListTile(
                icon: Icons.favorite_rounded,
                color: Colors.redAccent,
                title: 'Sách yêu thích',
                onTap: () => Navigator.pushNamed(context, '/favorites'),
              ),
              _buildListTile(
                icon: Icons.history_rounded,
                color: Colors.blueAccent,
                title: 'Lịch sử tìm kiếm',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const HistoryScreen()),
                  );
                },
              ),
              _buildListTile(
                icon: Icons.logout_rounded,
                color: Colors.blueGrey,
                title: 'Đăng xuất',
                onTap: () => _confirmSignOut(authService),
              ),
            ]),

            // 4. Admin Section
            if (userRole == 'admin') ...[
              const SizedBox(height: 24),
              _buildSectionTitle('QUẢN TRỊ HỆ THỐNG'),
              _buildSettingsCard(
                children: [
                  _buildListTile(
                    icon: Icons.group_rounded,
                    color: Colors.indigo,
                    title: 'Quản lý người dùng',
                    onTap: () => Navigator.pushNamed(context, '/admin/users'),
                  ),
                  _buildListTile(
                    icon: Icons.analytics_rounded,
                    color: Colors.teal,
                    title: 'Thống kê và biểu đồ',
                    onTap: () => Navigator.pushNamed(context, '/admin/analytics'),
                  ),
                  _buildListTile(
                    icon: Icons.notifications_active_rounded,
                    color: Colors.orange,
                    title: 'Gửi thông báo',
                    onTap: () => Navigator.pushNamed(context, '/admin/notifications'),
                  ),
                  _buildListTile(
                    icon: Icons.traffic_rounded,
                    color: Colors.purple,
                    title: 'Lưu lượng truy cập',
                    onTap: () => Navigator.pushNamed(context, '/admin/traffic'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // --- WIDGET HELPER ---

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
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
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
          SnackBar(content: Text('Đăng xuất thất bại: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Widget _buildProfileHeader(AuthService auth, bool isDark, String userRole) {
    final photoUrl = auth.user?.photoURL?.trim() ?? '';
    final hasPhoto = photoUrl.isNotEmpty;
    final rawName = auth.user?.displayName?.trim() ?? '';
    final displayName = rawName.isNotEmpty ? rawName : 'Người dùng Jisy';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF3730A3), const Color(0xFF5B21B6)] // Indigo - Purple Dark
              : [const Color(0xFF4F46E5), const Color(0xFF7C3AED)], // Indigo - Purple Light
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4F46E5).withOpacity(isDark ? 0.2 : 0.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(
              color: Colors.white24,
              shape: BoxShape.circle,
            ),
            child: CircleAvatar(
              radius: 35,
              backgroundColor: Colors.white24,
              backgroundImage: hasPhoto ? NetworkImage(photoUrl) : null,
              onBackgroundImageError: hasPhoto ? (_, __) {} : null,
              child: !hasPhoto
                  ? const Icon(Icons.person_rounded, size: 40, color: Colors.white)
                  : null,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 0.2),
                ),
                const SizedBox(height: 2),
                Text(
                  auth.user?.email ?? 'N/A',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: Text(
                    userRole.toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                  ),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: TextStyle(
            fontSize: 12, 
            fontWeight: FontWeight.bold, 
            color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
            letterSpacing: 1.2,
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsCard({required List<Widget> children}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildListTile({
    required IconData icon,
    required Color color,
    required String title,
    required VoidCallback onTap
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 22),
      ),
      title: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
      onTap: onTap,
    );
  }
}