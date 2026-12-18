import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/host/host_booking_model.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:app_stayly/widgets/host/host_guest_avatar.dart';
import 'package:app_stayly/widgets/host/host_status_chip.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class HostBookingCard extends StatelessWidget {
  const HostBookingCard({super.key, required this.booking, this.onTap});

  final HostBookingModel booking;
  final VoidCallback? onTap;

  bool _isValidNetworkImageUrl(String? url) {
    if (url == null) return false;
    final uri = Uri.tryParse(url.trim());
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  Widget _buildRoomThumbnail(BuildContext context, String? imageUrl) {
    final hasValidImage = _isValidNetworkImageUrl(imageUrl);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 56,
        height: 56,
        child: hasValidImage
            ? CachedNetworkImage(
                imageUrl: imageUrl!.trim(),
                memCacheWidth: networkImageCacheWidth(context, 56),
                fit: BoxFit.cover,
                placeholder: (_, _) => _roomPlaceholder(),
                errorWidget: (_, _, _) => _roomPlaceholder(),
              )
            : _roomPlaceholder(),
      ),
    );
  }

  Widget _roomPlaceholder() {
    return Container(
      color: HostColors.brandTint,
      alignment: Alignment.center,
      child: const Icon(
        Icons.apartment_rounded,
        size: 26,
        color: HostColors.brand,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roomTitle = booking.room?.tenPhong.trim().isNotEmpty == true
        ? booking.room!.tenPhong
        : 'Phòng lưu trú';

    final content = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HostColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HostColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  roomTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: HostColors.inkPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              HostStatusChip.booking(booking),
            ],
          ),
          if (booking.roomTypeSummaryText != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.meeting_room_outlined,
                  size: 14,
                  color: HostColors.brand,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    booking.roomTypeSummaryText!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: HostColors.brand,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          _GuestInfoRow(
            booking: booking,
            thumbnail: _buildRoomThumbnail(context, booking.room?.anhDaiDien),
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: HostColors.border),
          const SizedBox(height: 10),
          _AmountSummaryRow(booking: booking, showDetailHint: onTap != null),
        ],
      ),
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: content,
      ),
    );
  }
}

class _GuestInfoRow extends StatelessWidget {
  const _GuestInfoRow({required this.booking, required this.thumbnail});

  final HostBookingModel booking;
  final Widget thumbnail;

  @override
  Widget build(BuildContext context) {
    final guestName = booking.bookerName?.trim().isNotEmpty == true
        ? booking.bookerName!
        : (booking.guest?.name.trim().isNotEmpty == true
              ? booking.guest!.name
              : 'Khách đặt phòng');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        thumbnail,
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  HostGuestAvatar(
                    name: guestName,
                    avatarUrl: booking.guest?.avatar,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      guestName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: HostColors.inkPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                (booking.childrenCount > 0 || booking.petsCount > 0)
                    ? '${booking.guestSummaryText} • ${booking.nights} đêm'
                    : '${booking.guestCount} khách • ${booking.nights} đêm',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: HostColors.inkSecondary,
                ),
              ),
              if (booking.createdAt != null) ...[
                const SizedBox(height: 2),
                Text(
                  'Đặt lúc ${formatViDateTime(booking.createdAt!)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: HostColors.inkSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _AmountSummaryRow extends StatelessWidget {
  const _AmountSummaryRow({
    required this.booking,
    required this.showDetailHint,
  });

  final HostBookingModel booking;
  final bool showDetailHint;

  @override
  Widget build(BuildContext context) {
    final amount = booking.displayAmount;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Nhận phòng → Trả phòng',
                style: TextStyle(
                  fontSize: 11.5,
                  color: HostColors.inkSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${formatViDateTime(booking.checkIn)} → ${formatViDateTime(booking.checkOut)}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: HostColors.inkPrimary,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (amount > 0) ...[
              Text(
                formatVnd(amount),
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: booking.hasPaidPayment
                      ? HostColors.success
                      : HostColors.inkPrimary,
                ),
              ),
              const SizedBox(height: 4),
            ],
            HostStatusChip.payment(isPaid: booking.hasPaidPayment),
            // Chip đã ghi "Đã thanh toán" thì không lặp lại; chỉ giải thích số tiền khi chưa trả.
            if (amount > 0 && !booking.hasPaidPayment) ...[
              const SizedBox(height: 2),
              Text(
                booking.amountLabel,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: HostColors.inkSecondary,
                ),
              ),
            ],
            if (booking.refund != null) ...[
              const SizedBox(height: 2),
              Text(
                'Hoàn ${booking.refund!.tyLeHoan}% • ${formatVnd(booking.refund!.soTienHoan)}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: HostColors.danger,
                ),
              ),
            ],
            if (showDetailHint) ...[
              const SizedBox(height: 4),
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Xem chi tiết',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: HostColors.inkSecondary,
                    ),
                  ),
                  SizedBox(width: 2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 15,
                    color: HostColors.inkSecondary,
                  ),
                ],
              ),
            ],
          ],
        ),
      ],
    );
  }
}
