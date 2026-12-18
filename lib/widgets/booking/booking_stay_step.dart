import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/widgets/booking/booking_info_step.dart';
import 'package:flutter/material.dart';

class BookingStayStep extends StatelessWidget {
  const BookingStayStep({
    super.key,
    required this.draft,
    required this.specialRequestController,
    required this.enabled,
    required this.onEdit,
  });

  final BookingDraft draft;
  final TextEditingController specialRequestController;
  final bool enabled;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BookingSectionCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Chuyến đi của bạn',
                      style: AppTypography.heading3,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: enabled ? onEdit : null,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.edit_calendar_outlined, size: 16),
                    label: const Text('Chỉnh sửa'),
                  ),
                ],
              ),
              const Divider(height: 18),
              // IntrinsicHeight: 2 ô cao bằng nhau khi một ô xuống dòng (chữ lớn / màn hẹp).
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: BookingDateTile(
                        icon: Icons.login_rounded,
                        label: 'Nhận phòng',
                        date: draft.checkIn,
                        timePrefix: 'Từ',
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: BookingDateTile(
                        icon: Icons.logout_rounded,
                        label: 'Trả phòng',
                        date: draft.checkOut,
                        timePrefix: 'Trước',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              BookingInfoRow(
                icon: Icons.nights_stay_outlined,
                label: 'Số đêm lưu trú',
                value: '${draft.totalNights} đêm',
              ),
              const SizedBox(height: AppSpacing.sm),
              BookingInfoRow(
                icon: Icons.people_outline_rounded,
                label: 'Thành phần khách',
                value: draft.guestSummaryText,
              ),
              if (!hasAtLeastOneCalendarNight(
                draft.checkIn,
                draft.checkOut,
              )) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.errorTint,
                    borderRadius: AppRadius.smAll,
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    'Ngày trả phòng phải sau ngày nhận phòng ít nhất 1 đêm.',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        BookingSectionCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Yêu cầu đặc biệt',
                      style: AppTypography.heading3,
                    ),
                  ),
                  Text(
                    'Không bắt buộc',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                key: const ValueKey('booking_special_request_field'),
                controller: specialRequestController,
                enabled: enabled,
                minLines: 2,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  hintText: 'Ví dụ: nhận phòng sớm, cần thêm gối...',
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class BookingDateTile extends StatelessWidget {
  const BookingDateTile({
    super.key,
    required this.icon,
    required this.label,
    required this.date,
    required this.timePrefix,
  });

  final IconData icon;
  final String label;
  final DateTime date;
  final String timePrefix;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppColors.primary),
              const SizedBox(width: AppSpacing.xxs),
              Flexible(
                child: Text(
                  label,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            formatViDate(date),
            style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(
            '$timePrefix ${formatViTime(date)}',
            style: AppTypography.caption,
          ),
        ],
      ),
    );
  }
}
