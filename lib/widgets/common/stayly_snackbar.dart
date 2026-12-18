import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// Loại thông báo. Trạng thái được thể hiện bằng icon màu trên nền tối chung,
/// không chỉ dựa vào màu nền.
enum StaylySnackBarType {
  success(Icons.check_circle_rounded, AppColors.success, Duration(seconds: 3)),
  error(Icons.error_rounded, AppColors.error, Duration(seconds: 5)),
  warning(Icons.warning_amber_rounded, AppColors.warning, Duration(seconds: 5)),
  info(Icons.info_outline_rounded, Colors.white, Duration(seconds: 3));

  const StaylySnackBarType(this.icon, this.iconColor, this.defaultDuration);

  final IconData icon;
  final Color iconColor;
  final Duration defaultDuration;
}

extension StaylySnackBarMessenger on ScaffoldMessengerState {
  static const double _maxWidth = 560;

  /// Thay SnackBar đang hiện (không xếp hàng) bằng thông báo mới.
  void showStaylySnackBar(
    String message, {
    StaylySnackBarType type = StaylySnackBarType.info,
    Duration? duration,
  }) {
    final isWide =
        MediaQuery.sizeOf(context).width >= AppBreakpoints.compactMax;
    hideCurrentSnackBar();
    showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        width: isWide ? _maxWidth : null,
        duration: duration ?? type.defaultDuration,
        content: Row(
          children: [
            Icon(type.icon, color: type.iconColor, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }
}
