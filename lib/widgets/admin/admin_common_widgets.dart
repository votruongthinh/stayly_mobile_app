import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/widgets/common/stayly_status_badge.dart';
import 'package:flutter/material.dart';

class AdminResponsiveContainer extends StatelessWidget {
  const AdminResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth = AppBreakpoints.maxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

class AdminRoleBadge extends StatelessWidget {
  const AdminRoleBadge({super.key, required this.roleId});

  final int roleId;

  @override
  Widget build(BuildContext context) {
    if (roleId == 1) {
      return StaylyStatusBadge.primary(
        'Quản trị viên',
        icon: Icons.admin_panel_settings_outlined,
      );
    }
    if (roleId == 3) {
      return StaylyStatusBadge.success(
        'Chủ nhà',
        icon: Icons.home_work_outlined,
      );
    }
    return StaylyStatusBadge.neutral(
      'Khách hàng',
      icon: Icons.person_outline_rounded,
    );
  }
}
