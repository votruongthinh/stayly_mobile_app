import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/trip/trip_detail_modal.dart';
import 'package:app_stayly/widgets/trip/trip_edit_modal.dart';
import 'package:app_stayly/widgets/trip/trip_invoice_modal.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class TripCard extends StatelessWidget {
  const TripCard({super.key, required this.booking});

  final BookingModel booking;

  Future<void> _openWriteReview(BuildContext context) async {
    final roomTitle = booking.phong?.tenPhong ?? 'Chỗ nghỉ Stayly';
    final result = await context.push(
      '/home/room/${booking.maPhong}/write-review',
      extra: {'roomTitle': roomTitle, 'bookingId': booking.id},
    );
    if (result == true && context.mounted) {
      try {
        await context.read<BookingProvider>().fetchMyBookings(
          forceRefresh: true,
        );
      } on ProviderNotFoundException catch (_) {
        // Cho phép render TripCard độc lập trong widget test.
      }
    }
  }

  void _openRoomReviews(BuildContext context) {
    final roomTitle = booking.phong?.tenPhong ?? 'Chỗ nghỉ Stayly';
    context.push('/home/room/${booking.maPhong}/reviews', extra: roomTitle);
  }

  void _openRebookRoom(BuildContext context) {
    if (booking.maPhong <= 0) return;
    context.push('/home/room/${booking.maPhong}');
  }

  @override
  Widget build(BuildContext context) {
    final bookingProvider = Provider.of<BookingProvider?>(context);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCoverImage(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md + 2,
              AppSpacing.md - 2,
              AppSpacing.md + 2,
              AppSpacing.md - 2,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ..._buildTripInfo(),
                const SizedBox(height: AppSpacing.sm),
                _buildTotalRow(),
                ..._buildRefundNotice(),
                const SizedBox(height: AppSpacing.md - 2),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: AppSpacing.xs + 2),
                ..._buildActions(context, bookingProvider),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoverImage() {
    final room = booking.phong;

    return Stack(
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl - 1),
          ),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: StaylyNetworkImage(
              imageUrl: room?.anhDaiDien,
              fit: BoxFit.cover,
              fallbackIcon: Icons.hotel_rounded,
              fallbackIconSize: 48,
              semanticLabel: room?.tenPhong ?? 'Chỗ nghỉ Stayly',
            ),
          ),
        ),
        Positioned(
          top: AppSpacing.md - 2,
          left: AppSpacing.md - 2,
          child: _buildStatusBadge(),
        ),
        Positioned(
          bottom: AppSpacing.sm,
          right: AppSpacing.sm,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs + 2,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.65),
              borderRadius: AppRadius.smAll,
            ),
            child: Text(
              '${booking.soDem} đêm • ${booking.soLuongKhach} khách${booking.soThuCung > 0 ? ' • ${booking.soThuCung} thú cưng' : ''}',
              style: AppTypography.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs + 2,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: booking.statusBackgroundColor.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: booking.statusTextColor.withValues(alpha: 0.3),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(booking.statusIcon, size: 15, color: booking.statusTextColor),
          const SizedBox(width: 6),
          Text(
            booking.displayStatusText,
            style: AppTypography.caption.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: booking.statusTextColor,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildTripInfo() {
    final room = booking.phong;
    final checkInStr = formatViDateTime(booking.ngayDen);
    final checkOutStr = formatViDateTime(booking.ngayDi);

    return [
      Text(
        room?.tenPhong ?? 'Chỗ nghỉ Stayly',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.bodyLarge.copyWith(
          fontSize: 16.5,
          fontWeight: FontWeight.w700,
          height: 1.25,
        ),
      ),
      if (booking.roomTypeSummaryText != null) ...[
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(
              Icons.meeting_room_outlined,
              size: 15,
              color: AppColors.primary,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                booking.roomTypeSummaryText!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ],
      const SizedBox(height: AppSpacing.xs),
      Row(
        children: [
          const Icon(
            Icons.location_on_outlined,
            size: 16,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              booking.locationDisplayText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(fontSize: 13.5),
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      Row(
        children: [
          const Icon(
            Icons.calendar_today_outlined,
            size: 15,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '$checkInStr – $checkOutStr',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.body.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    ];
  }

  Widget _buildTotalRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            'Tổng thanh toán:',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(fontSize: 13.5),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            formatVnd(booking.totalPaidOrEstimated),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: AppTypography.bodyLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildRefundNotice() {
    final refund = booking.hoanTien;

    return [
      if (refund != null) ...[
        const SizedBox(height: AppSpacing.xs),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: AppColors.successTint,
            borderRadius: AppRadius.smAll,
            border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.currency_exchange_rounded,
                size: 15,
                color: AppColors.success,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${refund.statusLabel}: ${refund.tyLeHoan}% (${formatVnd(refund.soTienHoan)})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.success,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ];
  }

  List<Widget> _buildActions(
    BuildContext context,
    BookingProvider? bookingProvider,
  ) {
    final isSubmitting = bookingProvider?.isSubmitting ?? false;

    return [
      if (booking.isExpired)
        _buildRebookButton(context)
      else ...[
        _buildMainActionsRow(context),
        if (booking.isPending &&
            !booking.hasPaidPayment &&
            !booking.isPaymentHoldExpired &&
            booking.ngayDi.toLocal().isAfter(DateTime.now()) &&
            bookingProvider != null) ...[
          const SizedBox(height: AppSpacing.xs),
          _buildPendingActionsRow(context, isSubmitting),
        ],
        if (booking.isConfirmed &&
            booking.canCancel &&
            bookingProvider != null) ...[
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: isSubmitting
                  ? null
                  : () => _showCancelWithRefundPreviewDialog(
                      context,
                      bookingProvider,
                    ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.error,
                minimumSize: const Size(0, 36),
              ),
              icon: const Icon(Icons.cancel_outlined, size: 16),
              label: const Text(
                'Hủy đặt phòng',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ],
    ];
  }

  Widget _buildRebookButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: () => _openRebookRoom(context),
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 40),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.smAll + BorderRadius.circular(2),
          ),
          elevation: 0,
        ),
        icon: const Icon(Icons.refresh_rounded, size: 17),
        label: const Text(
          'Đặt lại',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildMainActionsRow(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: _buildOutlinedAction(
            'Chi tiết',
            () => TripDetailModal.show(context, booking),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          flex: 4,
          child: _buildOutlinedAction(
            'Hóa đơn',
            () => TripInvoiceModal.show(context, booking),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(flex: 4, child: _buildPrimaryTrailingButton(context)),
      ],
    );
  }

  Widget _buildOutlinedAction(String label, VoidCallback onPressed) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.smAll + BorderRadius.circular(2),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildPendingActionsRow(BuildContext context, bool isSubmitting) {
    return Row(
      children: [
        Expanded(
          child: TextButton.icon(
            onPressed: isSubmitting ? null : () => _openEditBooking(context),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              minimumSize: const Size(0, 36),
            ),
            icon: const Icon(Icons.edit_calendar_outlined, size: 16),
            label: const Text(
              'Chỉnh sửa',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: TextButton.icon(
            onPressed: isSubmitting
                ? null
                : () => _confirmCancelPendingBooking(context),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error,
              minimumSize: const Size(0, 36),
            ),
            icon: const Icon(Icons.close_rounded, size: 16),
            label: const Text(
              'Hủy đặt phòng',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPrimaryTrailingButton(BuildContext context) {
    if (booking.isPending && !booking.hasPaidPayment) {
      if (booking.isPaymentHoldExpired) {
        return FilledButton(
          onPressed: () => _openRebookRoom(context),
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 40),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.smAll + BorderRadius.circular(2),
            ),
            elevation: 0,
          ),
          child: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'Đặt lại',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        );
      }
      return FilledButton(
        onPressed: () async {
          await context.push('/home/bookings/${booking.id}/payment');
          if (!context.mounted) return;
          try {
            await context.read<BookingProvider>().fetchMyBookings(
              forceRefresh: true,
            );
          } on ProviderNotFoundException catch (_) {
            // Cho phép render TripCard độc lập trong widget test.
          }
        },
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 40),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.smAll + BorderRadius.circular(2),
          ),
          elevation: 0,
        ),
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Thanh toán',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      );
    }

    if (booking.canWriteReview) {
      return FilledButton(
        onPressed: () => _openWriteReview(context),
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 40),
          backgroundColor: AppColors.primaryTint,
          foregroundColor: AppColors.primary,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.smAll + BorderRadius.circular(2),
          ),
          elevation: 0,
        ),
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Viết đánh giá',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      );
    }

    if (booking.isCompleted && booking.hasReview) {
      return FilledButton(
        onPressed: () => _openRoomReviews(context),
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 40),
          backgroundColor: AppColors.successTint,
          foregroundColor: AppColors.success,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.smAll + BorderRadius.circular(2),
          ),
          elevation: 0,
        ),
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Đã đánh giá',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      );
    }

    return FilledButton(
      onPressed: () => _openRoomReviews(context),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 40),
        backgroundColor: AppColors.surfaceSubtle,
        foregroundColor: AppColors.textPrimary,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.smAll + BorderRadius.circular(2),
        ),
        elevation: 0,
      ),
      child: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          'Xem đánh giá',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Future<void> _openEditBooking(BuildContext context) async {
    final saved = await TripEditModal.show(context, booking);
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showStaylySnackBar(
        'Đã cập nhật đơn đặt phòng thành công.',
        type: StaylySnackBarType.success,
      );
    }
  }

  Future<void> _confirmCancelPendingBooking(BuildContext context) async {
    final bookingProvider = Provider.of<BookingProvider?>(
      context,
      listen: false,
    );
    if (bookingProvider == null) return;

    final roomName = booking.phong?.tenPhong.trim().isNotEmpty == true
        ? booking.phong!.tenPhong
        : 'Chỗ nghỉ Stayly';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hủy đặt phòng?'),
        content: Text(
          'Bạn có chắc chắn muốn hủy đơn đặt phòng tại "$roomName"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Giữ lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Xác nhận hủy'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final updated = await bookingProvider.cancelBookingWithResult(booking.id);
    if (!context.mounted) return;
    messenger.showStaylySnackBar(
      updated != null
          ? 'Đã hủy đơn đặt phòng thành công.'
          : (bookingProvider.errorMessage ?? 'Không thể hủy đơn đặt phòng.'),
      type: updated != null
          ? StaylySnackBarType.success
          : StaylySnackBarType.error,
    );
  }

  Future<void> _showCancelWithRefundPreviewDialog(
    BuildContext context,
    BookingProvider bookingProvider,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final updated = await showDialog<BookingModel?>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CancelRefundPreviewDialog(
        booking: booking,
        bookingProvider: bookingProvider,
      ),
    );
    if (updated == null || !context.mounted) return;

    final refund = updated.hoanTien;
    final msg = refund != null
        ? 'Đã hủy đơn đặt phòng. Hoàn ${refund.tyLeHoan}% (${formatVnd(refund.soTienHoan)}).'
        : 'Đã hủy đơn đặt phòng thành công.';
    messenger.showStaylySnackBar(msg, type: StaylySnackBarType.success);
  }
}

class _CancelRefundPreviewDialog extends StatefulWidget {
  const _CancelRefundPreviewDialog({
    required this.booking,
    required this.bookingProvider,
  });

  final BookingModel booking;
  final BookingProvider bookingProvider;

  @override
  State<_CancelRefundPreviewDialog> createState() =>
      _CancelRefundPreviewDialogState();
}

class _CancelRefundPreviewDialogState
    extends State<_CancelRefundPreviewDialog> {
  final TextEditingController _reasonController = TextEditingController();
  RefundPreviewModel? _preview;
  bool _isLoadingPreview = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadPreview();
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _loadPreview() async {
    setState(() {
      _isLoadingPreview = true;
      _errorMessage = null;
    });
    final preview = await widget.bookingProvider.fetchRefundPreview(
      widget.booking.id,
    );
    if (!mounted) return;
    setState(() {
      _isLoadingPreview = false;
      _preview = preview;
      if (preview == null) {
        _errorMessage =
            widget.bookingProvider.errorMessage ??
            'Không thể tải mức hoàn tiền dự kiến.';
      }
    });
  }

  Future<void> _handleConfirmCancel() async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    final updated = await widget.bookingProvider.cancelBookingWithResult(
      widget.booking.id,
      reason: _reasonController.text.trim(),
    );
    if (!mounted) return;
    if (updated != null) {
      Navigator.of(context).pop(updated);
      return;
    }
    setState(() {
      _isSubmitting = false;
      _errorMessage =
          widget.bookingProvider.errorMessage ?? 'Không thể hủy đơn đặt phòng.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final roomName = widget.booking.phong?.tenPhong.trim().isNotEmpty == true
        ? widget.booking.phong!.tenPhong
        : 'Chỗ nghỉ Stayly';
    final preview = _preview;

    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Hủy đặt phòng & hoàn tiền'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              roomName,
              style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_isLoadingPreview) ...[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Row(
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text('Đang kiểm tra mức hoàn tiền dự kiến...'),
                    ),
                  ],
                ),
              ),
            ] else if (preview == null) ...[
              Text(
                _errorMessage ?? 'Không thể tải mức hoàn tiền dự kiến.',
                style: AppTypography.body.copyWith(color: AppColors.error),
              ),
              const SizedBox(height: AppSpacing.xs),
              TextButton.icon(
                onPressed: _loadPreview,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Thử lại'),
              ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.sm + 2),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: AppRadius.mdAll,
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _previewRow(
                      'Trước ngày nhận phòng',
                      '${preview.daysBeforeCheckIn} ngày',
                    ),
                    const SizedBox(height: 6),
                    _previewRow('Tỷ lệ hoàn tiền', '${preview.tyLeHoan}%'),
                    const SizedBox(height: 6),
                    _previewRow(
                      'Số tiền đã thanh toán',
                      formatVnd(preview.soTienGoc),
                    ),
                    const Divider(height: 16, color: AppColors.border),
                    _previewRow(
                      'Số tiền hoàn dự kiến',
                      formatVnd(preview.soTienHoan),
                      highlight: true,
                    ),
                    if (preview.policyNote.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        preview.policyNote,
                        style: AppTypography.caption.copyWith(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                key: const ValueKey('cancel_booking_reason_field'),
                controller: _reasonController,
                enabled: !_isSubmitting,
                maxLines: 2,
                maxLength: 250,
                decoration: const InputDecoration(
                  labelText: 'Lý do hủy (không bắt buộc)',
                  hintText: 'Ví dụ: Thay đổi kế hoạch chuyến đi...',
                  isDense: true,
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _errorMessage!,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting
              ? null
              : () => Navigator.of(context).pop(null),
          child: const Text('Giữ lại'),
        ),
        FilledButton(
          onPressed:
              (_isLoadingPreview ||
                  _isSubmitting ||
                  preview == null ||
                  !preview.canCancel)
              ? null
              : _handleConfirmCancel,
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Xác nhận hủy'),
        ),
      ],
    );
  }

  Widget _previewRow(String label, String value, {bool highlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.caption.copyWith(
              fontSize: 13,
              fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
              color: highlight
                  ? AppColors.textPrimary
                  : AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: AppTypography.body.copyWith(
            fontSize: highlight ? 14.5 : 13.5,
            fontWeight: FontWeight.w700,
            color: highlight ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
