import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/widgets/common/stayly_avatar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class RoomHostedBySection extends StatelessWidget {
  const RoomHostedBySection({
    super.key,
    required this.room,
    required this.isLoadingHost,
  });

  final RoomModel room;
  final bool isLoadingHost;

  String _formatJoinDate(DateTime? date) {
    if (date == null || date.millisecondsSinceEpoch <= 0) {
      return 'Đối tác lưu trú trên Stayly';
    }
    final local = date.toLocal();
    return 'Đã tham gia vào tháng ${DateFormat('MM/yyyy').format(local)}';
  }

  @override
  Widget build(BuildContext context) {
    final hostName = room.tenChuNha?.trim();
    if ((hostName == null || hostName.isEmpty) && !isLoadingHost) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Thông tin chủ nhà', style: AppTypography.heading3),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: AppColors.border),
          ),
          child: isLoadingHost && (hostName == null || hostName.isEmpty)
              ? Row(
                  children: [
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Đang tải thông tin chủ nhà...',
                      style: AppTypography.body.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StaylyAvatar(
                          name: hostName ?? 'H',
                          avatarUrl: room.avatarChuNha,
                          size: 54,
                          semanticLabel: 'Ảnh đại diện chủ nhà $hostName',
                        ),
                        const SizedBox(width: AppSpacing.md - 2),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Chủ nhà $hostName',
                                style: AppTypography.bodyLarge.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                _formatJoinDate(room.ngayThamGiaChuNha),
                                style: AppTypography.caption.copyWith(
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        const Icon(
                          Icons.verified_user_outlined,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Chủ nhà quản lý trực tiếp phòng lưu trú tại ${room.diaDiemHienThi}.',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
