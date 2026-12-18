import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/widgets/booking/cancellation_policy_card.dart';
import 'package:flutter/material.dart';

/// Backend không có giờ nhận/trả chuẩn hay nội quy nên không hiển thị các mục đó.
class RoomPolicySection extends StatelessWidget {
  const RoomPolicySection({super.key, required this.room});

  final RoomModel room;

  @override
  Widget build(BuildContext context) {
    final maxGuests = (room.khach != null && room.khach! > 0) ? room.khach! : 1;
    final petsAllowed = room.choPhepThuCung && room.soThuCungToiDa > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Chính sách lưu trú & Sức chứa', style: AppTypography.heading3),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.group_outlined,
                    size: 20,
                    color: AppColors.textPrimary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Tối đa $maxGuests khách (tính tổng người lớn từ 18 tuổi trở lên và trẻ em 0–17 tuổi)',
                      style: AppTypography.body.copyWith(fontSize: 13.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.pets_outlined,
                    size: 20,
                    color: petsAllowed
                        ? AppColors.success
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      petsAllowed
                          ? 'Cho phép mang theo tối đa ${room.soThuCungToiDa} thú cưng (không tính vào giới hạn khách người)'
                          : 'Không cho phép mang theo thú cưng',
                      style: AppTypography.body.copyWith(fontSize: 13.5),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: AppColors.border),
          ),
          child: const CancellationPolicyCard(),
        ),
      ],
    );
  }
}
