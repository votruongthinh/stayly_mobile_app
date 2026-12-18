import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/widgets/common/stayly_horizontal_photo_strip.dart';
import 'package:app_stayly/widgets/favorite/favorite_button.dart';
import 'package:app_stayly/widgets/room/room_image_gallery.dart';
import 'package:flutter/material.dart';

class HomeRoomCard extends StatefulWidget {
  const HomeRoomCard({
    super.key,
    required this.room,
    required this.categoryLabel,
    required this.onTap,
    this.isCompactHorizontal = false,
    this.showFavoriteButton = true,
    this.nightsCount = 0,
    this.showAmenities = false,
    this.showDetailButton = false,
  });

  final RoomModel room;
  final String categoryLabel;
  final VoidCallback onTap;
  final bool isCompactHorizontal;
  final bool showFavoriteButton;
  final int nightsCount;
  final bool showAmenities;
  final bool showDetailButton;

  @override
  State<HomeRoomCard> createState() => _HomeRoomCardState();
}

class _HomeRoomCardState extends State<HomeRoomCard> {
  bool _isPressed = false;

  bool get _hasBreakfastPerk =>
      widget.room.isHotel &&
      widget.room.activeLoaiPhongs.any((rt) => rt.coBuaSang);

  String get _capacitySummary {
    final room = widget.room;
    if (room.isHotel && room.hasActiveRoomTypes) {
      final typeCount = room.activeLoaiPhongs.length;
      final specs = <String>[
        '$typeCount hạng phòng',
        if (room.khach != null && room.khach! > 0)
          'Tối đa ${room.khach} khách/phòng',
      ];
      return specs.join(' · ');
    }
    final specs = <String>[
      if (room.khach != null && room.khach! > 0) '${room.khach} khách',
      if (room.phongNgu != null && room.phongNgu! > 0)
        '${room.phongNgu} phòng ngủ',
      if (room.giuong != null && room.giuong! > 0) '${room.giuong} giường',
    ];
    return specs.join(' · ');
  }

