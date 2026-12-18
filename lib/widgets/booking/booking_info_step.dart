import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:app_stayly/widgets/room/room_type_card.dart';
import 'package:flutter/material.dart';

class BookingInfoStep extends StatelessWidget {
  const BookingInfoStep({super.key, required this.draft, this.roomType});

  final BookingDraft draft;

  final RoomTypeModel? roomType;

  @override
  Widget build(BuildContext context) {
    final address =
        (draft.roomAddress != null && draft.roomAddress!.trim().isNotEmpty)
        ? draft.roomAddress!.trim()
        : 'Việt Nam';
    final hostName = draft.hostName?.trim();

    return BookingSectionCard(
      padding: const EdgeInsets.all(AppSpacing.md - 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StaylyNetworkImage(
                imageUrl: draft.roomImageUrl,
                width: 96,
                height: 96,
                borderRadius: AppRadius.mdAll,
                backgroundColor: AppColors.primaryTint,
                fallbackIcon: Icons.bed_rounded,
                semanticLabel: draft.roomName,
              ),
              const SizedBox(width: AppSpacing.md - 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      draft.roomName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyLarge.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 15,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: AppSpacing.xxs),
                        Expanded(
                          child: Text(
                            address,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (hostName != null && hostName.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.person_outline_rounded,
                            size: 15,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.xxs),
                          Expanded(
                            child: Text(
                              'Chủ nhà: $hostName',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption.copyWith(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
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
          if (roomType != null) ...[
            const Divider(height: 24),
            _RoomTypeSummary(roomType: roomType!, quantity: draft.roomQuantity),
          ] else if (draft.roomTypeSummaryText != null) ...[
            const Divider(height: 24),
            BookingInfoRow(
              icon: Icons.meeting_room_outlined,
              label: 'Hạng phòng',
              value: draft.roomTypeSummaryText!,
            ),
          ],
        ],
      ),
    );
  }
}

class _RoomTypeSummary extends StatelessWidget {
  const _RoomTypeSummary({required this.roomType, required this.quantity});

  final RoomTypeModel roomType;
  final int quantity;

  @override
  Widget build(BuildContext context) {
    final tags = roomTypeTags(roomType);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RoomTypeThumbnail(roomType: roomType),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                roomType.tenLoaiPhong,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 3),
              Text(
                roomTypeSpecs(roomType).join(' · '),
                style: AppTypography.caption.copyWith(fontSize: 12),
              ),
              if (tags.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xxs),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final tag in tags)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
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
                      ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.xxs),
              Text(
                '${formatVnd(roomType.giaTien)}/đêm × $quantity phòng',
                style: AppTypography.body.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class BookingSectionCard extends StatelessWidget {
  const BookingSectionCard({
    super.key,
    required this.child,
    required this.padding,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class BookingInfoRow extends StatelessWidget {
  const BookingInfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: AppSpacing.xs + 2),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth * 0.44,
              ),
              child: Text(
                label,
                style: AppTypography.body.copyWith(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );
  }
}
