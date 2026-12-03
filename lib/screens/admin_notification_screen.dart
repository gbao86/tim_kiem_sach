import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../utils/theme_provider.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/app_empty_state.dart';

class AdminNotificationScreen extends StatefulWidget {
  const AdminNotificationScreen({Key? key}) : super(key: key);

  @override
  State<AdminNotificationScreen> createState() => _AdminNotificationScreenState();
}

class _AdminNotificationScreenState extends State<AdminNotificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  bool _isCheckingAdmin = true;
  bool _isLoading = false;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _checkAdminStatus();
  }

  Future<void> _checkAdminStatus() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final isAdmin = await authService.isAdmin();
    if (mounted) {
      setState(() {
        _isAdmin = isAdmin;
        _isCheckingAdmin = false;
      });
    }
  }

  Future<void> _sendNotification() async {
    if (!_isAdmin || _isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      await AdminService().sendNotificationToAll(
        _titleController.text.trim(),
        _bodyController.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Thông báo đã được gửi đến tất cả người dùng.')),
        );
        _titleController.clear();
        _bodyController.clear();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi gửi thông báo: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: AppBar(title: const Text('Gửi thông báo')),
      body: _isCheckingAdmin
          ? const LoadingIndicator()
          : !_isAdmin
              ? const AppEmptyState(
                  icon: Icons.lock_outline_rounded,
                  iconColor: AppColors.danger,
                  title: 'Từ chối truy cập',
                  message: 'Chỉ quản trị viên mới có quyền gửi thông báo đẩy toàn hệ thống.',
                )
              : SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surface(isDark),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.border(isDark)),
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.primarySoft(isDark),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(Icons.campaign_outlined, color: primary, size: 24),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Thông báo toàn hệ thống',
                                          style: TextStyle(
                                            fontSize: 16.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary(isDark),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Gửi push notification đến toàn bộ người dùng đã cài app.',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.textSecondary(isDark),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 22),
                              TextFormField(
                                controller: _titleController,
                                enabled: !_isLoading,
                                decoration: const InputDecoration(
                                  labelText: 'Tiêu đề thông báo',
                                  hintText: 'VD: Sách mới nổi bật tuần này',
                                  prefixIcon: Icon(Icons.title_rounded, size: 20),
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tiêu đề' : null,
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _bodyController,
                                enabled: !_isLoading,
                                maxLines: 5,
                                decoration: const InputDecoration(
                                  labelText: 'Nội dung thông báo',
                                  hintText: 'Nhập nội dung chi tiết...',
                                  alignLabelWithHint: true,
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty) ? 'Vui lòng nhập nội dung' : null,
                              ),
                              const SizedBox(height: 22),
                              SizedBox(
                                height: 50,
                                child: ElevatedButton.icon(
                                  onPressed: _isLoading ? null : _sendNotification,
                                  icon: _isLoading
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : const Icon(Icons.send_rounded, size: 19),
                                  label: Text(_isLoading ? 'Đang gửi...' : 'Gửi thông báo'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
    );
  }
}
