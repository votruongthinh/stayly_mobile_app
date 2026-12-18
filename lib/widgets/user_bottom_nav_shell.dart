import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/providers/notification/notification_provider.dart';
import 'package:app_stayly/providers/voucher/voucher_provider.dart';
import 'package:app_stayly/widgets/common/stayly_adaptive_nav_shell.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class UserBottomNavShell extends StatefulWidget {
  const UserBottomNavShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<UserBottomNavShell> createState() => _UserBottomNavShellState();
}

class _UserBottomNavShellState extends State<UserBottomNavShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<NotificationProvider?>(
        context,
        listen: false,
      )?.fetchNotifications();
      Provider.of<VoucherProvider?>(
        context,
        listen: false,
      )?.loadGuestVouchers();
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
    final availableVoucherCount =
        Provider.of<VoucherProvider?>(
          context,
        )?.availableWalletVouchers.length ??
        0;

    return StaylyAdaptiveNavShell(
      body: widget.navigationShell,
      selectedIndex: widget.navigationShell.currentIndex,
      onDestinationSelected: _onTap,
      brandLabel: 'Stayly',
      brandIcon: Icons.travel_explore_rounded,
      destinations: [
        const StaylyNavItem(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded, color: AppColors.primary),
          label: 'Trang chủ',
        ),
        const StaylyNavItem(
          icon: Icon(Icons.luggage_outlined),
          selectedIcon: Icon(Icons.luggage, color: AppColors.primary),
          label: 'Chuyến đi',
        ),
        const StaylyNavItem(
          icon: Icon(Icons.auto_awesome_outlined),
          selectedIcon: Icon(
            Icons.auto_awesome_rounded,
            color: AppColors.primary,
          ),
          label: 'Trợ lý AI',
        ),
        StaylyNavItem(
          icon: const Icon(Icons.confirmation_number_outlined),
          selectedIcon: const Icon(
            Icons.confirmation_number_rounded,
            color: AppColors.primary,
          ),
          badgeCount: availableVoucherCount,
          label: 'Voucher',
        ),
        const StaylyNavItem(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded, color: AppColors.primary),
          label: 'Hồ sơ',
        ),
      ],
    );
  }
}
