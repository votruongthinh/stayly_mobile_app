import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/host/host_booking_model.dart';
import 'package:app_stayly/widgets/common/stayly_status_badge.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:flutter/material.dart';

class HostStatusChip extends StatelessWidget {
  const HostStatusChip({
    super.key,
    required this.label,
    required this.foregroundColor,
    required this.backgroundColor,
    this.icon,
  });

  final String label;
  final Color foregroundColor;
  final Color backgroundColor;
  final IconData? icon;

  /// Trạng thái booking ánh xạ trực tiếp 1-1 từ `trang_thai` của Backend (không suy diễn theo ngày).
  factory HostStatusChip.booking(HostBookingModel booking) {
    final normalized = booking.status.toLowerCase().trim();
    // Với chủ nhà, đơn pending đã có tiền là việc cần xác nhận, không phải "chờ thanh toán".
    final label = booking.isPending && booking.hasPaidPayment
        ? 'Chờ xác nhận'
        : bookingStatusLabel(booking.status);
    if (normalized == 'pending') {
      return HostStatusChip(
        label: label,
        foregroundColor: HostColors.warning,
        backgroundColor: HostColors.warningTint,
        icon: Icons.schedule_rounded,
      );
    }
    if (normalized == 'confirmed') {
      return HostStatusChip(
        label: label,
        foregroundColor: const Color(0xFF1565C0),
        backgroundColor: const Color(0xFFE3F2FD),
        icon: Icons.check_circle_outline_rounded,
      );
    }
    if (normalized == 'checked_in') {
      return HostStatusChip(
        label: label,
        foregroundColor: const Color(0xFF00695C),
        backgroundColor: const Color(0xFFE0F2F1),
        icon: Icons.meeting_room_outlined,
      );
    }
    if (normalized == 'completed') {
      return HostStatusChip(
        label: label,
        foregroundColor: HostColors.success,
        backgroundColor: HostColors.successTint,
        icon: Icons.task_alt_rounded,
      );
    }
    if (normalized == 'expired') {
      return HostStatusChip(
        label: label,
        foregroundColor: HostColors.danger,
        backgroundColor: HostColors.dangerTint,
        icon: Icons.timer_off_outlined,
      );
    }
    if (normalized == 'no_show') {
      return HostStatusChip(
        label: label,
        foregroundColor: const Color(0xFF6A1B9A),
        backgroundColor: const Color(0xFFF3E5F5),
        icon: Icons.person_off_outlined,
      );
    }
    if (normalized == 'cancelled') {
      return HostStatusChip(
        label: label,
        foregroundColor: HostColors.danger,
        backgroundColor: HostColors.dangerTint,
        icon: Icons.cancel_outlined,
      );
    }
    return HostStatusChip(
      label: label,
      foregroundColor: HostColors.inkSecondary,
      backgroundColor: HostColors.neutralTint,
    );
  }

  factory HostStatusChip.payment({required bool isPaid}) {
    if (isPaid) {
      return const HostStatusChip(
        label: 'Đã thanh toán',
        foregroundColor: HostColors.success,
        backgroundColor: HostColors.successTint,
        icon: Icons.payments_outlined,
      );
    }
    return const HostStatusChip(
      label: 'Chưa thanh toán',
      foregroundColor: HostColors.inkSecondary,
      backgroundColor: HostColors.neutralTint,
      icon: Icons.hourglass_bottom_rounded,
    );
  }

  factory HostStatusChip.room(String? status) {
    switch (status?.toLowerCase().trim()) {
      case 'approved':
        return const HostStatusChip(
          label: 'Đã duyệt',
          foregroundColor: HostColors.success,
          backgroundColor: HostColors.successTint,
        );
      case 'rejected':
        return const HostStatusChip(
          label: 'Từ chối',
          foregroundColor: HostColors.danger,
          backgroundColor: HostColors.dangerTint,
        );
      default:
        return const HostStatusChip(
          label: 'Chờ duyệt',
          foregroundColor: HostColors.warning,
          backgroundColor: HostColors.warningTint,
        );
    }
  }

  factory HostStatusChip.hostRequest(String status) {
    switch (status.toLowerCase().trim()) {
      case 'approved':
        return const HostStatusChip(
          label: 'Đã duyệt',
          foregroundColor: HostColors.success,
          backgroundColor: HostColors.successTint,
        );
      case 'rejected':
        return const HostStatusChip(
          label: 'Từ chối',
          foregroundColor: HostColors.danger,
          backgroundColor: HostColors.dangerTint,
        );
      case 'revoked':
        return const HostStatusChip(
          label: 'Đã thu hồi',
          foregroundColor: HostColors.danger,
          backgroundColor: HostColors.dangerTint,
        );
      default:
        return const HostStatusChip(
          label: 'Đang chờ duyệt',
          foregroundColor: HostColors.warning,
          backgroundColor: HostColors.warningTint,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StaylyStatusBadge(
      label: label,
      foregroundColor: foregroundColor,
      backgroundColor: backgroundColor,
      icon: icon,
    );
  }
}
