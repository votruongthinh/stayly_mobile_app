import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/comment/comment_provider.dart';
import 'package:app_stayly/widgets/common/stayly_avatar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

export 'package:app_stayly/widgets/room/room_hosted_by_section.dart';
export 'package:app_stayly/widgets/room/room_location_section.dart';

class RoomInfoSection extends StatefulWidget {
  const RoomInfoSection({
    super.key,
    required this.room,
    required this.isLoadingHost,
  });

  final RoomModel room;
  final bool isLoadingHost;

  @override
  State<RoomInfoSection> createState() => _RoomInfoSectionState();
}

class _RoomInfoSectionState extends State<RoomInfoSection> {
  bool _isDescriptionExpanded = false;

  String _categoryDisplayName(RoomModel room) {
    return formatAccommodationTypeLabel(
      rawName: room.tenLoaiHinh,
      categoryId: room.loaiHinhId,
      fallback: 'Chỗ ở',
    );
  }

  String? _rentalScopeLine(RoomModel room) {
    if (room.isHotel) {
      // Đặt theo hạng phòng: chỉ Homestay cần nói rõ là phòng riêng trong nhà của chủ.
      return room.loaiHinhId == 5 ? 'Phòng riêng trong homestay' : null;
    }
    final scope = switch (room.loaiHinhId) {
      1 => 'Toàn bộ căn hộ',
      2 => 'Toàn bộ nhà',
      3 => 'Toàn bộ biệt thự',
      5 => 'Toàn bộ homestay',
      _ => 'Toàn bộ chỗ ở',
    };
    final floor = room.loaiHinhId == 1
        ? _apartmentFloorLabel(room.viTriTang)
        : (room.soTang != null && room.soTang! > 0
              ? '${room.soTang} tầng'
              : null);
    final area = room.dienTich != null && room.dienTich! > 0
        ? '${_formatArea(room.dienTich!)} m²'
        : null;
    return [scope, ?floor, ?area].join(' · ');
  }

  static String? _apartmentFloorLabel(int? floor) {
    if (floor == null) return null;
    if (floor == 0) return 'Tầng trệt';
    if (floor < 0) return 'Tầng hầm ${-floor}';
    return 'Tầng $floor';
  }

  static String _formatArea(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1).replaceAll('.', ',');

  String _capacitySummaryText(RoomModel room) {
    if (room.isHotel) {
      // Đặt theo hạng phòng: kết cấu nằm ở từng hạng phòng, không có "số phòng ngủ" của cả cơ sở.
      final types = room.activeLoaiPhongs;
      return [
        if (types.isNotEmpty) '${types.length} hạng phòng',
        if (room.khach != null && room.khach! > 0)
          'tối đa ${room.khach} khách/phòng',
        if (room.choPhepThuCung && room.soThuCungToiDa > 0)
          'Cho phép tối đa ${room.soThuCungToiDa} thú cưng',
      ].join(' · ');
    }
    final parts = <String>[
      if (room.khach != null && room.khach! > 0) '${room.khach} khách',
      if (room.phongNgu != null && room.phongNgu! > 0)
        '${room.phongNgu} phòng ngủ',
      if (room.giuong != null && room.giuong! > 0) '${room.giuong} giường',
      if (room.phongTam != null && room.phongTam! > 0)
        '${room.phongTam} phòng tắm',
      if (room.choPhepThuCung && room.soThuCungToiDa > 0)
        'Cho phép tối đa ${room.soThuCungToiDa} thú cưng',
    ];
    return parts.join(' · ');
  }

