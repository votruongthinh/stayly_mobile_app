import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/models/host/host_request_model.dart';
import 'package:app_stayly/models/profile/profile_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/notification/notification_provider.dart';
import 'package:app_stayly/providers/profile/profile_provider.dart';
import 'package:app_stayly/widgets/common/stayly_confirm_dialog.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/host/host_status_chip.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:app_stayly/widgets/profile/profile_avatar_header.dart';
import 'package:app_stayly/widgets/profile/profile_menu_item.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class HostProfileScreen extends StatefulWidget {
  const HostProfileScreen({super.key});

  @override
  State<HostProfileScreen> createState() => _HostProfileScreenState();
}

class _HostProfileScreenState extends State<HostProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final profileProvider = Provider.of<ProfileProvider?>(
        context,
        listen: false,
      );
      profileProvider?.fetchProfile();
      profileProvider?.fetchMyHostRequests();
    });
  }

  Future<void> _handleRefresh() async {
    final profileProvider = Provider.of<ProfileProvider?>(
      context,
      listen: false,
    );
    if (profileProvider == null) return;
    await Future.wait([
      profileProvider.fetchProfile(forceRefresh: true),
      profileProvider.fetchMyHostRequests(forceRefresh: true),
    ]);
  }

  Future<void> _handleLogout(BuildContext context) async {
    final confirmed = (await StaylyConfirmDialog.show(
      context,
      title: 'Đăng xuất',
      message: 'Bạn có chắc chắn muốn đăng xuất khỏi tài khoản Chủ nhà?',
      confirmLabel: 'Đăng xuất',
      cancelLabel: 'Hủy',
    ))?.confirmed;

    if (confirmed != true || !context.mounted) return;

    final auth = context.read<AuthProvider>();
    final profileProvider = Provider.of<ProfileProvider?>(
      context,
      listen: false,
    );
    final notificationProvider = Provider.of<NotificationProvider?>(
      context,
      listen: false,
    );
    final messenger = ScaffoldMessenger.of(context);
    final success = await auth.logout();

    if (success) {
      profileProvider?.clear();
      notificationProvider?.clear();
      return;
    }

    if (context.mounted) {
      messenger.showStaylySnackBar(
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
        : 'Chủ nhà';
    final avatarUrl = displayProfile?.avatar?.trim();
    final requests = profileProvider?.hostRequests ?? const [];
    final latestRequest = requests.isNotEmpty ? requests.first : null;

    final unreadNotifications =
        Provider.of<NotificationProvider?>(context)?.unreadCount ?? 0;

    return Scaffold(
      backgroundColor: AppColors.surfaceSubtle,
      body: Column(
        children: [
          ProfileStickyHeader(
            backgroundColor: HostColors.brand,
            displayName: displayName,
            displayEmail: displayProfile?.email.trim() ?? '',
            avatarUrl: avatarUrl,
            isUploadingAvatar: profileProvider?.isUploadingAvatar ?? false,
            onAvatarTap: () =>
                showProfileAvatarActions(context, avatarUrl: avatarUrl),
            trailing: ProfileHeaderRoleBadge(
              label: displayProfile?.roleLabel ?? 'Chủ nhà',
              color: HostColors.brand,
              icon: Icons.home_work_outlined,
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _handleRefresh,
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
                              key: const Key('host_profile_view_detail_item'),
                              icon: Icons.person_outline_rounded,
                              label: 'Hồ sơ',
                              onTap: () => context.push('/host/profile/detail'),
                            ),
                            ProfileCompactRow(
                              icon: Icons.edit_outlined,
                              label: 'Chỉnh sửa thông tin',
                              onTap: () => context.push('/host/profile/edit'),
                            ),
                            ProfileCompactRow(
                              icon: Icons.photo_camera_outlined,
                              label: 'Đổi ảnh đại diện',
                              onTap: () => context.push(
                                '/host/profile/edit/change-avatar',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ProfileGroupedCard(
                          title: 'Quản lý kinh doanh',
                          children: [
                            ProfileCompactRow(
                              icon: Icons.bar_chart_rounded,
                              label: 'Quản lý doanh thu',
                              onTap: () => context.push('/host/revenue'),
                            ),
                            ProfileCompactRow(
                              icon: Icons.star_outline_rounded,
                              label: 'Quản lý đánh giá',
                              onTap: () => context.push('/host/reviews'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ProfileGroupedCard(
                          title: 'Trạng thái đăng ký Host',
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.md,
                                AppSpacing.xxs,
                                AppSpacing.md,
                                AppSpacing.sm,
                              ),
                              child: _buildHostRequestStatus(
                                context,
                                profileProvider,
                                requests.isEmpty,
                                latestRequest,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ProfileGroupedCard(
                          title: 'Cài đặt',
                          children: [
                            ProfileCompactRow(
                              icon: Icons.notifications_none_rounded,
                              label: 'Thông báo',
                              trailingWidget: unreadNotifications > 0
                                  ? ProfileCountBadge(
                                      count: unreadNotifications,
                                    )
                                  : null,
                              onTap: () => context.push('/host/notifications'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ProfileGroupedCard(
                          title: 'Quản lý tài khoản',
                          children: [
                            ProfileCompactRow(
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
                              onTap: auth.isLoading
                                  ? null
                                  : () => _handleLogout(context),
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

  Widget _buildHostRequestStatus(
    BuildContext context,
    ProfileProvider? profileProvider,
    bool noRequests,
    HostRequestModel? latestRequest,
  ) {
    if (profileProvider?.isLoadingHostRequests == true && noRequests) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: CircularProgressIndicator(color: HostColors.brand),
        ),
      );
    }
    if (profileProvider?.hostRequestErrorMessage != null && noRequests) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            profileProvider!.hostRequestErrorMessage!,
            style: const TextStyle(color: HostColors.danger),
          ),
          TextButton(
            onPressed: () =>
                profileProvider.fetchMyHostRequests(forceRefresh: true),
            child: const Text('Thử lại'),
          ),
        ],
      );
    }
    if (latestRequest == null) {
      return const Text(
        'Chưa ghi nhận đơn đăng ký Host nào.',
        style: TextStyle(fontSize: 13.5, color: HostColors.inkSecondary),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Hồ sơ đăng ký chủ nhà',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            HostStatusChip.hostRequest(latestRequest.trangThai),
          ],
        ),
        const SizedBox(height: 8),
        if (latestRequest.soDienThoai != null)
          Text(
            'SĐT đăng ký: ${latestRequest.soDienThoai}',
            style: const TextStyle(
              fontSize: 13,
              color: HostColors.inkSecondary,
            ),
          ),
        if (latestRequest.cccd != null)
          Text(
            'CCCD: ${latestRequest.cccd}',
            style: const TextStyle(
              fontSize: 13,
              color: HostColors.inkSecondary,
            ),
          ),
        if (latestRequest.ghiChuAdmin != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Ghi chú Admin: ${latestRequest.ghiChuAdmin}',
              style: const TextStyle(
                fontSize: 13,
                color: HostColors.inkPrimary,
              ),
            ),
          ),
      ],
    );
  }
}
