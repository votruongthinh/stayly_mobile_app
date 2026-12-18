import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/profile/profile_model.dart';
import 'package:app_stayly/providers/admin/admin_users_provider.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/widgets/admin/admin_common_widgets.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_avatar.dart';
import 'package:app_stayly/widgets/common/stayly_buttons.dart';
import 'package:app_stayly/widgets/common/stayly_confirm_dialog.dart';
import 'package:app_stayly/widgets/common/stayly_detail_section.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class AdminUserDetailScreen extends StatefulWidget {
  const AdminUserDetailScreen({super.key, required this.userId});

  final int userId;

  @override
  State<AdminUserDetailScreen> createState() => _AdminUserDetailScreenState();
}

class _AdminUserDetailScreenState extends State<AdminUserDetailScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  int? _roleId;
  bool? _gender;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final provider = Provider.of<AdminUsersProvider?>(context, listen: false);
      if (provider != null && !provider.hasLoadedUsers) {
        await provider.loadUsers();
      }
      if (mounted) _syncFormFields(provider?.findUserById(widget.userId));
    });
  }

  void _syncFormFields(UserProfileModel? user) {
    if (user == null || _initialized) return;
    _nameCtrl.text = user.name;
    _phoneCtrl.text = user.phone ?? '';
    _roleId = user.roleId;
    _gender = user.gender;
    _initialized = true;
    setState(() {});
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveChanges(
    AdminUsersProvider provider,
    UserProfileModel user,
  ) async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showStaylySnackBar(
        'Họ tên không được để trống.',
        type: StaylySnackBarType.error,
      );
      return;
    }

    final result = await provider.updateUser(
      user.id,
      name: name,
      phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
      gender: _gender,
      roleId: _roleId,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showStaylySnackBar(
      result.message,
      type: result.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  Future<void> _deleteUser(
    AdminUsersProvider provider,
    UserProfileModel user,
  ) async {
    final confirm = await StaylyConfirmDialog.show(
      context,
      title: 'Xóa tài khoản #${user.id}',
      message:
          'Tài khoản ${user.name} (${user.email}) sẽ bị xóa mềm khỏi hệ thống. Tiếp tục?',
      confirmLabel: 'Xóa tài khoản',
      isDestructive: true,
    );
    if (confirm?.confirmed != true || !mounted) return;

    final result = await provider.deleteUser(user.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showStaylySnackBar(
      result.message,
      type: result.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
    if (result.ok) {
      context.go('/admin/users');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AdminUsersProvider?>(context);
    final currentAdminId = context.watch<AuthProvider>().user?.id;
    final user = provider?.findUserById(widget.userId);

    if (user != null && !_initialized) {
      _syncFormFields(user);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StaylyAppBar(title: 'Người dùng #${widget.userId}'),
      body: provider == null
          ? const StaylyLoadingView(message: 'Đang tải thông tin người dùng...')
          : provider.isLoadingUsers && user == null
          ? const StaylyLoadingView(message: 'Đang tải dữ liệu tài khoản...')
          : user == null
          ? StaylyEmptyView(
              icon: Icons.person_search_outlined,
              title: 'Không tìm thấy tài khoản',
              description:
                  'Tài khoản không tồn tại trong trang hiện tại hoặc đã bị xóa.',
              actionLabel: 'Quay lại danh sách',
              onAction: () => context.go('/admin/users'),
            )
          : AdminResponsiveContainer(
              maxWidth: AppBreakpoints.maxFormWidth + 160,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.lgAll,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        StaylyAvatar(
                          name: user.name,
                          avatarUrl: user.avatar,
                          size: 56,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.name,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                user.email,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              AdminRoleBadge(roleId: user.roleId),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  StaylyDetailSection(
                    title: 'Thông tin định danh',
                    children: [
                      StaylyDetailRow(
                        label: 'Mã người dùng',
                        value: '#${user.id}',
                        copyable: true,
                      ),
                      StaylyDetailRow(
                        label: 'Email',
                        value: user.email,
                        copyable: true,
                      ),
                      StaylyDetailRow(
                        label: 'Ngày sinh',
                        value: user.birthDay != null
                            ? formatViDate(user.birthDay!)
                            : 'Chưa cập nhật',
                      ),
                      StaylyDetailRow(
                        label: 'Ngày tạo',
                        value: user.createdAt != null
                            ? formatViDateTime(user.createdAt!)
                            : '—',
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  StaylyDetailSection(
                    title: 'Cập nhật nhanh',
                    children: [
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Họ và tên',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Số điện thoại',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      DropdownButtonFormField<int>(
                        initialValue: _roleId ?? user.roleId,
                        decoration: const InputDecoration(labelText: 'Vai trò'),
                        items: const [
                          DropdownMenuItem(value: 2, child: Text('Khách hàng')),
                          DropdownMenuItem(value: 3, child: Text('Chủ nhà')),
                          DropdownMenuItem(
                            value: 1,
                            child: Text('Quản trị viên'),
                          ),
                        ],
                        onChanged: (value) => setState(() => _roleId = value),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      DropdownButtonFormField<bool>(
                        initialValue: _gender,
                        decoration: const InputDecoration(
                          labelText: 'Giới tính',
                        ),
                        items: const [
                          DropdownMenuItem(value: true, child: Text('Nam')),
                          DropdownMenuItem(value: false, child: Text('Nữ')),
                        ],
                        onChanged: (value) => setState(() => _gender = value),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      StaylyPrimaryButton(
                        label: 'Lưu thay đổi',
                        isLoading: provider.isSubmitting,
                        onPressed: () => _saveChanges(provider, user),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (currentAdminId != user.id)
                    StaylySecondaryButton(
                      label: 'Xóa tài khoản',
                      icon: Icons.delete_outline_rounded,
                      foregroundColor: AppColors.error,
                      borderColor: AppColors.error,
                      isLoading: provider.isSubmitting,
                      onPressed: () => _deleteUser(provider, user),
                    )
                  else
                    Text(
                      'Không thể xóa tài khoản quản trị đang đăng nhập.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                ],
              ),
            ),
    );
  }
}