  List<_HighlightItem> _buildHighlights(RoomModel room) {
    final items = <_HighlightItem>[];

    if (room.tenViTri != null && room.tenViTri!.trim().isNotEmpty) {
      items.add(
        _HighlightItem(
          icon: Icons.location_on_outlined,
          title: 'Vị trí tại ${room.tenViTri!.trim()}',
          subtitle: 'Thuộc khu vực ${room.diaChiDayDu}.',
        ),
      );
    }

    if (room.chuNhaOCung) {
      items.add(
        const _HighlightItem(
          icon: Icons.family_restroom_rounded,
          title: 'Chủ nhà sống cùng',
          subtitle:
              'Chủ nhà sinh sống tại chỗ ở này trong thời gian bạn lưu trú.',
        ),
      );
    }

    if (room.hoBoi == true) {
      items.add(
        room.hoBoiRieng
            ? const _HighlightItem(
                icon: Icons.pool_rounded,
                title: 'Hồ bơi riêng',
                subtitle: 'Hồ bơi chỉ dành cho khách của chỗ ở này.',
              )
            : const _HighlightItem(
                icon: Icons.pool_rounded,
                title: 'Hồ bơi dùng chung',
                subtitle:
                    'Hồ bơi dùng chung với khách hoặc cư dân khác trong khu.',
              ),
      );
    } else if (room.doXe == true) {
      items.add(
        const _HighlightItem(
          icon: Icons.local_parking_rounded,
          title: 'Đỗ xe thuận tiện',
          subtitle: 'Có chỗ đỗ xe ngay trong khuôn viên lưu trú.',
        ),
      );
    }

    if (room.wifi == true || room.dieuHoa == true || room.bep == true) {
      final features = <String>[
        if (room.wifi == true) 'Wi-Fi',
        if (room.dieuHoa == true) 'điều hòa',
        if (room.bep == true) 'bếp nấu ăn',
      ];
      items.add(
        _HighlightItem(
          icon: Icons.verified_outlined,
          title: 'Tiện nghi thiết yếu sẵn sàng',
          subtitle: 'Trang bị đầy đủ ${features.join(', ')} cho kỳ nghỉ.',
        ),
      );
    }

    return items;
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;

    final categoryLabel = _categoryDisplayName(room);
    final capacitySummary = _capacitySummaryText(room);
    final highlights = _buildHighlights(room);
    final description = room.moTa?.trim() ?? '';
    final rentalScopeLine = _rentalScopeLine(room);
    final hasSleepingInfo =
        !room.isHotel &&
        (room.khuVucNgu.isNotEmpty ||
            (room.phongNgu != null && room.phongNgu! > 0) ||
            (room.giuong != null && room.giuong! > 0));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm - 2,
            vertical: AppSpacing.xxs + 1,
          ),
          decoration: const BoxDecoration(
            color: AppColors.primaryTint,
            borderRadius: AppRadius.smAll,
          ),
          child: Text(
            categoryLabel,
            style: AppTypography.caption.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm - 2),
        Text(
          room.tenPhong,
          style: AppTypography.heading2.copyWith(height: 1.25),
        ),
        if (rentalScopeLine != null) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            rentalScopeLine,
            key: const ValueKey('room_rental_scope_line'),
            style: AppTypography.body.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        _RatingLocationWrap(room: room),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.md + 2),
          child: Divider(height: 1),
        ),
        _HostSummaryRow(
          categoryLabel: categoryLabel,
          hostName: room.tenChuNha,
          hostAvatarUrl: room.avatarChuNha,
          capacitySummary: capacitySummary,
          isLoadingHost: widget.isLoadingHost,
        ),
        if (highlights.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md + 2),
            child: Divider(height: 1),
          ),
          _HighlightsList(highlights: highlights),
        ],
        if (description.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md + 2),
            child: Divider(height: 1),
          ),
          _DescriptionBlock(
            description: description,
            isExpanded: _isDescriptionExpanded,
            onToggle: () {
              setState(() {
                _isDescriptionExpanded = !_isDescriptionExpanded;
              });
            },
          ),
        ],
        if (hasSleepingInfo) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md + 2),
            child: Divider(height: 1),
          ),
          _WhereYouSleepSection(room: room),
        ],
      ],
    );
  }
}

class _HostSummaryRow extends StatelessWidget {
  const _HostSummaryRow({
    required this.categoryLabel,
    required this.hostName,
    required this.hostAvatarUrl,
    required this.capacitySummary,
    required this.isLoadingHost,
  });

  final String categoryLabel;
  final String? hostName;
  final String? hostAvatarUrl;
  final String capacitySummary;
  final bool isLoadingHost;

  @override
  Widget build(BuildContext context) {
    final trimmedHost = hostName?.trim();
    final hasHost = trimmedHost != null && trimmedHost.isNotEmpty;
    final titleText = hasHost
        ? '$categoryLabel được đón tiếp bởi $trimmedHost'
        : categoryLabel;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titleText, style: AppTypography.heading3),
              if (capacitySummary.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  capacitySummary,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ] else if (isLoadingHost) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Đang tải thông tin chủ nhà...',
                  style: AppTypography.caption.copyWith(fontSize: 12.5),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        StaylyAvatar(
          name: hasHost ? trimmedHost : 'H',
          avatarUrl: hostAvatarUrl,
          size: AppSizes.avatarMd,
          semanticLabel: hasHost
              ? 'Ảnh đại diện chủ nhà $trimmedHost'
              : 'Ảnh đại diện chủ nhà',
        ),
      ],
    );
  }
}

class _WhereYouSleepSection extends StatelessWidget {
  const _WhereYouSleepSection({required this.room});

  final RoomModel room;

