import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/host/host_booking_model.dart';
import 'package:app_stayly/providers/admin/admin_dashboard_provider.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/notification/notification_provider.dart';
import 'package:app_stayly/widgets/admin/admin_common_widgets.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_avatar.dart';
import 'package:app_stayly/widgets/common/stayly_data_card.dart';
import 'package:app_stayly/widgets/common/stayly_section_header.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_stat_card.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/host/host_revenue_chart.dart';
import 'package:app_stayly/widgets/host/host_status_chip.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<AdminDashboardProvider?>(context, listen: false)?.load();
      Provider.of<NotificationProvider?>(
        context,
        listen: false,
      )?.fetchNotifications();
    });
  }

  Future<void> _refresh() async {
    final dashboard = Provider.of<AdminDashboardProvider?>(
      context,
      listen: false,
    );
    final notifications = Provider.of<NotificationProvider?>(
      context,
      listen: false,
    );
    await Future.wait([
      if (dashboard != null) dashboard.load(forceRefresh: true),
      if (notifications != null)
        notifications.fetchNotifications(forceRefresh: true),
    ]);
  }

  Future<void> _handleLogout() async {
    final auth = context.read<AuthProvider>();
    final notifications = Provider.of<NotificationProvider?>(
      context,
      listen: false,
    );
    final ok = await auth.logout();
    if (ok) {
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
    final dashboard = Provider.of<AdminDashboardProvider?>(context);
    final unreadCount =
        Provider.of<NotificationProvider?>(context)?.unreadCount ?? 0;
    final user = auth.user;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StaylyAppBar(
        title: 'Stayly Quản trị',
        subtitle: (user?.name ?? '').isNotEmpty
            ? 'Xin chào, ${user!.name}'
            : 'Bảng điều hành hệ thống',
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Thông báo quản trị',
            onPressed: () => context.go('/admin/notifications'),
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              backgroundColor: AppColors.primary,
              label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
          IconButton(
            tooltip: 'Tài khoản quản trị',
            onPressed: () => context.push('/admin/profile'),
            icon: StaylyAvatar(
              name: user?.name ?? 'Admin',
              avatarUrl: user?.avatar,
              size: 30,
            ),
          ),
        ],
      ),
      body: dashboard == null
          ? const StaylyLoadingView(message: 'Đang khởi tạo bảng điều khiển...')
          : dashboard.isUnauthorized
          ? StaylyUnauthorizedView(onAction: _handleLogout)
          : !dashboard.hasLoaded && dashboard.isLoading
          ? const StaylyLoadingView(message: 'Đang tải số liệu hệ thống...')
          : !dashboard.hasLoaded && dashboard.errorMessage != null
          ? StaylyErrorView(
              message: dashboard.errorMessage!,
              onRetry: () => dashboard.load(forceRefresh: true),
            )
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _refresh,
              child: AdminResponsiveContainer(
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.xl,
                  ),
                  children: [
                    if (dashboard.errorMessage != null && dashboard.hasLoaded)
                      _InlineAlertBanner(
                        message: dashboard.errorMessage!,
                        onRetry: _refresh,
                      ),
                    _PendingQueueCard(
                      pendingHosts: dashboard.pendingHostRequestsCount,
                      pendingRooms: dashboard.pendingRoomsCount,
                      onOpenHosts: () =>
                          context.go('/admin/users?tab=requests'),
                      onOpenRooms: () =>
                          context.go('/admin/rooms?status=pending'),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const StaylySectionHeader(
                      title: 'Chỉ số hệ thống',
                      subtitle:
                          'Cập nhật doanh thu thanh toán và quy mô nền tảng',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _AdminKpiGrid(dashboard: dashboard),
                    const SizedBox(height: AppSpacing.lg),
                    if (dashboard.analytics != null) ...[
                      HostRevenueChart(
                        analytics: dashboard.analytics!,
                        onViewDetailTap: () =>
                            context.go('/admin/transactions'),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    StaylySectionHeader(
                      title: 'Đơn đặt gần đây',
                      subtitle: 'Tối đa 5 giao dịch đặt phòng mới nhất',
                      actionLabel: 'Xem tất cả',
                      onAction: () => context.go('/admin/transactions'),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (dashboard.recentBookings.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSubtle,
                          borderRadius: AppRadius.lgAll,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          'Chưa có đơn đặt phòng nào trên hệ thống.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      )
                    else
                      for (final booking in dashboard.recentBookings) ...[
                        _RecentBookingCard(
                          booking: booking,
                          onTap: () => context.go(
                            '/admin/transactions/booking/${booking.id}',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                    const SizedBox(height: AppSpacing.md),
                    const StaylySectionHeader(
                      title: 'Quản lý khác',
                      subtitle: 'Các mục ít dùng hơn, mở thẳng đúng tab',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _ManagementShortcuts(
                      onOpen: (location) => context.go(location),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _ManagementShortcuts extends StatelessWidget {
  const _ManagementShortcuts({required this.onOpen});

  final ValueChanged<String> onOpen;

  static const _items = [
    (
      icon: Icons.place_outlined,
      label: 'Địa điểm',
      hint: 'Thêm, sửa khu vực lưu trú',
      location: '/admin/rooms?tab=locations',
    ),
    (
      icon: Icons.rate_review_outlined,
      label: 'Đánh giá',
      hint: 'Kiểm duyệt bình luận của khách',
      location: '/admin/rooms?tab=reviews',
    ),
    (
      icon: Icons.confirmation_number_outlined,
      label: 'Voucher',
      hint: 'Mã giảm giá & cấp cho khách',
      location: '/admin/promotions?tab=vouchers',
    ),
    (
      icon: Icons.workspace_premium_outlined,
      label: 'Hạng VIP',
      hint: 'Cấp hạng & thành viên',
      location: '/admin/promotions?tab=vip',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    // Material (không phải Container có màu) để ListTile hiện được hiệu ứng chạm.
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < _items.length; i++) ...[
            ListTile(
              leading: Icon(_items[i].icon, color: AppColors.primary),
              title: Text(_items[i].label),
              subtitle: Text(_items[i].hint),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => onOpen(_items[i].location),
            ),
            if (i < _items.length - 1)
              const Divider(height: 1, indent: 56, color: AppColors.border),
          ],
        ],
      ),
    );
  }
}

class _AdminKpiGrid extends StatelessWidget {
  const _AdminKpiGrid({required this.dashboard});

  final AdminDashboardProvider dashboard;

  @override
  Widget build(BuildContext context) {
    final summary = dashboard.analytics?.summary;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = AppBreakpoints.statColumns(constraints.maxWidth);
        const spacing = AppSpacing.sm;
        final itemWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        final cards = [
          StaylyStatCard(
            label: 'Doanh thu PAID',
            value: formatCompactVnd(summary?.totalRevenue ?? 0),
            subtitle:
                'Tháng này: ${formatCompactVnd(summary?.revenueThisMonth ?? 0)}',
            icon: Icons.payments_outlined,
            accentColor: AppColors.primary,
            tintColor: AppColors.primaryTint,
            onTap: () => context.go('/admin/transactions'),
          ),
          StaylyStatCard(
            label: 'Đơn đặt phòng',
            value: '${summary?.totalBookings ?? 0}',
            subtitle: 'Đang hiệu lực: ${summary?.activeBookings ?? 0}',
            icon: Icons.calendar_month_outlined,
            accentColor: AppColors.success,
            tintColor: AppColors.successTint,
            onTap: () => context.go('/admin/transactions'),
          ),
          StaylyStatCard(
            label: 'Người dùng',
            value: '${dashboard.totalUsersCount}',
            subtitle: '${dashboard.pendingHostRequestsCount} hồ sơ chờ duyệt',
            icon: Icons.group_outlined,
            accentColor: AppColors.textPrimary,
            tintColor: AppColors.surfaceSubtle,
            onTap: () => context.go('/admin/users'),
          ),
          StaylyStatCard(
            label: 'Phòng lưu trú',
            value: '${dashboard.totalRoomsCount}',
            subtitle: '${dashboard.pendingRoomsCount} phòng chờ duyệt',
            icon: Icons.home_work_outlined,
            accentColor: AppColors.warning,
            tintColor: AppColors.warningTint,
            onTap: () => context.go('/admin/rooms'),
          ),
        ];

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((card) => SizedBox(width: itemWidth, child: card))
              .toList(growable: false),
        );
      },
    );
  }
}

class _PendingQueueCard extends StatelessWidget {
  const _PendingQueueCard({
    required this.pendingHosts,
    required this.pendingRooms,
    required this.onOpenHosts,
    required this.onOpenRooms,
  });

  final int pendingHosts;
  final int pendingRooms;
  final VoidCallback onOpenHosts;
  final VoidCallback onOpenRooms;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasPending = pendingHosts + pendingRooms > 0;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: hasPending ? AppColors.warningTint : AppColors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(
          color: hasPending
              ? AppColors.warning.withValues(alpha: 0.35)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.pending_actions_rounded,
                color: AppColors.warning,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Cần xử lý ngay',
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          _QueueRow(
            icon: Icons.badge_outlined,
            count: pendingHosts,
            label: '$pendingHosts hồ sơ Chủ nhà chờ duyệt',
            emptyLabel: 'Không có hồ sơ Chủ nhà chờ duyệt',
            onTap: onOpenHosts,
          ),
          const SizedBox(height: AppSpacing.xs),
          _QueueRow(
            icon: Icons.meeting_room_outlined,
            count: pendingRooms,
            label: '$pendingRooms phòng mới chờ duyệt',
            emptyLabel: 'Không có phòng chờ duyệt',
            onTap: onOpenRooms,
          ),
        ],
      ),
    );
  }
}

class _QueueRow extends StatelessWidget {
  const _QueueRow({
    required this.icon,
    required this.count,
    required this.label,
    required this.emptyLabel,
    required this.onTap,
  });

  final IconData icon;
  final int count;
  final String label;
  final String emptyLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasItems = count > 0;
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.mdAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSizes.minTouchTarget + 8,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: hasItems ? AppColors.primary : AppColors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    hasItems ? label : emptyLabel,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: hasItems ? FontWeight.w600 : FontWeight.w400,
                      color: hasItems
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecentBookingCard extends StatelessWidget {
  const _RecentBookingCard({required this.booking, required this.onTap});

  final HostBookingModel booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final roomTitle = booking.room?.tenPhong.trim().isNotEmpty == true
        ? booking.room!.tenPhong
        : 'Phòng #${booking.roomId}';
    final guestName = booking.guest?.name.trim().isNotEmpty == true
        ? booking.guest!.name
        : 'Khách #${booking.guestId}';

    return StaylyDataCard(
      title: 'Đơn #${booking.id} • $roomTitle',
      subtitle:
          '$guestName • ${formatViDate(booking.checkIn)} – ${formatViDate(booking.checkOut)}',
      caption: '${booking.amountLabel}: ${formatVnd(booking.displayAmount)}',
      badge: HostStatusChip.booking(booking),
      onTap: onTap,
    );
  }
}

class _InlineAlertBanner extends StatelessWidget {
  const _InlineAlertBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.errorTint,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.error),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: textTheme.bodySmall?.copyWith(color: AppColors.error),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Thử lại')),
        ],
      ),
    );
  }
}
