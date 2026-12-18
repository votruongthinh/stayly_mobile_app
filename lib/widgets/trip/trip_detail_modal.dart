import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/widgets/common/stayly_avatar.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:flutter/material.dart';

class TripDetailModal extends StatelessWidget {
  const TripDetailModal({super.key, required this.booking});

  final BookingModel booking;

  static void show(BuildContext context, BookingModel booking) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TripDetailModal(booking: booking),
    );
  }

  String _formatDateTimeBullet(DateTime dateTime) {
    final local = dateTime.toLocal();
    return '${formatViDate(local)} • ${formatViTime(local)}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl + 4),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.xs,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Chi tiết chuyến đi',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.heading3,
                  ),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ..._buildRoomOverview(),
                  const SizedBox(height: AppSpacing.lg),
                  _buildStatusChip(),
                  ..._buildStayTimeSection(),
                  ..._buildBookerSection(),
                  ..._buildRefundNotice(),
                  ..._buildHostContactNotice(),
                  ..._buildHostSection(),
                  ..._buildPriceSection(),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildRoomOverview() {
    final room = booking.phong;
    final roomImage = room?.anhDaiDien;

    return [
      if (roomImage != null && roomImage.isNotEmpty) ...[
        ClipRRect(
          borderRadius: AppRadius.lgAll,
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: StaylyNetworkImage(
              imageUrl: roomImage,
              fit: BoxFit.cover,
              fallbackIcon: Icons.hotel_rounded,
              fallbackIconSize: 48,
              semanticLabel: room?.tenPhong ?? 'Chỗ ở Stayly',
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      Text(
        room?.tenPhong ?? 'Chỗ ở Stayly',
        style: AppTypography.heading2.copyWith(fontSize: 19),
      ),
      const SizedBox(height: 6),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.location_on_outlined,
            size: 18,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              room?.diaChiDayDu ?? booking.locationDisplayText,
              style: AppTypography.body.copyWith(
                color: AppColors.textSecondary,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    ];
  }

  Widget _buildStatusChip() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md - 2,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: booking.statusBackgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: booking.statusTextColor.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(booking.statusIcon, size: 18, color: booking.statusTextColor),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              booking.displayStatusText,
              style: AppTypography.body.copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: booking.statusTextColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildStayTimeSection() {
    final checkInStr = _formatDateTimeBullet(booking.ngayDen);
    final checkOutStr = _formatDateTimeBullet(booking.ngayDi);

    return [
      const SizedBox(height: AppSpacing.lg),
      const Divider(color: AppColors.border),
      const SizedBox(height: AppSpacing.md - 2),
      Text('Thời gian lưu trú', style: AppTypography.heading3),
      const SizedBox(height: AppSpacing.sm),
      if (booking.roomTypeSummaryText != null) ...[
        _buildInfoRow(
          icon: Icons.meeting_room_outlined,
          label: 'Hạng phòng',
          value: booking.roomTypeSummaryText!,
        ),
        const SizedBox(height: 10),
      ],
      _buildInfoRow(
        icon: Icons.calendar_today_outlined,
        label: 'Nhận phòng',
        value: checkInStr,
      ),
      const SizedBox(height: 10),
      _buildInfoRow(
        icon: Icons.event_available_outlined,
        label: 'Trả phòng',
        value: checkOutStr,
      ),
      if (booking.createdAt != null) ...[
        const SizedBox(height: 10),
        _buildInfoRow(
          icon: Icons.schedule_rounded,
          label: 'Ngày giờ đặt đơn',
          value: _formatDateTimeBullet(booking.createdAt!),
        ),
      ],
      const SizedBox(height: 10),
      _buildInfoRow(
        icon: Icons.nights_stay_outlined,
        label: 'Thời lượng',
        value: '${booking.soDem} đêm',
      ),
      const SizedBox(height: 10),
      _buildInfoRow(
        icon: Icons.people_outline_rounded,
        label: 'Thành phần khách',
        value: booking.guestSummaryText,
      ),
      if (booking.checkInThucTe != null) ...[
        const SizedBox(height: 10),
        _buildInfoRow(
          icon: Icons.login_rounded,
          label: 'Nhận phòng thực tế',
          value: _formatDateTimeBullet(booking.checkInThucTe!),
        ),
      ],
      if (booking.checkOutThucTe != null) ...[
        const SizedBox(height: 10),
        _buildInfoRow(
          icon: Icons.logout_rounded,
          label: 'Trả phòng thực tế',
          value: _formatDateTimeBullet(booking.checkOutThucTe!),
        ),
      ],
      if (booking.ngayHuy != null) ...[
        const SizedBox(height: 10),
        _buildInfoRow(
          icon: Icons.cancel_outlined,
          label: 'Thời gian hủy',
          value: _formatDateTimeBullet(booking.ngayHuy!),
        ),
      ],
      if (booking.lyDoHuy != null) ...[
        const SizedBox(height: 10),
        _buildInfoRow(
          icon: Icons.notes_rounded,
          label: 'Lý do hủy',
          value: booking.lyDoHuy!,
        ),
      ],
    ];
  }

  List<Widget> _buildBookerSection() {
    return [
      if (booking.tenNguoiDat != null ||
          booking.sdtNguoiDat != null ||
          booking.emailNguoiDat != null ||
          booking.yeuCauDacBiet != null) ...[
        const SizedBox(height: AppSpacing.lg),
        const Divider(color: AppColors.border),
        const SizedBox(height: AppSpacing.md - 2),
        Text('Thông tin người đặt', style: AppTypography.heading3),
        const SizedBox(height: AppSpacing.sm),
        if (booking.tenNguoiDat != null) ...[
          _buildInfoRow(
            icon: Icons.person_outline_rounded,
            label: 'Họ và tên',
            value: booking.tenNguoiDat!,
          ),
          const SizedBox(height: 8),
        ],
        if (booking.sdtNguoiDat != null) ...[
          _buildInfoRow(
            icon: Icons.phone_outlined,
            label: 'Số điện thoại',
            value: booking.sdtNguoiDat!,
          ),
          const SizedBox(height: 8),
        ],
        if (booking.emailNguoiDat != null) ...[
          _buildInfoRow(
            icon: Icons.email_outlined,
            label: 'Email',
            value: booking.emailNguoiDat!,
          ),
          const SizedBox(height: 8),
        ],
        if (booking.yeuCauDacBiet != null)
          _buildInfoRow(
            icon: Icons.notes_rounded,
            label: 'Yêu cầu đặc biệt',
            value: booking.yeuCauDacBiet!,
          ),
      ],
    ];
  }

  List<Widget> _buildRefundNotice() {
    return [
      if (booking.hoanTien != null) ...[
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm + 4),
          decoration: BoxDecoration(
            color: AppColors.successTint,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Thông tin hoàn tiền',
                style: AppTypography.body.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(height: 8),
              _buildPriceRow('Trạng thái', booking.hoanTien!.statusLabel),
              const SizedBox(height: 4),
              _buildPriceRow(
                'Tỷ lệ hoàn tiền',
                '${booking.hoanTien!.tyLeHoan}%',
              ),
              const SizedBox(height: 4),
              _buildPriceRow(
                'Số tiền đã hoàn',
                formatVnd(booking.hoanTien!.soTienHoan),
              ),
              if (booking.hoanTien!.processedAt != null) ...[
                const SizedBox(height: 4),
                _buildPriceRow(
                  'Thời gian xử lý',
                  _formatDateTimeBullet(booking.hoanTien!.processedAt!),
                ),
              ],
            ],
          ),
        ),
      ],
    ];
  }

  List<Widget> _buildHostContactNotice() {
    return [
      if (booking.requiresHostContactForCancel) ...[
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm + 4),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8E1),
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: const Color(0xFFFFE082)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: Color(0xFFE65100),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Đơn đang lưu trú không hỗ trợ hủy trực tiếp trên ứng dụng. Nếu cần hỗ trợ thay đổi lịch trình, vui lòng liên hệ trực tiếp với chủ phòng.',
                  style: AppTypography.caption.copyWith(
                    fontSize: 12.5,
                    color: const Color(0xFFBF360C),
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ];
  }

  List<Widget> _buildHostSection() {
    final room = booking.phong;
    final hostName = room?.tenChuNha?.trim().isNotEmpty == true
        ? room!.tenChuNha!.trim()
        : 'Chủ nhà Stayly';

    return [
      const SizedBox(height: AppSpacing.lg),
      const Divider(color: AppColors.border),
      const SizedBox(height: AppSpacing.md - 2),
      Text('Chủ nhà', style: AppTypography.heading3),
      const SizedBox(height: AppSpacing.sm),
      Row(
        children: [
          StaylyAvatar(
            name: hostName,
            avatarUrl: room?.avatarChuNha,
            size: 44,
            semanticLabel: 'Ảnh đại diện chủ nhà $hostName',
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hostName,
                  style: AppTypography.bodyLarge.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Đã được xác minh danh tính',
                  style: AppTypography.caption.copyWith(
                    fontSize: 13,
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _buildPriceSection() {
    return [
      const SizedBox(height: AppSpacing.lg),
      const Divider(color: AppColors.border),
      const SizedBox(height: AppSpacing.md - 2),
      Text('Chi phí lưu trú', style: AppTypography.heading3),
      const SizedBox(height: AppSpacing.sm),
      _buildPriceRow(
        booking.soLuongPhongDat > 1
            ? 'Giá phòng (${booking.soDem} đêm × ${booking.soLuongPhongDat} phòng)'
            : 'Giá phòng (${booking.soDem} đêm)',
        formatVnd(booking.roomSubtotalAmount),
      ),
      if (booking.phuThuTreEm > 0) ...[
        const SizedBox(height: 6),
        _buildPriceRow(
          'Phụ thu trẻ em (6–11 tuổi)',
          formatVnd(booking.phuThuTreEm),
        ),
      ],
      if (booking.phuThuThuCung > 0) ...[
        const SizedBox(height: 6),
        _buildPriceRow('Phụ thu thú cưng', formatVnd(booking.phuThuThuCung)),
      ],
      if (booking.tienGiamVip > 0) ...[
        const SizedBox(height: 6),
        _buildPriceRow(
          'Giảm hạng VIP${booking.tenHangVipSnapshot != null ? ' (${booking.tenHangVipSnapshot})' : ''}',
          '-${formatVnd(booking.tienGiamVip)}',
          valueColor: AppColors.success,
        ),
      ],
      if (booking.tienGiamVoucher > 0) ...[
        const SizedBox(height: 6),
        _buildPriceRow(
          'Voucher${booking.maVoucherSnapshot != null ? ' (${booking.maVoucherSnapshot})' : ''}',
          '-${formatVnd(booking.tienGiamVoucher)}',
          valueColor: AppColors.success,
        ),
      ],
      const SizedBox(height: 6),
      _buildPriceRow('Phí dịch vụ Stayly', 'Miễn phí'),
      const SizedBox(height: 6),
      _buildPriceRow('Thuế VAT (8%)', 'Đã bao gồm'),
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: Divider(color: AppColors.border),
      ),
      _buildTotalRow(),
    ];
  }

  Widget _buildTotalRow() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Tổng cộng',
                style: AppTypography.bodyLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth * 0.58,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  formatVnd(booking.totalPaidOrEstimated),
                  style: AppTypography.heading3.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(icon, size: 18, color: AppColors.textSecondary),
            ),
            const SizedBox(width: 10),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth * 0.44,
              ),
              child: Text(
                label,
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 12),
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

  Widget _buildPriceRow(String label, String value, {Color? valueColor}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth * 0.55,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  value,
                  style: AppTypography.body.copyWith(
                    fontWeight: valueColor != null
                        ? FontWeight.w600
                        : FontWeight.w500,
                    color: valueColor,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