  @override
  Widget build(BuildContext context) {
    final bedrooms = room.phongNgu ?? 0;
    final beds = room.giuong ?? 0;
    final bathrooms = room.phongTam ?? 0;
    final bathroomCard = bathrooms > 0
        ? _SleepingSpecCard(
            icon: Icons.bathtub_outlined,
            title: '$bathrooms phòng tắm',
            lines: [
              if (room.khach != null && room.khach! > 0)
                'Phù hợp tối đa ${room.khach} khách',
            ],
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Nơi bạn sẽ ngủ nghỉ', style: AppTypography.heading3),
        const SizedBox(height: AppSpacing.sm),
        if (room.khuVucNgu.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final area in room.khuVucNgu) ...[
                  _SleepingSpecCard(
                    icon: area.isBedroom
                        ? Icons.bed_outlined
                        : Icons.weekend_outlined,
                    title: area.tenKhuVuc,
                    lines: [
                      for (final bed in area.giuong)
                        bed.sizeLabel == null
                            ? bed.label
                            : '${bed.label} · ${bed.sizeLabel}',
                      if (area.coPhongTamRieng) 'Phòng tắm riêng',
                    ],
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                ?bathroomCard,
              ],
            ),
          )
        else
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (bedrooms > 0 || beds > 0)
                _SleepingSpecCard(
                  icon: Icons.bed_outlined,
                  title: bedrooms > 0 ? '$bedrooms phòng ngủ' : '$beds giường',
                  lines: [if (bedrooms > 0 && beds > 0) '$beds giường'],
                ),
              ?bathroomCard,
            ],
          ),
      ],
    );
  }
}

class _SleepingSpecCard extends StatelessWidget {
  const _SleepingSpecCard({
    required this.icon,
    required this.title,
    this.lines = const [],
  });

  final IconData icon;
  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 165,
      padding: const EdgeInsets.all(AppSpacing.md - 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll + BorderRadius.circular(2),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 24, color: AppColors.textPrimary),
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            title,
            style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
          ),
          for (final line in lines) ...[
            const SizedBox(height: 3),
            Text(line, style: AppTypography.caption.copyWith(fontSize: 12.5)),
          ],
        ],
      ),
    );
  }
}

class _HighlightItem {
  const _HighlightItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;
}

class _RatingLocationWrap extends StatelessWidget {
  const _RatingLocationWrap({required this.room});

  final RoomModel room;

  @override
  Widget build(BuildContext context) {
    final commentProvider = Provider.of<CommentProvider?>(context);
    final isCurrentRoomComments = commentProvider?.currentRoomId == room.id;
    final totalComments = isCurrentRoomComments
        ? (commentProvider?.totalComments ?? 0)
        : 0;
    final averageRating = isCurrentRoomComments
        ? (commentProvider?.averageRating ?? 0.0)
        : 0.0;
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xxs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (totalComments > 0) ...[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.star_rounded,
                size: 17,
                color: AppColors.warning,
              ),
              const SizedBox(width: AppSpacing.xxs),
              Text(
                averageRating.toStringAsFixed(1),
                style: AppTypography.body.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(width: AppSpacing.xxs),
              Text(
                '· $totalComments đánh giá',
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          Text('·', style: AppTypography.caption),
        ],
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 16,
              color: AppColors.primary,
            ),
            const SizedBox(width: 3),
            Flexible(
              child: Text(
                room.diaChiDayDu,
                style: AppTypography.body.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HighlightsList extends StatelessWidget {
  const _HighlightsList({required this.highlights});

  final List<_HighlightItem> highlights;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: highlights
          .map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md - 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(item.icon, size: 24, color: AppColors.textPrimary),
                  const SizedBox(width: AppSpacing.md - 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.subtitle,
                          style: AppTypography.caption.copyWith(fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

class _DescriptionBlock extends StatelessWidget {
  const _DescriptionBlock({
    required this.description,
    required this.isExpanded,
    required this.onToggle,
  });

  final String description;
  final bool isExpanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final isLongDescription = description.length > 180;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Giới thiệu về chỗ ở này', style: AppTypography.heading3),
        const SizedBox(height: AppSpacing.xs),
        Text(
          description,
          maxLines: (isExpanded || !isLongDescription) ? null : 4,
          overflow: (isExpanded || !isLongDescription)
              ? TextOverflow.visible
              : TextOverflow.ellipsis,
          style: AppTypography.body.copyWith(
            color: AppColors.textPrimary,
            height: 1.55,
          ),
        ),
        if (isLongDescription) ...[
          const SizedBox(height: AppSpacing.xs),
          InkWell(
            borderRadius: AppRadius.smAll,
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isExpanded ? 'Thu gọn' : 'Xem thêm',
                    style: AppTypography.body.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.textPrimary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
