import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class RoomGuestSelector extends StatelessWidget {
  const RoomGuestSelector({super.key, required this.room});

  final RoomModel room;

  @override
  Widget build(BuildContext context) {
    final bookingProvider = context.watch<BookingProvider>();
    final maxGuests = bookingProvider.effectiveMaxGuests(room);
    final guestCount = bookingProvider.guestCount;
    final adultsCount = bookingProvider.adultsCount;
    final childrenAges = bookingProvider.childrenAges;
    final childrenCount = childrenAges.length;
    final petsCount = bookingProvider.petsCount;
    final petsAllowed = bookingProvider.effectivePetsAllowed(room);
    final maxPets = bookingProvider.effectiveMaxPets(room);
    final remainingHumanCapacity = (maxGuests - guestCount).clamp(0, maxGuests);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Khách lưu trú · Tối đa $maxGuests khách (người lớn & trẻ em)',
            style: AppTypography.caption.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.xs),
          GuestCounterRow(
            title: 'Người lớn',
            subtitle: 'Từ 18 tuổi trở lên',
            value: adultsCount,
            decrementTooltip: 'Giảm số người lớn',
            incrementTooltip: 'Tăng số người lớn',
            onDecrement: adultsCount > 1
                ? () => bookingProvider.setAdultsCount(
                    adultsCount - 1,
                    maxGuests: maxGuests,
                  )
                : null,
            onIncrement: remainingHumanCapacity > 0
                ? () => bookingProvider.setAdultsCount(
                    adultsCount + 1,
                    maxGuests: maxGuests,
                  )
                : null,
          ),
          const Divider(height: AppSpacing.md),
          GuestCounterRow(
            title: 'Trẻ em',
            subtitle: 'Độ tuổi 0 – 17',
            value: childrenCount,
            decrementTooltip: 'Giảm số trẻ em',
            incrementTooltip: 'Tăng số trẻ em',
            onDecrement: childrenCount > 0
                ? () => bookingProvider.setChildrenCount(
                    childrenCount - 1,
                    maxGuests: maxGuests,
                  )
                : null,
            onIncrement: remainingHumanCapacity > 0
                ? () => bookingProvider.setChildrenCount(
                    childrenCount + 1,
                    maxGuests: maxGuests,
                  )
                : null,
          ),
          if (childrenCount > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Độ tuổi từng trẻ em (bắt buộc)',
              style: AppTypography.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: bookingProvider.hasUnselectedChildAges
                    ? AppColors.error
                    : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (var i = 0; i < childrenAges.length; i++) ...[
              Padding(
                padding: EdgeInsets.only(
                  bottom: i == childrenAges.length - 1 ? 0 : AppSpacing.xs,
                ),
                child: KeyedSubtree(
                  key: ValueKey('child_age_dropdown_$i'),
                  child: DropdownButtonFormField<int>(
                    key: ValueKey(
                      'child_age_value_${room.id}_${i}_${childrenAges[i]}',
                    ),
                    initialValue: childrenAges[i],
                    isExpanded: true,
                    decoration: InputDecoration(
                      isDense: true,
                      filled: true,
                      fillColor: AppColors.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 10,
                      ),
                      hintText: 'Chọn tuổi trẻ em ${i + 1} (0 – 17 tuổi)',
                      labelText: 'Tuổi trẻ em ${i + 1}',
                      border: OutlineInputBorder(
                        borderRadius: AppRadius.smAll,
                        borderSide: BorderSide(
                          color: childrenAges[i] == null
                              ? AppColors.error
                              : AppColors.border,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: AppRadius.smAll,
                        borderSide: BorderSide(
                          color: childrenAges[i] == null
                              ? AppColors.error
                              : AppColors.border,
                        ),
                      ),
                    ),
                    items: [
                      for (var age = 0; age <= 17; age++)
                        DropdownMenuItem<int>(
                          value: age,
                          child: Text(formatChildAgeLabel(age)),
                        ),
                    ],
                    onChanged: (selectedAge) {
                      bookingProvider.setChildAge(i, selectedAge);
                    },
                  ),
                ),
              ),
            ],
          ],
          const Divider(height: AppSpacing.md),
          GuestCounterRow(
            title: 'Thú cưng',
            subtitle: petsAllowed
                ? 'Tối đa $maxPets thú cưng (không tính vào giới hạn khách)'
                : 'Chỗ nghỉ không cho phép mang theo thú cưng',
            value: petsCount,
            decrementTooltip: 'Giảm số thú cưng',
            incrementTooltip: 'Tăng số thú cưng',
            onDecrement: petsAllowed && petsCount > 0
                ? () => bookingProvider.setPetsCount(
                    petsCount - 1,
                    petsAllowed: petsAllowed,
                    maxPets: maxPets,
                  )
                : null,
            onIncrement: petsAllowed && petsCount < maxPets
                ? () => bookingProvider.setPetsCount(
                    petsCount + 1,
                    petsAllowed: petsAllowed,
                    maxPets: maxPets,
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

class GuestCounterRow extends StatelessWidget {
  const GuestCounterRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.decrementTooltip,
    required this.incrementTooltip,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String title;
  final String subtitle;
  final int value;
  final String decrementTooltip;
  final String incrementTooltip;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.body.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(subtitle, style: AppTypography.caption),
            ],
          ),
        ),
        IconButton(
          tooltip: decrementTooltip,
          onPressed: onDecrement,
          icon: const Icon(Icons.remove_circle_outline_rounded),
          color: AppColors.primary,
          visualDensity: VisualDensity.compact,
        ),
        SizedBox(
          width: 24,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: AppTypography.bodyLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        IconButton(
          tooltip: incrementTooltip,
          onPressed: onIncrement,
          icon: const Icon(Icons.add_circle_outline_rounded),
          color: AppColors.primary,
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}
