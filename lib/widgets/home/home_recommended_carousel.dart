import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/widgets/common/stayly_horizontal_photo_strip.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:flutter/material.dart';

class HomeRecommendedCarousel extends StatelessWidget {
  const HomeRecommendedCarousel({
    super.key,
    required this.rooms,
    required this.categoryLabelBuilder,
    required this.onRoomTap,
  });

  final List<RoomModel> rooms;
  final String Function(RoomModel room) categoryLabelBuilder;
  final ValueChanged<RoomModel> onRoomTap;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 1.35);
    final carouselHeight = 172 + 132 * textScale;

    return SizedBox(
      height: carouselHeight,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        scrollDirection: Axis.horizontal,
        itemCount: rooms.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm + 4),
        itemBuilder: (context, index) {
          final room = rooms[index];
          return HomeRecommendedRoomCard(
            key: ValueKey('home_recommended_room_${room.id}'),
            room: room,
            categoryLabel: categoryLabelBuilder(room),
            onTap: () => onRoomTap(room),
          );
        },
      ),
    );
  }
}

/// Thẻ phòng tiêu biểu dành riêng cho carousel Trang chủ:
/// - Chỉ hiển thị 1 ảnh đại diện (`room.anhDaiDien`), không lồng dải ảnh ngang con
///   để thao tác vuốt ngang giữa các phòng luôn mượt mà.
class HomeRecommendedRoomCard extends StatefulWidget {
  const HomeRecommendedRoomCard({
    super.key,
    required this.room,
    required this.categoryLabel,
    required this.onTap,
  });

  final RoomModel room;
  final String categoryLabel;
  final VoidCallback onTap;

  @override
  State<HomeRecommendedRoomCard> createState() =>
      _HomeRecommendedRoomCardState();
}

class _HomeRecommendedRoomCardState extends State<HomeRecommendedRoomCard> {
  bool _isPressed = false;

  String get _bookingBadgeLabel {
    final count = widget.room.soLuotDat;
    if (count > 0) {
      return 'Đạt $count lượt đặt';
    }
    return 'Chỗ ở mới nổi bật';
  }

  String get _capacityBadge {
    final room = widget.room;
    if (room.isHotel && room.hasActiveRoomTypes) {
      return '${room.activeLoaiPhongs.length} hạng phòng';
    }
    if (room.khach != null && room.khach! > 0) {
      return '${room.khach} khách';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final formattedPrice = formatVnd(room.giaTien);
    final displayPrice = (room.isHotel && room.hasActiveRoomTypes)
        ? 'Từ $formattedPrice'
        : formattedPrice;

    return Semantics(
      button: true,
      label: '${room.tenPhong}, $_bookingBadgeLabel, $displayPrice mỗi đêm',
      child: AnimatedScale(
        scale: _isPressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: SizedBox(
          width: 276,
          child: Material(
            color: AppColors.surface,
            borderRadius: AppRadius.lgAll,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              borderRadius: AppRadius.lgAll,
              onHighlightChanged: (pressed) {
                if (_isPressed != pressed) {
                  setState(() => _isPressed = pressed);
                }
              },
              onTap: widget.onTap,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: AppRadius.lgAll,
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppShadows.card,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _RecommendedCardImage(
                      room: room,
                      categoryLabel: widget.categoryLabel,
                      displayPrice: displayPrice,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _RecommendedCardInfo(
                              room: room,
                              bookingBadgeLabel: _bookingBadgeLabel,
                            ),
                            _RecommendedCardFooter(
                              room: room,
                              capacity: _capacityBadge,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomeRecommendedCarouselSkeleton extends StatelessWidget {
  const HomeRecommendedCarouselSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 1.35);
    return SizedBox(
      height: 172 + 132 * textScale,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm + 4),
        itemBuilder: (_, _) => Container(
          width: 276,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 172, color: AppColors.surfaceSubtle),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 20,
                      width: 112,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: AppRadius.pillAll,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 16,
                      width: 200,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: AppRadius.smAll,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 13,
                      width: 140,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: AppRadius.smAll,
                      ),
                    ),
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

class _RecommendedCardImage extends StatelessWidget {
  const _RecommendedCardImage({
    required this.room,
    required this.categoryLabel,
    required this.displayPrice,
  });

  final RoomModel room;
  final String categoryLabel;
  final String displayPrice;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 172,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          StaylyNetworkImage(
            imageUrl: room.anhDaiDien,
            fallbackIcon: Icons.hotel_outlined,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.35, 0.68, 1.0],
                colors: [
                  Colors.black.withValues(alpha: 0.28),
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.32),
                ],
              ),
            ),
          ),
          Positioned(
            top: 10,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.58),
                borderRadius: AppRadius.pillAll,
              ),
              child: Text(
                categoryLabel,
                style: AppTypography.caption.copyWith(
                  fontSize: 11.5,
                  color: AppColors.surface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Positioned(
            right: 10,
            bottom: 10,
            child: StaylyFloatingPricePill(
              priceText: displayPrice,
              unitLabel: '/ đêm',
              compact: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecommendedCardInfo extends StatelessWidget {
  const _RecommendedCardInfo({
    required this.room,
    required this.bookingBadgeLabel,
  });

  final RoomModel room;
  final String bookingBadgeLabel;

  @override
  Widget build(BuildContext context) {
    final hasBookings = room.soLuotDat > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
          decoration: BoxDecoration(
            color: hasBookings
                ? AppColors.primaryTint
                : AppColors.surfaceSubtle,
            borderRadius: AppRadius.pillAll,
            border: Border.all(
              color: hasBookings ? AppColors.primarySoft : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                hasBookings
                    ? Icons.local_fire_department_rounded
                    : Icons.auto_awesome_rounded,
                size: 13,
                color: hasBookings
                    ? AppColors.primary
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  bookingBadgeLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: hasBookings
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          room.tenPhong,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.bodyLarge.copyWith(
            fontSize: 15.5,
            height: 1.25,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 3),
        Row(
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 14,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 3),
            Expanded(
              child: Text(
                room.diaDiemHienThi,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RecommendedCardFooter extends StatelessWidget {
  const _RecommendedCardFooter({required this.room, required this.capacity});

  final RoomModel room;
  final String capacity;

  @override
  Widget build(BuildContext context) {
    final hasRating = room.soLuongDanhGia > 0 && room.diemDanhGia != null;
    return Row(
      children: [
        Icon(
          Icons.star_rounded,
          size: 15,
          color: hasRating ? AppColors.warning : AppColors.border,
        ),
        const SizedBox(width: 3),
        Expanded(
          child: Text(
            hasRating
                ? '${room.diemDanhGia!.toStringAsFixed(1)} (${room.soLuongDanhGia})'
                : 'Chưa có đánh giá',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(
              fontSize: 12,
              fontWeight: hasRating ? FontWeight.w600 : FontWeight.w500,
              color: hasRating
                  ? AppColors.textPrimary
                  : AppColors.textSecondary,
            ),
          ),
        ),
        if (capacity.isNotEmpty) ...[
          const SizedBox(width: 8),
          Text(
            capacity,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}
