import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/widgets/common/stayly_horizontal_photo_strip.dart';
import 'package:app_stayly/widgets/host/host_status_chip.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:app_stayly/widgets/room/room_image_gallery.dart';
import 'package:flutter/material.dart';

class HostRoomCard extends StatelessWidget {
  const HostRoomCard({
    super.key,
    required this.room,
    required this.onTap,
    this.onEditTap,
    this.onImagesTap,
  });

  final RoomModel room;
  final VoidCallback onTap;
  final VoidCallback? onEditTap;
  final VoidCallback? onImagesTap;

  @override
  Widget build(BuildContext context) {
    final images = room.danhSachHinhAnhTrinhBay;
    final guests = room.khach ?? 0;
    final bedrooms = room.phongNgu ?? 0;
    final priceText = (room.isHotel && room.hasActiveRoomTypes)
        ? 'Từ ${formatVnd(room.giaTien)}'
        : formatVnd(room.giaTien);

    return Material(
      color: HostColors.surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: HostColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: StaylyHorizontalPhotoStrip(
                  images: images,
                  roomTitle: room.tenPhong,
                  height: 172,
                  horizontalPadding: 10,
                  outerRadius: 14,
                  tileRadius: 10,
                  enableBentoMosaic: true,
                  enableHorizontalScroll: true,
                  showPhotoCountBadge: true,
                  topLeftOverlay: HostStatusChip.room(room.trangThai),
                  bottomRightOverlay: StaylyFloatingPricePill(
                    priceText: priceText,
                    unitLabel: '/ đêm',
                    compact: true,
                  ),
                  onPhotoTap: (_) => onTap(),
                  onOpenGallery: (idx) => showRoomImageViewer(
                    context,
                    images: images,
                    title: room.tenPhong,
                    initialIndex: idx,
                    onViewDetail: onTap,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.tenPhong,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: HostColors.inkPrimary,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: HostColors.inkSecondary,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            room.diaDiemHienThi,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: HostColors.inkSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$guests khách • $bedrooms PN',
                          style: const TextStyle(
                            fontSize: 12,
                            color: HostColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                    if (onEditTap != null || onImagesTap != null) ...[
                      const SizedBox(height: 10),
                      const Divider(height: 1, color: HostColors.border),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (onImagesTap != null)
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: onImagesTap,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: HostColors.inkPrimary,
                                  side: const BorderSide(
                                    color: HostColors.border,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.photo_library_outlined,
                                  size: 16,
                                ),
                                label: Text(
                                  'Ảnh (${room.danhSachAnhPhong.length})',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          if (onImagesTap != null && onEditTap != null)
                            const SizedBox(width: 8),
                          if (onEditTap != null)
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: onEditTap,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: HostColors.brand,
                                  backgroundColor: HostColors.brandTint,
                                  side: BorderSide.none,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const Icon(Icons.edit_outlined, size: 16),
                                label: const Text(
                                  'Chỉnh sửa',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
