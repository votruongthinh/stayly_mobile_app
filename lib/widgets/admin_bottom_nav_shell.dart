import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/providers/admin/admin_dashboard_provider.dart';
import 'package:app_stayly/providers/profile/profile_provider.dart';
import 'package:app_stayly/widgets/common/stayly_adaptive_nav_shell.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class AdminBottomNavShell extends StatefulWidget {
  const AdminBottomNavShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<AdminBottomNavShell> createState() => _AdminBottomNavShellState();
}

class _AdminBottomNavShellState extends State<AdminBottomNavShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<ProfileProvider?>(
        context,
        listen: false,
      )?.fetchProfile(forceRefresh: true);
    });
  }

  void _onSelect(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = Provider.of<AdminDashboardProvider?>(context);
    final pendingHosts = dashboard?.pendingHostRequestsCount ?? 0;
    final pendingRooms = dashboard?.pendingRoomsCount ?? 0;

    return StaylyAdaptiveNavShell(
      body: widget.navigationShell,
      selectedIndex: widget.navigationShell.currentIndex,
      onDestinationSelected: _onSelect,
      brandLabel: 'Stayly Admin',
      brandIcon: Icons.admin_panel_settings_rounded,
      backgroundColor: AppColors.surfaceSubtle,
      destinations: [
        const StaylyNavItem(
          label: 'Tổng quan',
          icon: Icon(Icons.space_dashboard_outlined),
          selectedIcon: Icon(
            Icons.space_dashboard_rounded,
            color: AppColors.primary,
          ),
        ),
        StaylyNavItem(
          label: 'Người dùng',
          icon: const Icon(Icons.group_outlined),
          selectedIcon: const Icon(
            Icons.group_rounded,
            color: AppColors.primary,
          ),
          badgeCount: pendingHosts,
        ),
        StaylyNavItem(
          label: 'Phòng',
          icon: const Icon(Icons.home_work_outlined),
          selectedIcon: const Icon(
            Icons.home_work_rounded,
            color: AppColors.primary,
          ),
          badgeCount: pendingRooms,
        ),
        const StaylyNavItem(
          label: 'Giao dịch',
          icon: Icon(Icons.receipt_long_outlined),
          selectedIcon: Icon(
            Icons.receipt_long_rounded,
            color: AppColors.primary,
          ),
        ),
        const StaylyNavItem(
          label: 'Ưu đãi',
          icon: Icon(Icons.workspace_premium_outlined),
          selectedIcon: Icon(
            Icons.workspace_premium_rounded,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}
