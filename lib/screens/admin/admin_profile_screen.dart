import 'dart:async';

import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/models/profile/profile_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/notification/notification_provider.dart';
import 'package:app_stayly/providers/profile/profile_provider.dart';
import 'package:app_stayly/widgets/common/stayly_confirm_dialog.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/profile/profile_avatar_header.dart';
import 'package:app_stayly/widgets/profile/profile_menu_item.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class AdminProfileScreen extends StatefulWidget {
  const AdminProfileScreen({super.key});

  @override
  State<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends State<AdminProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final profileProvider = Provider.of<ProfileProvider?>(
        context,
        listen: false,
      );
      if (profileProvider != null) unawaited(profileProvider.fetchProfile());
    });
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/admin');
    }
  }

  Future<void> _handleLogout() async {
    final confirmed = await StaylyConfirmDialog.show(
      context,
      title: 'Đăng xuất tài khoản',
      message: 'Bạn có chắc chắn muốn đăng xuất khỏi phiên quản trị?',
      confirmLabel: 'Đăng xuất',
      isDestructive: true,
    );
    if (confirmed?.confirmed != true || !mounted) return;

    final auth = context.read<AuthProvider>();
    final profileProvider = Provider.of<ProfileProvider?>(
      context,
      listen: false,
    );
    final notifications = Provider.of<NotificationProvider?>(
      context,
      listen: false,
    );
    final ok = await auth.logout();
    if (ok) {
      profileProvider?.clear();
      notifications?.clear();
      return;
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showStaylySnackBar(
        auth.errorMessage ?? 'Không thể đăng xuất. Vui lòng thử lại.',
        type: StaylySnackBarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profileProvider = Provider.of<ProfileProvider?>(context);
    final displayProfile =
        profileProvider?.profile ??
        (auth.user != null ? UserProfileModel.fromUserModel(auth.user!) : null);

    final displayName = (displayProfile?.name.trim().isNotEmpty ?? false)
        ? displayProfile!.name.trim()
        : 'Quản trị viên';
    final avatarUrl = displayProfile?.avatar?.trim();
    final unreadNotifications =
        Provider.of<NotificationProvider?>(context)?.unreadCount ?? 0;

    return Scaffold(
      backgroundColor: AppColors.surfaceSubtle,
      body: Column(
        children: [
          ProfileStickyHeader(
            backgroundColor: AppColors.primary,
            displayName: displayName,
            displayEmail: displayProfile?.email.trim() ?? '',
            avatarUrl: avatarUrl,
            isUploadingAvatar: profileProvider?.isUploadingAvatar ?? false,
            onAvatarTap: () =>
                showProfileAvatarActions(context, avatarUrl: avatarUrl),
            onBack: _goBack,
            trailing: const ProfileHeaderRoleBadge(
              label: 'Quản trị viên',
              color: AppColors.primary,
              icon: Icons.admin_panel_settings_outlined,
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                await profileProvider?.fetchProfile(forceRefresh: true);
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.xl,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ProfileGroupedCard(
                          title: 'Tài khoản của tôi',
                          children: [
                            ProfileCompactRow(
                              key: const Key('admin_profile_view_detail_item'),
                              icon: Icons.person_outline_rounded,
                              label: 'Hồ sơ',
                              onTap: () =>
                                  context.push('/admin/profile/detail'),
                            ),
                            ProfileCompactRow(
                              icon: Icons.edit_outlined,
                              label: 'Chỉnh sửa thông tin',
                              onTap: () => context.push('/admin/profile/edit'),
                            ),
                            ProfileCompactRow(
                              icon: Icons.photo_camera_outlined,
                              label: 'Đổi ảnh đại diện',
                              onTap: () =>
                                  context.push('/admin/profile/change-avatar'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ProfileGroupedCard(
                          title: 'Quản trị',
                          children: [
                            ProfileCompactRow(
                              icon: Icons.notifications_none_rounded,
                              label: 'Thông báo quản trị',
                              trailingWidget: unreadNotifications > 0
                                  ? ProfileCountBadge(
                                      count: unreadNotifications,
                                    )
                                  : null,
                              onTap: () => context.push('/admin/notifications'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ProfileGroupedCard(
                          title: 'Quản lý tài khoản',
                          children: [
                            ProfileCompactRow(
                              key: const Key('admin_profile_logout_item'),
                              icon: Icons.logout_rounded,
                              iconColor: AppColors.error,
                              label: auth.isLoading
                                  ? 'Đang đăng xuất...'
                                  : 'Đăng xuất',
                              labelColor: AppColors.error,
                              trailingWidget: auth.isLoading
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.error,
                                      ),
                                    )
                                  : null,
                              showChevron: !auth.isLoading,
                              onTap: auth.isLoading ? null : _handleLogout,
                            ),
                          ],
                        ),
                      ],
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
}
