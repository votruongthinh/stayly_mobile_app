import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/host/host_booking_model.dart';
import 'package:app_stayly/widgets/host/host_booking_card.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:flutter/material.dart';

/// Đơn chưa thanh toán chỉ là ghi chú (chủ nhà không thao tác được) nên không tính là việc cần làm.
class HostPendingActionsSection extends StatelessWidget {
  const HostPendingActionsSection({
    super.key,
    required this.pendingCount,
    required this.pendingBookings,
    this.awaitingPaymentCount = 0,
    this.checkIns = const [],
    this.checkOuts = const [],
    required this.onViewAllTap,
    required this.onBookingTap,
  });

  final int pendingCount;
  final List<HostBookingModel> pendingBookings;
  final int awaitingPaymentCount;
  final List<HostBookingModel> checkIns;
  final List<HostBookingModel> checkOuts;
  final VoidCallback onViewAllTap;
  final ValueChanged<int> onBookingTap;

  static const _maxPendingRows = 3;

  @override
  Widget build(BuildContext context) {
    final pendingRows = pendingBookings.take(_maxPendingRows).toList();
    final taskCount = pendingCount + checkIns.length + checkOuts.length;

    final rows = <Widget>[
      for (final booking in pendingRows)
        _ActionRow(
          booking: booking,
          verb: 'Xác nhận đơn',
          meta:
              '${formatViDateTime(booking.checkIn)} → ${formatViDateTime(booking.checkOut)}',
          icon: Icons.pending_actions_rounded,
          color: HostColors.warning,
          tint: HostColors.warningTint,
          onTap: () => onBookingTap(booking.id),
        ),
      for (final booking in checkIns)
        _ActionRow(
          booking: booking,
          verb: 'Nhận phòng',
          meta: 'Nhận lúc ${formatViTime(booking.checkIn)}',
          icon: Icons.login_rounded,
          color: HostColors.success,
          tint: HostColors.successTint,
          onTap: () => onBookingTap(booking.id),
        ),
      for (final booking in checkOuts)
        _ActionRow(
          booking: booking,
          verb: 'Trả phòng',
          meta: 'Trả lúc ${formatViTime(booking.checkOut)}',
          icon: Icons.logout_rounded,
          color: HostColors.inkPrimary,
          tint: HostColors.neutralTint,
          onTap: () => onBookingTap(booking.id),
        ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HostColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: pendingCount > 0
              ? HostColors.warning.withValues(alpha: 0.35)
              : HostColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Cần làm hôm nay',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: HostColors.inkPrimary,
                  ),
                ),
              ),
              if (taskCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: HostColors.warningTint,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$taskCount việc',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: HostColors.warning,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (rows.isEmpty)
            const Row(
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 18,
                  color: HostColors.success,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Không có việc cần xử lý hôm nay.',
                    style: TextStyle(
                      fontSize: 13,
                      color: HostColors.inkSecondary,
                    ),
                  ),
                ),
              ],
            )
          else
            for (var i = 0; i < rows.length; i++) ...[
              rows[i],
              if (i < rows.length - 1) const SizedBox(height: 8),
            ],
          if (pendingCount > _maxPendingRows)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onViewAllTap,
                style: TextButton.styleFrom(foregroundColor: HostColors.brand),
                child: Text('Xem tất cả $pendingCount đơn chờ xác nhận'),
              ),
            ),
          if (awaitingPaymentCount > 0) ...[
            const SizedBox(height: 10),
            Text(
              '$awaitingPaymentCount đơn đang chờ khách thanh toán',
              style: const TextStyle(
                fontSize: 12.5,
                color: HostColors.inkSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.booking,
    required this.verb,
    required this.meta,
    required this.icon,
    required this.color,
    required this.tint,
    required this.onTap,
  });

  final HostBookingModel booking;
  final String verb;
  final String meta;
  final IconData icon;
  final Color color;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final roomTitle = booking.room?.tenPhong.trim().isNotEmpty == true
        ? booking.room!.tenPhong
        : 'Phòng lưu trú';
    final guestName = booking.guest?.name.trim().isNotEmpty == true
        ? booking.guest!.name
        : 'Khách đặt phòng';
    final guests = (booking.childrenCount > 0 || booking.petsCount > 0)
        ? booking.guestSummaryText
        : '${booking.guestCount} khách';

    return Material(
      color: HostColors.canvas,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$verb · $guestName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: HostColors.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$roomTitle • $guests',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: HostColors.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: HostColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: HostColors.inkSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HostRecentBookingsSection extends StatelessWidget {
  const HostRecentBookingsSection({
    super.key,
    required this.recentBookings,
    required this.onViewAllTap,
    required this.onBookingTap,
  });

  final List<HostBookingModel> recentBookings;
  final VoidCallback onViewAllTap;
  final ValueChanged<int> onBookingTap;

  static const _maxItems = 3;

  @override
  Widget build(BuildContext context) {
    final items = recentBookings.take(_maxItems).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Đơn đặt gần đây',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: HostColors.inkPrimary,
                ),
              ),
            ),
            TextButton(
              onPressed: onViewAllTap,
              style: TextButton.styleFrom(foregroundColor: HostColors.brand),
              child: const Text('Xem tất cả'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: Text(
                'Chưa có đơn đặt phòng nào',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: HostColors.inkSecondary,
                ),
              ),
            ),
          )
        else
          for (var i = 0; i < items.length; i++) ...[
            HostBookingCard(
              booking: items[i],
              onTap: () => onBookingTap(items[i].id),
            ),
            if (i < items.length - 1) const SizedBox(height: 10),
          ],
      ],
    );
  }
}
