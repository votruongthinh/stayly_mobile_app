import 'dart:async';

import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/host/host_request_model.dart';
import 'package:app_stayly/models/vip/vip_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/favorite/favorite_provider.dart';
import 'package:app_stayly/providers/notification/notification_provider.dart';
import 'package:app_stayly/providers/profile/profile_provider.dart';
import 'package:app_stayly/providers/vip/vip_provider.dart';
import 'package:app_stayly/providers/voucher/voucher_provider.dart';
import 'package:app_stayly/screens/vip/vip_membership_screen.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_status_badge.dart';
import 'package:app_stayly/widgets/profile/profile_avatar_header.dart';
import 'package:app_stayly/widgets/profile/profile_info_section.dart';
import 'package:app_stayly/widgets/profile/profile_menu_item.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final profileProvider = context.read<ProfileProvider>();
      unawaited(profileProvider.fetchProfile());
      unawaited(profileProvider.fetchMyHostRequests());
      final vipProvider = Provider.of<VipProvider?>(context, listen: false);
      if (vipProvider != null) {
        unawaited(vipProvider.loadMyVip());
      }
      final voucherProvider = Provider.of<VoucherProvider?>(
        context,
        listen: false,
      );
      if (voucherProvider != null) {
        unawaited(voucherProvider.loadGuestVouchers());
      }
    });
  }

  Future<void> _refreshProfile() async {
    final profileProvider = context.read<ProfileProvider>();
    final vipProvider = Provider.of<VipProvider?>(context, listen: false);
    final voucherProvider = Provider.of<VoucherProvider?>(
      context,
      listen: false,
    );
    await Future.wait([
      profileProvider.fetchProfile(forceRefresh: true),
      profileProvider.fetchMyHostRequests(forceRefresh: true),
      if (vipProvider != null) vipProvider.loadMyVip(forceRefresh: true),
      if (voucherProvider != null)
        voucherProvider.loadGuestVouchers(forceRefresh: true),
    ]);
  }

  Future<void> _handleAvatarTap(String? avatarUrl) {
    return showProfileAvatarActions(context, avatarUrl: avatarUrl);
  }

  void _showAboutStaylySheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: AppRadius.smAll,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Về Stayly', style: AppTypography.heading2),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Stayly là nền tảng đặt phòng và lưu trú hiện đại kết nối du khách với hàng nghìn chỗ nghỉ chất lượng tại Việt Nam.\n\n'
                  '• Tích hợp hạng thành viên Stayly VIP 5 cấp (Đồng → Diamond) giảm trực tiếp theo từng đơn đặt phòng.\n'
                  '• Kho & Ví Voucher linh hoạt, thanh toán nhanh qua VietQR và theo dõi chuyến đi minh bạch.',
                  style: AppTypography.body.copyWith(height: 1.55),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('Đóng'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSupportBottomSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: AppRadius.smAll,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Hỗ trợ & Chính sách Stayly',
                  style: AppTypography.heading2,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '• Hỗ trợ thanh toán trực tuyến qua Ví điện tử, Chuyển khoản VietQR và Thẻ nội địa/quốc tế ngay trong ứng dụng.\n'
                  '• Theo dõi trạng thái đặt phòng, hóa đơn và lịch sử hoàn/hủy ngay trong mục Chuyến đi.\n'
                  '• Liên hệ bộ phận chăm sóc khách hàng qua email support@stayly.vn khi cần hỗ trợ khẩn cấp.',
                  style: AppTypography.body.copyWith(height: 1.55),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('Đã hiểu'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Đăng xuất tài khoản'),
        content: const Text('Bạn có chắc chắn muốn đăng xuất khỏi Stayly?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    context.read<ProfileProvider>().clear();
    try {
      context.read<NotificationProvider>().clear();
    } catch (_) {
      // Optional in standalone widget tests.
    }
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    context.go('/login');
  }

  Future<void> _openHostRequestSheet(
    BuildContext sheetContext, {
    String? initialPhone,
  }) async {
    final messenger = ScaffoldMessenger.of(sheetContext);
    final submitted = await showModalBottomSheet<bool>(
      context: sheetContext,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (_) => _HostRequestFormSheet(initialPhone: initialPhone),
    );

    if (submitted == true && mounted) {
      messenger.showStaylySnackBar(
        'Đã gửi yêu cầu trở thành Chủ nhà. Vui lòng chờ quản trị viên duyệt.',
        type: StaylySnackBarType.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final profileProvider = context.watch<ProfileProvider>();

    final profile = profileProvider.profile;
    final authUser = authProvider.user;
    final displayName = (profile?.name.trim().isNotEmpty ?? false)
        ? profile!.name.trim()
        : (authUser?.name.trim().isNotEmpty ?? false)
        ? authUser!.name.trim()
        : 'Khách Stayly';
    final displayEmail = (profile?.email.trim().isNotEmpty ?? false)
        ? profile!.email.trim()
        : (authUser?.email.trim() ?? '');
    final avatarUrl = profile?.avatar ?? authUser?.avatar;
    final effectiveRoleId = profile?.roleId ?? authUser?.roleId ?? 2;
    final latestHostRequest = profileProvider.hostRequests.isNotEmpty
        ? profileProvider.hostRequests.first
        : null;

    final unreadNotifications =
        Provider.of<NotificationProvider?>(context)?.unreadCount ?? 0;
    final savedCount =
        Provider.of<FavoriteProvider?>(context)?.favorites.length ?? 0;
    final availableVoucherCount =
        Provider.of<VoucherProvider?>(
          context,
        )?.availableWalletVouchers.length ??
        0;
    final vipOverview = Provider.of<VipProvider?>(context)?.myOverview;
    final vipTier = vipOverview?.member?.hangVip;
    final vipColor = vipThemeColorForCode(vipTier?.maHang);
    final vipTierName = vipTier?.tenHang ?? 'Đồng';
    final vipTrailingLabel = vipTier != null && vipTier.tyLeGiamGia > 0
        ? '$vipTierName (-${vipTier.tyLeGiamGia.toStringAsFixed(0)}%)'
        : vipTierName;

    return Scaffold(
      backgroundColor: AppColors.surfaceSubtle,
      body: Column(
        children: [
          ProfileStickyHeader(
            backgroundColor: vipColor,
            displayName: displayName,
            displayEmail: displayEmail,
            avatarUrl: avatarUrl,
            isUploadingAvatar: profileProvider.isUploadingAvatar,
            onAvatarTap: () => _handleAvatarTap(avatarUrl),
            trailing: _VipHeaderPillBadge(
              tierName: vipTierName,
              tierCode: vipTier?.maHang,
              tierColor: vipColor,
              onTap: () => context.push('/home/vip'),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _refreshProfile,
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
                        if (profileProvider.errorMessage != null) ...[
                          ProfileErrorBanner(
                            message: profileProvider.errorMessage!,
                            isRetrying: profileProvider.isLoading,
                            onRetry: _refreshProfile,
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        _ProfileLoyaltyHighlightCard(
                          vipColor: vipColor,
                          vipTier: vipTier,
                          nextTier: vipOverview?.nextTier,
                          progress: vipOverview?.progress,
                          availableVoucherCount: availableVoucherCount,
                          onVouchersTap: () => context.go('/home/vouchers'),
                          onExploreVipTap: () => context.push('/home/vip'),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _buildAccountSection(savedCount),
                        const SizedBox(height: AppSpacing.md),
                        _buildMembershipSection(
                          vipColor: vipColor,
                          vipTrailingLabel: vipTrailingLabel,
                          availableVoucherCount: availableVoucherCount,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _buildSettingsSection(unreadNotifications),
                        ..._buildHostRequestEntries(
                          roleId: effectiveRoleId,
                          latestHostRequest: latestHostRequest,
                          profilePhone: profile?.phone,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _buildHelpSection(),
                        const SizedBox(height: AppSpacing.md),
                        _buildAccountManagementSection(authProvider.isLoading),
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

  Widget _buildAccountSection(int savedCount) {
    return ProfileGroupedCard(
      title: 'Tài khoản của tôi',
      children: [
        ProfileCompactRow(
          key: const Key('profile_view_detail_item'),
          icon: Icons.person_outline_rounded,
          label: 'Hồ sơ',
          onTap: () => context.push('/home/profile/detail'),
        ),
        ProfileCompactRow(
          icon: Icons.edit_outlined,
          label: 'Chỉnh sửa thông tin',
          onTap: () => context.push('/home/profile/edit'),
        ),
        ProfileCompactRow(
          icon: Icons.photo_camera_outlined,
          label: 'Đổi ảnh đại diện',
          onTap: () => context.push('/home/profile/edit/change-avatar'),
        ),
        ProfileCompactRow(
          icon: Icons.favorite_border_rounded,
          label: 'Đã lưu',
          trailingText: savedCount > 0 ? '$savedCount' : null,
          onTap: () => context.go('/home/trips?tab=saved'),
        ),
        ProfileCompactRow(
          icon: Icons.luggage_outlined,
          label: 'Chuyến đi & Nhận xét của tôi',
          onTap: () => context.go('/home/trips'),
        ),
      ],
    );
  }

  Widget _buildMembershipSection({
    required Color vipColor,
    required String vipTrailingLabel,
    required int availableVoucherCount,
  }) {
    return ProfileGroupedCard(
      title: 'Quyền lợi thành viên',
      children: [
        ProfileCompactRow(
          icon: Icons.workspace_premium_outlined,
          iconColor: vipColor,
          label: 'Stayly VIP',
          trailingWidget: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: vipColor.withValues(alpha: 0.12),
              borderRadius: AppRadius.pillAll,
            ),
            child: Text(
              vipTrailingLabel,
              style: AppTypography.caption.copyWith(
                color: vipColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          onTap: () => context.push('/home/vip'),
        ),
        ProfileCompactRow(
          icon: Icons.confirmation_number_outlined,
          label: 'Kho & Ví Voucher',
          trailingText: availableVoucherCount > 0
              ? '$availableVoucherCount mã'
              : 'Xem ưu đãi',
          onTap: () => context.go('/home/vouchers'),
        ),
      ],
    );
  }

  Widget _buildSettingsSection(int unreadNotifications) {
    return ProfileGroupedCard(
      title: 'Cài đặt',
      children: [
        const ProfileCompactRow(
          icon: Icons.language_rounded,
          label: 'Ngôn ngữ',
          trailingText: 'Tiếng Việt',
          showChevron: false,
        ),
        const ProfileCompactRow(
          icon: Icons.sell_outlined,
          label: 'Giá hiển thị',
          trailingText: 'Theo mỗi đêm',
          showChevron: false,
        ),
        const ProfileCompactRow(
          icon: Icons.payments_outlined,
          label: 'Loại tiền tệ',
          trailingText: '₫ | VND',
          showChevron: false,
        ),
        ProfileCompactRow(
          icon: Icons.notifications_none_rounded,
          label: 'Thông báo',
          trailingWidget: unreadNotifications > 0
              ? ProfileCountBadge(count: unreadNotifications)
              : null,
          onTap: () => context.push('/home/notifications'),
        ),
      ],
    );
  }

  List<Widget> _buildHostRequestEntries({
    required int roleId,
    required HostRequestModel? latestHostRequest,
    required String? profilePhone,
  }) {
    final canReapplyHost =
        roleId == 2 &&
        latestHostRequest != null &&
        (latestHostRequest.isRejected || latestHostRequest.isRevoked);
    final showBecomeHostPrompt = roleId == 2 && latestHostRequest == null;
    return [
      if (latestHostRequest != null) ...[
        const SizedBox(height: AppSpacing.md),
        _HostRequestStatusCard(
          request: latestHostRequest,
          onReapplyTap: canReapplyHost
              ? () => _openHostRequestSheet(
                  context,
                  initialPhone: latestHostRequest.soDienThoai ?? profilePhone,
                )
              : null,
        ),
      ] else if (showBecomeHostPrompt) ...[
        const SizedBox(height: AppSpacing.md),
        _BecomeHostBannerCard(
          onRegisterTap: () =>
              _openHostRequestSheet(context, initialPhone: profilePhone),
        ),
      ],
    ];
  }

  Widget _buildHelpSection() {
    return ProfileGroupedCard(
      title: 'Trợ giúp và thông tin',
      children: [
        ProfileCompactRow(
          icon: Icons.info_outline_rounded,
          label: 'Về Stayly',
          onTap: () => _showAboutStaylySheet(context),
        ),
        ProfileCompactRow(
          icon: Icons.help_outline_rounded,
          label: 'Trung tâm Trợ giúp',
          onTap: () => _showSupportBottomSheet(context),
        ),
      ],
    );
  }

  Widget _buildAccountManagementSection(bool isLoggingOut) {
    return ProfileGroupedCard(
      title: 'Quản lý tài khoản',
      children: [
        ProfileCompactRow(
          icon: Icons.logout_rounded,
          iconColor: AppColors.error,
          label: isLoggingOut ? 'Đang đăng xuất...' : 'Đăng xuất',
          labelColor: AppColors.error,
          trailingWidget: isLoggingOut
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.error,
                  ),
                )
              : null,
          showChevron: !isLoggingOut,
          onTap: isLoggingOut ? null : _handleLogout,
        ),
      ],
    );
  }
}

class _VipHeaderPillBadge extends StatelessWidget {
  const _VipHeaderPillBadge({
    required this.tierName,
    required this.tierCode,
    required this.tierColor,
    required this.onTap,
  });

  final String tierName;
  final String? tierCode;
  final Color tierColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Xem hạng thành viên Stayly VIP $tierName',
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.pillAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('profile_vip_header_pill'),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: AppRadius.pillAll,
              border: Border.all(color: Colors.white.withValues(alpha: 0.85)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  color: Colors.black.withValues(alpha: 0.28),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        vipIconForCode(tierCode),
                        size: 13,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        'VIP',
                        style: AppTypography.caption.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  child: Text(
                    tierName,
                    style: AppTypography.caption.copyWith(
                      color: tierColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileLoyaltyHighlightCard extends StatelessWidget {
  const _ProfileLoyaltyHighlightCard({
    required this.vipColor,
    required this.vipTier,
    required this.nextTier,
    required this.progress,
    required this.availableVoucherCount,
    required this.onVouchersTap,
    required this.onExploreVipTap,
  });

  final Color vipColor;
  final VipTierModel? vipTier;
  final VipTierModel? nextTier;
  final VipProgressModel? progress;
  final int availableVoucherCount;
  final VoidCallback onVouchersTap;
  final VoidCallback onExploreVipTap;

  @override
  Widget build(BuildContext context) {
    final String headline;
    final String subtitle;
    if (nextTier != null && progress != null) {
      headline =
          'Chỉ cần thêm ${formatVnd(progress!.missingSpend)} để lên hạng ${nextTier!.tenHang}';
      subtitle = progress!.missingOrders > 0
          ? 'Hoàn thành thêm ${progress!.missingOrders} chuyến đi để mở khóa ưu đãi ${nextTier!.tyLeGiamGia.toStringAsFixed(0)}%'
          : 'Mở khóa giảm giá ${nextTier!.tyLeGiamGia.toStringAsFixed(0)}% trực tiếp mỗi đơn';
    } else if (vipTier != null) {
      headline = 'Hạng Stayly VIP ${vipTier!.tenHang}';
      subtitle = vipTier!.tyLeGiamGia > 0
          ? 'Đang hưởng giảm giá trực tiếp ${vipTier!.tyLeGiamGia.toStringAsFixed(0)}% khi đặt phòng'
          : 'Tích lũy chuyến đi để mở khóa giảm giá đến 12%';
    } else {
      headline = 'Khám phá quyền lợi Stayly VIP 5 cấp';
      subtitle =
          'Nhận ưu đãi giảm giá trực tiếp & Voucher chào mừng khi lên hạng';
    }

    return Material(
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: onVouchersTap,
              borderRadius: AppRadius.smAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryTint,
                        borderRadius: AppRadius.smAll,
                      ),
                      child: const Icon(
                        Icons.confirmation_number_outlined,
                        size: 17,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Voucher khả dụng',
                        style: AppTypography.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '$availableVoucherCount mã',
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: vipColor.withValues(alpha: 0.08),
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: vipColor.withValues(alpha: 0.22)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          headline,
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: AppTypography.caption.copyWith(height: 1.35),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  FilledButton(
                    onPressed: onExploreVipTap,
                    style: FilledButton.styleFrom(
                      backgroundColor: vipColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      minimumSize: const Size(0, 34),
                      shape: const StadiumBorder(),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Khám phá',
                      style: AppTypography.caption.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BecomeHostBannerCard extends StatelessWidget {
  const _BecomeHostBannerCard({required this.onRegisterTap});

  final VoidCallback onRegisterTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.lgAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onRegisterTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppRadius.lgAll,
            border: Border.all(
              color: AppColors.success.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: AppColors.successTint,
                  borderRadius: AppRadius.mdAll,
                ),
                child: const Icon(
                  Icons.storefront_outlined,
                  size: 20,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Đăng cơ sở lưu trú của bạn lên Stayly',
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.success,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              const Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: AppColors.success,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HostRequestStatusCard extends StatelessWidget {
  const _HostRequestStatusCard({required this.request, this.onReapplyTap});

  final HostRequestModel request;
  final VoidCallback? onReapplyTap;

  @override
  Widget build(BuildContext context) {
    final badge = switch (request.trangThai) {
      'approved' => StaylyStatusBadge.success('Đã duyệt Chủ nhà'),
      'rejected' => StaylyStatusBadge.error('Từ chối đăng ký'),
      'revoked' => StaylyStatusBadge.error('Đã thu hồi quyền Host'),
      _ => StaylyStatusBadge.warning('Đang chờ duyệt Chủ nhà'),
    };

    return ProfileSectionCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Đăng ký Chủ nhà',
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              badge,
            ],
          ),
          if (request.createdAt != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Gửi yêu cầu ngày ${formatViDate(request.createdAt!)}',
              style: AppTypography.caption,
            ),
          ],
          if (request.ghiChuAdmin != null &&
              request.ghiChuAdmin!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Ghi chú: ${request.ghiChuAdmin!}',
              style: AppTypography.caption.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ],
          if (onReapplyTap != null) ...[
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onReapplyTap,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Đăng ký lại làm Chủ nhà'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HostRequestFormSheet extends StatefulWidget {
  const _HostRequestFormSheet({this.initialPhone});

  final String? initialPhone;

  @override
  State<_HostRequestFormSheet> createState() => _HostRequestFormSheetState();
}

class _HostRequestFormSheetState extends State<_HostRequestFormSheet> {
  static final RegExp _cccdPattern = RegExp(r'^[0-9]{9,12}$');
  static final RegExp _phonePattern = RegExp(r'^0[35789]\d{8}$');

  final _formKey = GlobalKey<FormState>();
  final _cccdController = TextEditingController();
  late final TextEditingController _phoneController;
  final _reasonController = TextEditingController();
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(
      text: widget.initialPhone?.trim() ?? '',
    );
  }

  @override
  void dispose() {
    _cccdController.dispose();
    _phoneController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final provider = context.read<ProfileProvider>();
    setState(() => _submitError = null);

    final ok = await provider.submitHostRequest(
      cccd: _cccdController.text.trim(),
      soDienThoai: _phoneController.text.trim(),
      lyDoDangKy: _reasonController.text.trim(),
    );

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _submitError =
            provider.hostRequestErrorMessage ??
            'Không thể gửi yêu cầu đăng ký Host.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = context
        .watch<ProfileProvider>()
        .isSubmittingHostRequest;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        bottomInset + AppSpacing.md,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Đăng ký trở thành Chủ nhà', style: AppTypography.heading3),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Điền thông tin định danh và giới thiệu ngắn để quản trị viên xem xét duyệt.',
                style: AppTypography.caption,
              ),
              if (_submitError != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.08),
                    borderRadius: AppRadius.smAll,
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    _submitError!,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _cccdController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Số CCCD / CMND *',
                  hintText: '9–12 chữ số',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final trimmed = (value ?? '').trim();
                  if (!_cccdPattern.hasMatch(trimmed)) {
                    return 'Số CCCD/CMND phải gồm 9 đến 12 chữ số.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Số điện thoại liên hệ *',
                  hintText: 'Ví dụ: 0912345678',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final trimmed = (value ?? '').trim();
                  if (!_phonePattern.hasMatch(trimmed)) {
                    return 'Nhập số điện thoại Việt Nam hợp lệ (10 chữ số).';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _reasonController,
                minLines: 3,
                maxLines: 5,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Lý do đăng ký / Mô tả chỗ nghỉ *',
                  hintText:
                      'Ví dụ: Tôi sở hữu căn hộ tại Quận 1 và muốn cho thuê dài/ngắn hạn trên Stayly.',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Vui lòng nhập lý do đăng ký trở thành Chủ nhà.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: isSubmitting ? null : _submit,
                  child: isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Gửi yêu cầu đăng ký'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
