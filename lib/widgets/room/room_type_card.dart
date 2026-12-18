import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:app_stayly/widgets/room/room_image_gallery.dart';
import 'package:flutter/material.dart';

class RoomTypeThumbnail extends StatelessWidget {
  const RoomTypeThumbnail({super.key, required this.roomType});

  final RoomTypeModel roomType;

  @override
  Widget build(BuildContext context) {
    final photos = roomType.danhSachHinhAnh;
    final image = StaylyNetworkImage(
      imageUrl: roomType.anhDaiDien,
      width: 68,
      height: 68,
      borderRadius: AppRadius.smAll,
      backgroundColor: AppColors.primaryTint,
      fallbackIcon: Icons.king_bed_outlined,
      fallbackIconSize: 28,
      semanticLabel: roomType.tenLoaiPhong,
    );
    if (photos.isEmpty) return image;

    return Semantics(
      button: true,
      label: 'Xem ${photos.length} ảnh của ${roomType.tenLoaiPhong}',
      child: GestureDetector(
        key: ValueKey('room_type_photos_${roomType.id}'),
        onTap: () => showRoomImageViewer(
          context,
          images: photos,
          title: roomType.tenLoaiPhong,
        ),
        child: Stack(
          children: [
            image,
            Positioned(
              left: 4,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 1.5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.photo_library_outlined,
                      size: 10,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${photos.length} ảnh',
                      style: AppTypography.caption.copyWith(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

List<String> roomTypeSpecs(RoomTypeModel roomType) => [
  '${roomType.soKhachToiDa} khách',
  if (roomType.loaiGiuong != null && roomType.loaiGiuong!.trim().isNotEmpty)
    '${roomType.soGiuong} ${roomType.loaiGiuong!.trim()}'
  else
    '${roomType.soGiuong} giường',
  if (roomType.dienTich != null && roomType.dienTich! > 0)
    '${roomType.dienTich!.round()} m²',
];

List<String> roomTypeTags(RoomTypeModel roomType) => [
  if (roomType.coBuaSang) 'Bữa sáng',
  if (roomType.coBanCong) 'Ban công',
  if (roomType.coBonTam) 'Bồn tắm',
  if (!roomType.phongTamRieng) 'Phòng tắm chung',
  if (roomType.huongNhin != null && roomType.huongNhin!.trim().isNotEmpty)
    roomType.huongNhin!.trim(),
];

class RoomTypeCard extends StatelessWidget {
  const RoomTypeCard({
    super.key,
    required this.roomType,
    required this.availability,
    required this.isSelected,
    required this.onTap,
  });

  final RoomTypeModel roomType;
  final RoomTypeAvailabilityModel? availability;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final avail = availability;
    final hasDateRange = avail != null && avail.hasDateRange;
    final remaining = avail?.remainingRooms ?? roomType.soLuongPhong;
    final isSoldOut = hasDateRange && remaining <= 0;
    final holdingCount = hasDateRange
        ? avail.effectiveHoldingRooms(now)
        : (avail?.effectiveActiveHoldingRooms(now) ?? 0);
    final holdExpiry = avail?.earliestHoldExpiresAt;
    final holdExpirySuffix =
        (holdExpiry != null && holdExpiry.toLocal().isAfter(now))
        ? ' · đến ${formatViTime(holdExpiry)}'
        : '';

    final specs = roomTypeSpecs(roomType);
    final tags = roomTypeTags(roomType);

    return Material(
      color: isSelected
          ? AppColors.primaryTint.withValues(alpha: 0.45)
          : AppColors.background,
      borderRadius: AppRadius.mdAll,
      child: InkWell(
        key: ValueKey('hotel_room_type_card_${roomType.id}'),
        borderRadius: AppRadius.mdAll,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            borderRadius: AppRadius.mdAll,
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: isSelected ? 1.6 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RoomTypeThumbnail(roomType: roomType),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _RoomTypeHeaderRow(
                          roomType: roomType,
                          isSelected: isSelected,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          specs.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(fontSize: 12),
                        ),
                        if ((roomType.moTa ?? '').trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          _RoomTypeDescription(text: roomType.moTa!.trim()),
                        ],
                        if (tags.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          _RoomTypeTags(tags: tags),
                        ],
                        const SizedBox(height: 6),
                        _RoomTypePriceRow(
                          roomType: roomType,
                          isSoldOut: isSoldOut,
                          hasDateRange: hasDateRange,
                          holdingCount: holdingCount,
                          remaining: remaining,
                          dateRangeTotal: avail?.soLuongPhong,
                        ),
                        if (holdingCount > 0) ...[
                          const SizedBox(height: 5),
                          _HoldingNotice(
                            roomType: roomType,
                            holdingCount: holdingCount,
                            hasDateRange: hasDateRange,
                            holdExpirySuffix: holdExpirySuffix,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoomTypeDescription extends StatefulWidget {
  const _RoomTypeDescription({required this.text});

  final String text;

  @override
  State<_RoomTypeDescription> createState() => _RoomTypeDescriptionState();
}

class _RoomTypeDescriptionState extends State<_RoomTypeDescription> {
  // shortcut: ước lượng theo số ký tự thay vì đo dòng thật; đổi sang TextPainter nếu thẻ đổi bề rộng nhiều.
  static const int _collapseThreshold = 100;

  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final isLong = widget.text.length > _collapseThreshold;
    final collapsed = isLong && !_expanded;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.text,
          maxLines: collapsed ? 2 : null,
          overflow: collapsed ? TextOverflow.ellipsis : TextOverflow.visible,
          style: AppTypography.caption.copyWith(
            fontSize: 12,
            color: AppColors.textPrimary,
            height: 1.4,
          ),
        ),
        if (isLong)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                _expanded ? 'Thu gọn' : 'Xem thêm',
                style: AppTypography.caption.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.underline,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _RoomTypeHeaderRow extends StatelessWidget {
  const _RoomTypeHeaderRow({required this.roomType, required this.isSelected});

  final RoomTypeModel roomType;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            roomType.tenLoaiPhong,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
              color: isSelected ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Icon(
          isSelected
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          size: 20,
          color: isSelected ? AppColors.primary : AppColors.textSecondary,
        ),
      ],
    );
  }
}

class _RoomTypeTags extends StatelessWidget {
  const _RoomTypeTags({required this.tags});

  final List<String> tags;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: tags.take(3).map((tag) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            tag,
            style: AppTypography.caption.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _RoomTypePriceRow extends StatelessWidget {
  const _RoomTypePriceRow({
    required this.roomType,
    required this.isSoldOut,
    required this.hasDateRange,
    required this.holdingCount,
    required this.remaining,
    required this.dateRangeTotal,
  });

  final RoomTypeModel roomType;
  final bool isSoldOut;
  final bool hasDateRange;
  final int holdingCount;
  final int remaining;

  /// Tổng số phòng trong khoảng ngày đã chọn; chỉ dùng khi [hasDateRange].
  final int? dateRangeTotal;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            '${formatVnd(roomType.giaTien)}/đêm',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
          decoration: BoxDecoration(
            color: isSoldOut
                ? AppColors.errorTint
                : (hasDateRange ? AppColors.successTint : AppColors.surface),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isSoldOut
                  ? AppColors.error.withValues(alpha: 0.35)
                  : (hasDateRange
                        ? AppColors.success.withValues(alpha: 0.35)
                        : AppColors.border),
            ),
          ),
          child: Text(
            isSoldOut
                ? (holdingCount > 0 ? 'Đang có người giữ' : 'Hết phòng')
                : (hasDateRange
                      ? 'Còn $remaining/$dateRangeTotal phòng'
                      : '${roomType.soLuongPhong} phòng'),
            style: AppTypography.caption.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isSoldOut
                  ? AppColors.error
                  : (hasDateRange
                        ? AppColors.success
                        : AppColors.textSecondary),
            ),
          ),
        ),
      ],
    );
  }
}

class _HoldingNotice extends StatelessWidget {
  const _HoldingNotice({
    required this.roomType,
    required this.holdingCount,
    required this.hasDateRange,
    required this.holdExpirySuffix,
  });

  final RoomTypeModel roomType;
  final int holdingCount;
  final bool hasDateRange;
  final String holdExpirySuffix;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey('hotel_room_type_hold_pill_${roomType.id}'),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: AppColors.warningTint,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.hourglass_top_rounded,
            size: 12,
            color: Color(0xFF9A5B00),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              hasDateRange
                  ? 'Đang giữ tạm $holdingCount phòng$holdExpirySuffix'
                  : 'Đang có $holdingCount phòng giữ chỗ$holdExpirySuffix',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF9A5B00),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
