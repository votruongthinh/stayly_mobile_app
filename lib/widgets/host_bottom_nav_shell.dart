import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/providers/host/host_dashboard_provider.dart';
import 'package:app_stayly/providers/profile/profile_provider.dart';
import 'package:app_stayly/widgets/common/stayly_adaptive_nav_shell.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class HostBottomNavShell extends StatefulWidget {
  const HostBottomNavShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<HostBottomNavShell> createState() => _HostBottomNavShellState();
}

class _HostBottomNavShellState extends State<HostBottomNavShell> {
  @override
  void initState() {
    super.initState();
    // Đồng bộ lại hồ sơ & roleId thực tế khi vừa vào khu vực Host để kịp thời
    // phát hiện nếu quyền Host đã bị Admin thu hồi trong lúc phiên còn hiệu lực.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<ProfileProvider?>(
        context,
        listen: false,
      )?.fetchProfile(forceRefresh: true);
    });
  }

  void _onTap(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = Provider.of<HostDashboardProvider?>(context);
    final pendingRooms = dashboard?.pendingRoomsCount ?? 0;
    final pendingBookings = dashboard?.pendingBookingsCount ?? 0;

    return StaylyAdaptiveNavShell(
      body: widget.navigationShell,
      selectedIndex: widget.navigationShell.currentIndex,
      onDestinationSelected: _onTap,
      brandLabel: 'Stayly Host',
      brandIcon: Icons.home_work_rounded,
      backgroundColor: AppColors.surfaceSubtle,
      destinations: [
        const StaylyNavItem(
          icon: Icon(Icons.space_dashboard_outlined),
          selectedIcon: Icon(
            Icons.space_dashboard_rounded,
            color: AppColors.primary,
          ),
          label: 'Tổng quan',
        ),
        StaylyNavItem(
          icon: const Icon(Icons.home_work_outlined),
          selectedIcon: const Icon(
            Icons.home_work_rounded,
            color: AppColors.primary,
          ),
          badgeCount: pendingRooms,
          label: 'Phòng',
        ),
        StaylyNavItem(
          icon: const Icon(Icons.calendar_month_outlined),
          selectedIcon: const Icon(
            Icons.calendar_month_rounded,
            color: AppColors.primary,
          ),
          badgeCount: pendingBookings,
          label: 'Đặt phòng',
        ),
        const StaylyNavItem(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded, color: AppColors.primary),
          label: 'Cá nhân',
        ),
      ],
    );
  }
}
