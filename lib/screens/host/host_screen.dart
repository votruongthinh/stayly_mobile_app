import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/host/host_dashboard_provider.dart';
import 'package:app_stayly/providers/notification/notification_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_skeleton.dart';
import 'package:app_stayly/widgets/host/host_overview_header.dart';
import 'package:app_stayly/widgets/host/host_pending_actions_section.dart';
import 'package:app_stayly/widgets/host/host_revenue_chart.dart';
import 'package:app_stayly/widgets/host/host_stat_card.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class HostScreen extends StatefulWidget {
  const HostScreen({super.key});

  @override
  State<HostScreen> createState() => _HostScreenState();
}

class _HostScreenState extends State<HostScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<HostDashboardProvider?>(context, listen: false)?.load();
      Provider.of<NotificationProvider?>(
        context,
        listen: false,
      )?.fetchNotifications();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final dashboard = Provider.of<HostDashboardProvider?>(context);
    final unreadNotifications =
        Provider.of<NotificationProvider?>(context)?.unreadCount ?? 0;

    final body = SafeArea(
      top: false,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          HostOverviewHeader(
            name: user?.name ?? 'Chủ nhà',
            avatarUrl: user?.avatar,
            onAvatarTap: () => context.go('/host/profile'),
            nowOverride: dashboard?.now,
          ),
          const SizedBox(height: 16),
          if (dashboard == null)
            _buildProviderUnavailableFallback(context)
          else ...[
            if (dashboard.errorMessage != null && dashboard.hasLoaded) ...[
              _InlineErrorBanner(
                message: dashboard.errorMessage!,
                onRetry: () => dashboard.load(forceRefresh: true),
              ),
              const SizedBox(height: 14),
            ],
            if (dashboard.isLoading && !dashboard.hasLoaded)
              const _DashboardSkeleton()
            else if (dashboard.errorMessage != null && !dashboard.hasLoaded)
              _DashboardErrorCard(
                message: dashboard.errorMessage!,
                onRetry: () => dashboard.load(forceRefresh: true),
              )
            else if (dashboard.analytics != null) ...[
              HostPendingActionsSection(
                pendingCount: dashboard.pendingBookingsCount,
                pendingBookings: dashboard.pendingBookings,
                awaitingPaymentCount: dashboard.awaitingPaymentCount,
                checkIns: dashboard.todayCheckIns,
                checkOuts: dashboard.todayCheckOuts,
                onViewAllTap: () => context.go('/host/bookings'),
                onBookingTap: (id) => context.push('/host/bookings/$id'),
              ),
              const SizedBox(height: 16),
              HostOverviewKpiStrip(
                analytics: dashboard.analytics!,
                totalRooms: dashboard.totalRooms,
                approvedRooms: dashboard.approvedRoomsCount,
                onRevenueTap: () => context.push('/host/revenue'),
                onBookingsTap: () => context.go('/host/bookings'),
                onRoomsTap: () => context.go('/host/rooms'),
              ),
              const SizedBox(height: 16),
              _QuickActions(
                onCalendarTap: () => context.go('/host/bookings?mode=calendar'),
                onReviewsTap: () => context.push('/host/reviews'),
                onAddRoomTap: () => context.push('/host/rooms/create'),
              ),
              const SizedBox(height: 16),
              HostRevenueChart(
                analytics: dashboard.analytics!,
                onViewDetailTap: () => context.push('/host/revenue'),
              ),
              const SizedBox(height: 20),
              HostRecentBookingsSection(
                recentBookings: dashboard.recentBookings,
                onViewAllTap: () => context.go('/host/bookings'),
                onBookingTap: (id) => context.push('/host/bookings/$id'),
              ),
            ],
          ],
        ],
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.surfaceSubtle,
      appBar: StaylyAppBar(
        title: 'Stayly Host',
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Thông báo',
            icon: Badge.count(
              count: unreadNotifications,
              isLabelVisible: unreadNotifications > 0,
              backgroundColor: HostColors.brand,
              child: const Icon(
                Icons.notifications_none_rounded,
                color: HostColors.inkPrimary,
              ),
            ),
            onPressed: () => context.push('/host/notifications'),
          ),
        ],
      ),
      body: dashboard == null
          ? body
          : RefreshIndicator(
              color: HostColors.brand,
              onRefresh: () => dashboard.load(forceRefresh: true),
              child: body,
            ),
    );
  }

  Widget _buildProviderUnavailableFallback(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: HostStatCard(
            label: 'Phòng của tôi',
            value: '—',
            icon: Icons.home_work_outlined,
            onTap: () => context.go('/host/rooms'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: HostStatCard(
            label: 'Đơn đặt phòng',
            value: '—',
            icon: Icons.event_available_outlined,
            accentColor: HostColors.inkPrimary,
            tintColor: HostColors.neutralTint,
            onTap: () => context.go('/host/bookings'),
          ),
        ),
      ],
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onCalendarTap,
    required this.onReviewsTap,
    required this.onAddRoomTap,
  });

  final VoidCallback onCalendarTap;
  final VoidCallback onReviewsTap;
  final VoidCallback onAddRoomTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _QuickActionButton(
            icon: Icons.calendar_month_outlined,
            label: 'Lịch đặt phòng',
            onTap: onCalendarTap,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickActionButton(
            icon: Icons.star_outline_rounded,
            label: 'Đánh giá',
            onTap: onReviewsTap,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickActionButton(
            icon: Icons.add_home_work_outlined,
            label: 'Thêm phòng',
            onTap: onAddRoomTap,
          ),
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HostColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 76),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: HostColors.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: HostColors.brand, size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: HostColors.inkPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  static const _radius = BorderRadius.all(Radius.circular(18));

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        StaylySkeletonBox(height: 120, borderRadius: _radius),
        SizedBox(height: 16),
        StaylySkeletonBox(height: 110, borderRadius: _radius),
        SizedBox(height: 16),
        StaylySkeletonBox(height: 220, borderRadius: _radius),
      ],
    );
  }
}

class _DashboardErrorCard extends StatelessWidget {
  const _DashboardErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: HostColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HostColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 40,
            color: HostColors.danger,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: HostColors.inkPrimary,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: HostColors.brand,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }
}

class _InlineErrorBanner extends StatelessWidget {
  const _InlineErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: HostColors.dangerTint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 18,
            color: HostColors.danger,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                color: HostColors.danger,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: HostColors.danger,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }
}
