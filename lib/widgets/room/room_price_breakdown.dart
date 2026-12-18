import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class RoomPriceBreakdown extends StatelessWidget {
  const RoomPriceBreakdown({super.key, required this.room});

  final RoomModel room;

  String _formatPrice(num value) => formatVnd(value);

  @override
  Widget build(BuildContext context) {
    final bookingProvider = context.watch<BookingProvider>();
    final totalNights = bookingProvider.totalNights;
    final breakdown = bookingProvider.calculateEstimatedBreakdown(room);
    final roomQuantity = room.isHotel ? bookingProvider.roomQuantity : 1;
    final effectivePrice = bookingProvider.effectiveNightlyPrice(room);
    final petsCount = bookingProvider.petsCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.sm),
        const Divider(height: 1),
        const SizedBox(height: AppSpacing.sm),
        _buildSummaryPriceRow(
          label: roomQuantity > 1
              ? '${_formatPrice(effectivePrice)} × $totalNights đêm × $roomQuantity phòng'
              : '${_formatPrice(effectivePrice)} × $totalNights đêm',
          value: _formatPrice(breakdown.roomSubtotal),
          labelStyle: AppTypography.body.copyWith(
            color: AppColors.textSecondary,
            fontSize: 13.5,
          ),
          valueStyle: AppTypography.body.copyWith(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (breakdown.childSurcharge > 0) ...[
          const SizedBox(height: AppSpacing.xs - 2),
          _buildSummaryPriceRow(
            label:
                'Phụ thu trẻ em 6–11 tuổi (${breakdown.chargeableChildren} trẻ)',
            value: _formatPrice(breakdown.childSurcharge),
            labelStyle: AppTypography.body.copyWith(
              color: AppColors.textSecondary,
              fontSize: 13.5,
            ),
            valueStyle: AppTypography.body.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        if (breakdown.petSurcharge > 0) ...[
          const SizedBox(height: AppSpacing.xs - 2),
          _buildSummaryPriceRow(
            label: 'Phụ thu thú cưng ($petsCount thú cưng)',
            value: _formatPrice(breakdown.petSurcharge),
            labelStyle: AppTypography.body.copyWith(
              color: AppColors.textSecondary,
              fontSize: 13.5,
            ),
            valueStyle: AppTypography.body.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        _buildSummaryPriceRow(
          label: 'Tổng cộng tạm tính',
          value: _formatPrice(breakdown.total),
          labelStyle: AppTypography.body.copyWith(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
          valueStyle: AppTypography.bodyLarge.copyWith(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryPriceRow({
    required String label,
    required String value,
    required TextStyle labelStyle,
    required TextStyle valueStyle,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: labelStyle,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          flex: 0,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(value, style: valueStyle),
          ),
        ),
      ],
    );
  }
}