  List<String> get _highlightAmenities {
    final room = widget.room;
    final tags = <String>[];
    if (room.wifi == true) tags.add('Wi-Fi');
    if (room.hoBoi == true) tags.add('Hồ bơi');
    if (room.doXe == true) tags.add('Bãi đỗ xe');
    if (room.dieuHoa == true) tags.add('Điều hòa');
    if (room.bep == true) tags.add('Bếp');
    if (room.choPhepThuCung) tags.add('Thú cưng');
    if (room.tiVi == true) tags.add('TV');
    return tags.take(3).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final formattedPrice = formatVnd(room.giaTien);
    final displayPrice = (room.isHotel && room.hasActiveRoomTypes)
        ? 'Từ $formattedPrice'
        : formattedPrice;
    final showHeart = widget.showFavoriteButton && room.id > 0;
    final hasRating = room.soLuongDanhGia > 0 && room.diemDanhGia != null;
    final hasBreakfast = !widget.isCompactHorizontal && _hasBreakfastPerk;
    final amenities = widget.showAmenities && !widget.isCompactHorizontal
        ? _highlightAmenities
        : const <String>[];
    final showTotalNights = widget.nightsCount > 0 && room.giaTien > 0;
    final estimatedTotal = room.giaTien * widget.nightsCount;
    final priceSubtitle = showTotalNights
        ? 'Tổng ${formatVnd(estimatedTotal)} / ${widget.nightsCount} đêm'
        : null;

    return Semantics(
      button: true,
      label: '${room.tenPhong}, $displayPrice mỗi đêm',
      child: AnimatedScale(
        scale: _isPressed ? 0.988 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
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
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _RoomCardPhotos(
                    room: room,
                    categoryLabel: widget.categoryLabel,
                    compact: widget.isCompactHorizontal,
                    displayPrice: displayPrice,
                    priceSubtitle: priceSubtitle,
                    onTap: widget.onTap,
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      widget.isCompactHorizontal ? 12 : 14,
                      widget.isCompactHorizontal ? 10 : 12,
                      widget.isCompactHorizontal ? 12 : 14,
                      widget.isCompactHorizontal ? 12 : 14,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (hasBreakfast || amenities.isNotEmpty) ...[
                          _AmenityChips(
                            hasBreakfast: hasBreakfast,
                            amenities: amenities,
                          ),
                          const SizedBox(height: AppSpacing.xs - 1),
                        ],
                        _RoomCardTitleRow(
                          room: room,
                          compact: widget.isCompactHorizontal,
                          showHeart: showHeart,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 14.5,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                room.diaDiemHienThi,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (!widget.isCompactHorizontal &&
                            _capacitySummary.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            _capacitySummary,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.xs + 1),
                        _RoomCardFooterRow(
                          room: room,
                          hasRating: hasRating,
                          compact: widget.isCompactHorizontal,
                          showDetailButton: widget.showDetailButton,
                          onTap: widget.onTap,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryBadgePill extends StatelessWidget {
  const _CategoryBadgePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.94),
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _EditorialRatingRow extends StatelessWidget {
  const _EditorialRatingRow({
    required this.hasRating,
    required this.rating,
    required this.reviewCount,
    required this.compact,
  });

  final bool hasRating;
  final double? rating;
  final int reviewCount;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (!hasRating || rating == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
          decoration: const BoxDecoration(
            color: AppColors.primaryTint,
            borderRadius: AppRadius.smAll,
          ),
          child: Text(
            'Mới',
            style: AppTypography.caption.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ),
      );
    }

    final scoreText = rating!.toStringAsFixed(1);
    final descriptor = formatStaylyRatingLabel(rating!);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 16, color: AppColors.warning),
        const SizedBox(width: 3),
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: scoreText,
                  style: AppTypography.body.copyWith(
                    fontSize: compact ? 12.5 : 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (!compact)
                  TextSpan(
                    text: ' $descriptor',
                    style: AppTypography.caption.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                if (reviewCount > 0)
                  TextSpan(
                    text: compact
                        ? ' ($reviewCount)'
                        : ' ($reviewCount đánh giá)',
                    style: AppTypography.caption.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _RoomCardPhotos extends StatelessWidget {
  const _RoomCardPhotos({
    required this.room,
    required this.categoryLabel,
    required this.compact,
    required this.displayPrice,
    required this.priceSubtitle,
    required this.onTap,
  });

  final RoomModel room;
  final String categoryLabel;
  final bool compact;
  final String displayPrice;
  final String? priceSubtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final galleryImages = room.danhSachHinhAnhTrinhBay;
    return Padding(
      padding: EdgeInsets.only(top: compact ? 0 : 10),
      child: StaylyHorizontalPhotoStrip(
        images: galleryImages,
        roomTitle: room.tenPhong,
        height: compact ? 148 : 224,
        horizontalPadding: compact ? 0 : 10,
        outerRadius: compact ? AppRadius.lg - 1 : 14,
        tileRadius: 11,
        enableBentoMosaic: !compact,
        enableHorizontalScroll: !compact,
        showPhotoCountBadge: true,
        topLeftOverlay: _CategoryBadgePill(label: categoryLabel),
        bottomRightOverlay: StaylyFloatingPricePill(
          priceText: displayPrice,
          unitLabel: '/ đêm',
          subtitle: priceSubtitle,
          compact: compact,
        ),
        onPhotoTap: (_) => onTap(),
        onOpenGallery: (initialIndex) => showRoomImageViewer(
          context,
          images: galleryImages,
          title: room.tenPhong,
          initialIndex: initialIndex,
          onViewDetail: onTap,
        ),
      ),
    );
  }
}

class _AmenityChips extends StatelessWidget {
  const _AmenityChips({required this.hasBreakfast, required this.amenities});

  final bool hasBreakfast;
  final List<String> amenities;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        if (hasBreakfast)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.successTint,
              borderRadius: AppRadius.smAll,
              border: Border.all(
                color: AppColors.success.withValues(alpha: 0.28),
              ),
            ),
            child: Text(
              'Có bữa sáng',
              style: AppTypography.caption.copyWith(
                fontSize: 11,
                color: AppColors.success,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ...amenities.map(
          (tag) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: AppRadius.smAll,
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              tag,
              style: AppTypography.caption.copyWith(
                fontSize: 11,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RoomCardTitleRow extends StatelessWidget {
  const _RoomCardTitleRow({
    required this.room,
    required this.compact,
    required this.showHeart,
  });

  final RoomModel room;
  final bool compact;
  final bool showHeart;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            room.tenPhong,
            maxLines: compact ? 1 : 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodyLarge.copyWith(
              fontSize: compact ? 15 : 16.5,
              height: 1.28,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        if (showHeart) ...[
          const SizedBox(width: AppSpacing.xs),
          FavoriteButton(
            roomId: room.id,
            room: room,
            size: 22,
            showBackground: false,
            inactiveIconColor: AppColors.textPrimary,
          ),
        ],
      ],
    );
  }
}

class _RoomCardFooterRow extends StatelessWidget {
  const _RoomCardFooterRow({
    required this.room,
    required this.hasRating,
    required this.compact,
    required this.showDetailButton,
    required this.onTap,
  });

  final RoomModel room;
  final bool hasRating;
  final bool compact;
  final bool showDetailButton;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _EditorialRatingRow(
            hasRating: hasRating,
            rating: room.diemDanhGia,
            reviewCount: room.soLuongDanhGia,
            compact: compact,
          ),
        ),
        if (showDetailButton && !compact) ...[
          const SizedBox(width: AppSpacing.xs),
          FilledButton.tonal(
            onPressed: onTap,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryTint,
              foregroundColor: AppColors.primary,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 8,
              ),
            ),
            child: const Text('Xem chi tiết'),
          ),
        ],
      ],
    );
  }
}
