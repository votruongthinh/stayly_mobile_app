import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:flutter/material.dart';

/// Khớp luật backend `booking-query.utils.ts` (tính theo ngày lịch UTC+7):
/// ≥ 7 ngày → 100%, 3 đến < 7 ngày → 50%, < 3 ngày → 0%. Backend không có chính sách riêng theo phòng;
/// mức hoàn cụ thể của từng đơn lấy từ `GET /bookings/:id/refund-preview`.
class CancellationPolicyCard extends StatelessWidget {
  const CancellationPolicyCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.policy_outlined,
              size: 20,
              color: AppColors.primary,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                'Chính sách hủy & hoàn tiền',
                style: AppTypography.heading3,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Chính sách chung của Stayly, áp dụng cho mọi chỗ nghỉ.',
          style: AppTypography.caption.copyWith(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        const Divider(height: 18),
        const _PolicyBullet(
          text:
              'Hủy trước từ 7 ngày trở lên so với ngày nhận phòng: hoàn 100%.',
          accentColor: AppColors.success,
        ),
        const SizedBox(height: 6),
        const _PolicyBullet(
          text: 'Hủy trước từ 3 đến dưới 7 ngày: hoàn 50%.',
          accentColor: AppColors.warning,
        ),
        const SizedBox(height: 6),
        const _PolicyBullet(
          text:
              'Hủy dưới 3 ngày trước ngày nhận phòng: hoàn 0% (không hoàn tiền).',
          accentColor: AppColors.error,
        ),
        const SizedBox(height: 6),
        Text(
          'Lưu ý: Mức hoàn tiền áp dụng theo ngày lịch Việt Nam (UTC+7). Đơn đã nhận phòng hoặc hoàn thành không thể hủy trực tiếp.',
          style: AppTypography.caption.copyWith(
            fontSize: 12,
            color: AppColors.textSecondary,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _PolicyBullet extends StatelessWidget {
  const _PolicyBullet({required this.text, required this.accentColor});

  final String text;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: accentColor,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs + 2),
        Expanded(
          child: Text(
            text,
            style: AppTypography.body.copyWith(fontSize: 13.5, height: 1.35),
          ),
        ),
      ],
    );
  }
}
