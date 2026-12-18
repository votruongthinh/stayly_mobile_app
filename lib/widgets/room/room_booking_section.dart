import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/screens/booking/booking_availability_calendar_screen.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/room/room_guest_selector.dart';
import 'package:app_stayly/widgets/room/room_price_breakdown.dart';
import 'package:app_stayly/widgets/room/room_type_card.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

String formatRoomNightlyPriceLabel(
  RoomModel room,
  double price, {
  RoomTypeModel? selectedRoomType,
}) {
  final showFromPrefix =
      room.isHotel && selectedRoomType == null && room.hasActiveRoomTypes;
  return showFromPrefix ? 'Từ ${formatVnd(price)}' : formatVnd(price);
}

Future<DateTimeRange?> openRoomAvailabilityCalendar(
  BuildContext context, {
  required RoomModel room,
  required BookingProvider bookingProvider,
}) {
  return openBookingAvailabilityCalendar(
    context,
    roomTitle: room.tenPhong,
    roomTypeName: room.isHotel
        ? bookingProvider.selectedRoomType?.tenLoaiPhong
        : null,
    totalRooms: room.isHotel
        ? bookingProvider.selectedRoomTypeTotalRooms
        : null,
    occupancySegments: room.isHotel
        ? bookingProvider.activeOccupancySegmentsForSelectedRoomType()
        : const [],
    initialCheckIn: bookingProvider.checkIn,
    initialCheckOut: bookingProvider.checkOut,
    checkInTime: bookingProvider.checkInTime,
    checkOutTime: bookingProvider.checkOutTime,
    unavailableRanges: bookingProvider.activeUnavailableRanges(),
    isLoading: bookingProvider.isLoadingAvailability,
    errorMessage: bookingProvider.availabilityErrorMessage,
    listenToBookingProvider: true,
  );
}

String _formatTimeOfDay(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

const _quickCheckInTimes = [
  TimeOfDay(hour: 12, minute: 0),
  TimeOfDay(hour: 13, minute: 0),
  TimeOfDay(hour: 14, minute: 0),
  TimeOfDay(hour: 15, minute: 0),
  TimeOfDay(hour: 16, minute: 0),
];
const _quickCheckOutTimes = [
  TimeOfDay(hour: 10, minute: 0),
  TimeOfDay(hour: 11, minute: 0),
  TimeOfDay(hour: 12, minute: 0),
  TimeOfDay(hour: 13, minute: 0),
  TimeOfDay(hour: 14, minute: 0),
];

class RoomBookingSection extends StatelessWidget {
  const RoomBookingSection({super.key, required this.room});

  final RoomModel room;

  Future<void> _pickDateRange(
    BuildContext context,
    BookingProvider bookingProvider,
  ) async {
    final picked = await openRoomAvailabilityCalendar(
      context,
      room: room,
      bookingProvider: bookingProvider,
    );

    if (picked == null || !context.mounted) return;

    final error = bookingProvider.setDateRange(picked.start, picked.end);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showStaylySnackBar(error, type: StaylySnackBarType.error);
    }
  }

  Future<void> _pickTime(
    BuildContext context, {
    required BookingProvider bookingProvider,
    required bool isCheckIn,
  }) async {
    final initialTime = isCheckIn
        ? bookingProvider.checkInTime
        : bookingProvider.checkOutTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      helpText: isCheckIn ? 'Chọn giờ nhận phòng' : 'Chọn giờ trả phòng',
      cancelText: 'Hủy',
      confirmText: 'Xong',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );

    if (picked == null || !context.mounted) return;
    _applyTime(context, bookingProvider, isCheckIn: isCheckIn, time: picked);
  }

  void _applyTime(
    BuildContext context,
    BookingProvider bookingProvider, {
    required bool isCheckIn,
    required TimeOfDay time,
  }) {
    final error = isCheckIn
        ? bookingProvider.setCheckInTime(time)
        : bookingProvider.setCheckOutTime(time);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showStaylySnackBar(error, type: StaylySnackBarType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingProvider = context.watch<BookingProvider>();
    final totalNights = bookingProvider.totalNights;
    final isHotel = room.isHotel;
    final selectedRoomType = isHotel ? bookingProvider.selectedRoomType : null;
    final effectivePrice = bookingProvider.effectiveNightlyPrice(room);
    final unavailableRanges = bookingProvider.activeUnavailableRanges();
    final selectedOccupancySegments = isHotel
        ? bookingProvider.activeOccupancySegmentsForSelectedRoomType()
        : const <RoomTypeOccupancySegment>[];
    final selectedTotalRooms = isHotel
        ? (bookingProvider.selectedRoomTypeTotalRooms ??
              selectedRoomType?.soLuongPhong ??
              0)
        : 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: TextSpan(
              style: AppTypography.body,
              children: [
                TextSpan(
                  text: formatRoomNightlyPriceLabel(
                    room,
                    effectivePrice,
                    selectedRoomType: selectedRoomType,
                  ),
                  style: AppTypography.heading3.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(
                  text: ' / đêm',
                  style: AppTypography.body.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
          if (isHotel) ...[
            const SizedBox(height: AppSpacing.md - 2),
            ..._buildRoomTypePicker(bookingProvider, selectedRoomType),
          ],
          const SizedBox(height: AppSpacing.md - 2),
          _StayDateTimePanel(
            checkIn: bookingProvider.checkIn,
            checkOut: bookingProvider.checkOut,
            checkInTime: bookingProvider.checkInTime,
            checkOutTime: bookingProvider.checkOutTime,
            totalNights: totalNights,
            onPickDates: () => _pickDateRange(context, bookingProvider),
            onClearDates: bookingProvider.clearDateSelection,
            onQuickTime: (isCheckIn, time) => _applyTime(
              context,
              bookingProvider,
              isCheckIn: isCheckIn,
              time: time,
            ),
            onCustomTime: (isCheckIn) => _pickTime(
              context,
              bookingProvider: bookingProvider,
              isCheckIn: isCheckIn,
            ),
          ),
          if (bookingProvider.errorMessage != null) ...[
            const SizedBox(height: AppSpacing.sm - 2),
            _buildBookingError(context, bookingProvider),
          ],
          const SizedBox(height: AppSpacing.sm - 2),
          RoomGuestSelector(room: room),
          if (bookingProvider.isLoadingAvailability) ...[
            const SizedBox(height: AppSpacing.sm - 2),
            Row(
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'Đang kiểm tra lịch trống của phòng...',
                  style: AppTypography.caption,
                ),
              ],
            ),
          ] else if (bookingProvider.availabilityErrorMessage != null) ...[
            const SizedBox(height: AppSpacing.sm - 2),
            _buildAvailabilityError(bookingProvider),
          ] else if (unavailableRanges.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm - 2),
            _buildUnavailableRangesCard(
              unavailableRanges,
              onViewCalendar: () => _pickDateRange(context, bookingProvider),
            ),
          ] else if (isHotel &&
              selectedTotalRooms > 1 &&
              selectedOccupancySegments.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm - 2),
            _buildPartialOccupancyCard(
              selectedRoomType: selectedRoomType,
              selectedTotalRooms: selectedTotalRooms,
              selectedOccupancySegments: selectedOccupancySegments,
              onViewCalendar: () => _pickDateRange(context, bookingProvider),
            ),
          ],
          if (totalNights > 0 && !bookingProvider.hasCurrentScheduleIssue) ...[
            RoomPriceBreakdown(room: room),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildRoomTypePicker(
    BookingProvider bookingProvider,
    RoomTypeModel? selectedRoomType,
  ) {
    final activeRoomTypes = room.activeLoaiPhongs;
    return [
      if (activeRoomTypes.isEmpty)
        _buildNoRoomTypesNotice()
      else ...[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${activeRoomTypes.length} hạng phòng đang mở bán',
              style: AppTypography.body.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            if (selectedRoomType != null)
              Flexible(
                child: Text(
                  selectedRoomType.tenLoaiPhong,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        for (var i = 0; i < activeRoomTypes.length; i++) ...[
          RoomTypeCard(
            roomType: activeRoomTypes[i],
            availability: bookingProvider.availabilityForRoomType(
              activeRoomTypes[i].id,
            ),
            isSelected: selectedRoomType?.id == activeRoomTypes[i].id,
            onTap: () =>
                bookingProvider.selectRoomType(activeRoomTypes[i], room: room),
          ),
          if (i < activeRoomTypes.length - 1)
            const SizedBox(height: AppSpacing.xs),
        ],
        if (selectedRoomType != null) ...[
          const SizedBox(height: AppSpacing.sm - 2),
          _buildRoomQuantityBox(bookingProvider, selectedRoomType),
        ],
      ],
    ];
  }

  Widget _buildNoRoomTypesNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: AppColors.warningTint,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppColors.warning,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              'Chỗ nghỉ hiện chưa mở bán hạng phòng nào. Vui lòng quay lại sau.',
              style: AppTypography.caption.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoomQuantityBox(
    BookingProvider bookingProvider,
    RoomTypeModel selectedRoomType,
  ) {
    final roomQuantity = room.isHotel ? bookingProvider.roomQuantity : 1;
    final maxRoomQuantity = room.isHotel
        ? bookingProvider.maxSelectableRoomQuantity
        : 1;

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
      child: GuestCounterRow(
        title: 'Số lượng phòng',
        subtitle: maxRoomQuantity <= 0
            ? 'Hạng phòng này đã hết phòng cho ngày đã chọn'
            : '${selectedRoomType.tenLoaiPhong} · Tối đa $maxRoomQuantity phòng',
        value: roomQuantity,
        decrementTooltip: 'Giảm số lượng phòng',
        incrementTooltip: 'Tăng số lượng phòng',
        onDecrement: roomQuantity > 1
            ? () =>
                  bookingProvider.setRoomQuantity(roomQuantity - 1, room: room)
            : null,
        onIncrement: roomQuantity < maxRoomQuantity
            ? () =>
                  bookingProvider.setRoomQuantity(roomQuantity + 1, room: room)
            : null,
      ),
    );
  }

  Widget _buildBookingError(
    BuildContext context,
    BookingProvider bookingProvider,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm - 2),
      decoration: BoxDecoration(
        color: AppColors.errorTint,
        borderRadius: AppRadius.smAll + BorderRadius.circular(2),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 16,
                color: AppColors.error,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  bookingProvider.errorMessage!,
                  style: AppTypography.caption.copyWith(
                    fontSize: 12.5,
                    color: AppColors.error,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          if (bookingProvider.hasCurrentScheduleIssue) ...[
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _pickDateRange(context, bookingProvider),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xxs,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.date_range_rounded, size: 16),
                label: const Text('Chọn lại ngày khác'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAvailabilityError(BookingProvider bookingProvider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.errorTint,
        borderRadius: AppRadius.smAll + BorderRadius.circular(2),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded, size: 16, color: AppColors.error),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              bookingProvider.availabilityErrorMessage!,
              style: AppTypography.caption.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: () => bookingProvider.fetchRoomAvailability(
              room.id,
              forceRefresh: true,
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error,
              visualDensity: VisualDensity.compact,
            ),
            child: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }

  /// Hàng tiêu đề chung của 2 thẻ lịch đã đặt/đang giữ: icon, tiêu đề và nút "Xem lịch".
  Widget _buildCalendarCardHeader({
    required IconData icon,
    required String title,
    required VoidCallback onViewCalendar,
  }) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            style: AppTypography.caption.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        TextButton(
          onPressed: onViewCalendar,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(
            'Xem lịch',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _buildUnavailableRangesCard(
    List<BookingUnavailableRange> unavailableRanges, {
    required VoidCallback onViewCalendar,
  }) {
    final shortDateTimeFmt = DateFormat('dd/MM HH:mm');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm - 2),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: AppRadius.smAll + BorderRadius.circular(2),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCalendarCardHeader(
            icon: Icons.calendar_month_rounded,
            title: 'Lịch đã đặt / đang giữ (${unavailableRanges.length}):',
            onViewCalendar: onViewCalendar,
          ),
          const SizedBox(height: AppSpacing.xxs + 2),
          Wrap(
            spacing: 6,
            runSpacing: 5,
            children: unavailableRanges.take(4).map((range) {
              final isHold = range.isHolding;
              final chipBg = isHold
                  ? AppColors.warningTint
                  : AppColors.primaryTint;
              final chipBorder = isHold
                  ? AppColors.warning.withValues(alpha: 0.45)
                  : AppColors.primarySoft;
              final chipAccent = isHold
                  ? const Color(0xFF9A5B00)
                  : AppColors.primaryDark;
              final prefix = isHold ? 'Giữ chỗ' : 'Đã đặt';
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: chipBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: chipBorder),
                ),
                child: Text(
                  '$prefix · ${shortDateTimeFmt.format(range.checkIn)} – ${shortDateTimeFmt.format(range.checkOut)}',
                  style: AppTypography.caption.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: chipAccent,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildPartialOccupancyCard({
    required RoomTypeModel? selectedRoomType,
    required int selectedTotalRooms,
    required List<RoomTypeOccupancySegment> selectedOccupancySegments,
    required VoidCallback onViewCalendar,
  }) {
    final shortDateTimeFmt = DateFormat('dd/MM HH:mm');

    return Container(
      key: const ValueKey('hotel_partial_occupancy_summary'),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm - 2),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: AppRadius.smAll + BorderRadius.circular(2),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCalendarCardHeader(
            icon: Icons.meeting_room_outlined,
            title:
                'Phòng đang giữ / đã đặt (${selectedRoomType?.tenLoaiPhong ?? 'Hạng phòng'} · $selectedTotalRooms phòng):',
            onViewCalendar: onViewCalendar,
          ),
          const SizedBox(height: AppSpacing.xxs + 2),
          Wrap(
            spacing: 6,
            runSpacing: 5,
            children: selectedOccupancySegments.take(4).map((segment) {
              final holdingNow = segment.effectiveHoldingRooms();
              final remainingNow = segment.effectiveRemainingRooms(
                selectedTotalRooms,
              );
              final hasHold = holdingNow > 0;
              final chipBg = hasHold
                  ? AppColors.warningTint
                  : AppColors.primaryTint;
              final chipBorder = hasHold
                  ? AppColors.warning.withValues(alpha: 0.45)
                  : AppColors.primarySoft;
              final chipAccent = hasHold
                  ? const Color(0xFF9A5B00)
                  : AppColors.primaryDark;
              final statusPrefix = hasHold && segment.bookedRooms > 0
                  ? 'Đặt ${segment.bookedRooms} · Giữ $holdingNow/$selectedTotalRooms'
                  : (hasHold
                        ? 'Giữ $holdingNow/$selectedTotalRooms'
                        : 'Đã đặt ${segment.bookedRooms}/$selectedTotalRooms');
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: chipBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: chipBorder),
                ),
                child: Text(
                  '$statusPrefix · ${shortDateTimeFmt.format(segment.checkIn)} – ${shortDateTimeFmt.format(segment.checkOut)} (còn $remainingNow)',
                  style: AppTypography.caption.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: chipAccent,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _StayDateTimePanel extends StatefulWidget {
  const _StayDateTimePanel({
    required this.checkIn,
    required this.checkOut,
    required this.checkInTime,
    required this.checkOutTime,
    required this.totalNights,
    required this.onPickDates,
    required this.onClearDates,
    required this.onQuickTime,
    required this.onCustomTime,
  });

  final DateTime? checkIn;
  final DateTime? checkOut;
  final TimeOfDay checkInTime;
  final TimeOfDay checkOutTime;
  final int totalNights;
  final VoidCallback onPickDates;
  final VoidCallback onClearDates;
  final void Function(bool isCheckIn, TimeOfDay time) onQuickTime;
  final void Function(bool isCheckIn) onCustomTime;

  @override
  State<_StayDateTimePanel> createState() => _StayDateTimePanelState();
}

class _StayDateTimePanelState extends State<_StayDateTimePanel> {
  bool? _trayForCheckIn;

  void _toggleTray(bool isCheckIn) => setState(
    () => _trayForCheckIn = _trayForCheckIn == isCheckIn ? null : isCheckIn,
  );

  void _pickQuick(bool isCheckIn, TimeOfDay time) {
    setState(() => _trayForCheckIn = null);
    widget.onQuickTime(isCheckIn, time);
  }

  void _pickCustom(bool isCheckIn) {
    setState(() => _trayForCheckIn = null);
    widget.onCustomTime(isCheckIn);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final hasDates = widget.checkIn != null || widget.checkOut != null;
    const middleWidth = 44.0;

    final panel = Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildDateCard(
                  label: 'Nhận phòng',
                  date: widget.checkIn,
                  showClear: false,
                ),
              ),
              SizedBox(
                width: middleWidth,
                child: Center(child: _buildNightsBadge(reduceMotion)),
              ),
              Expanded(
                child: _buildDateCard(
                  label: 'Trả phòng',
                  date: widget.checkOut,
                  showClear: hasDates,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _buildTimePill(
                  isCheckIn: true,
                  reduceMotion: reduceMotion,
                ),
              ),
              SizedBox(
                width: middleWidth,
                child: Center(
                  child: Container(
                    width: 1,
                    height: 36,
                    color: AppColors.border,
                  ),
                ),
              ),
              Expanded(
                child: _buildTimePill(
                  isCheckIn: false,
                  reduceMotion: reduceMotion,
                ),
              ),
            ],
          ),
          AnimatedSwitcher(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SizeTransition(
                sizeFactor: animation,
                alignment: Alignment.topCenter,
                child: child,
              ),
            ),
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topCenter,
              children: [...previous, ?current],
            ),
            child: _buildTray(),
          ),
        ],
      ),
    );

    if (reduceMotion) return panel;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      child: panel,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 14),
          child: child,
        ),
      ),
    );
  }

  Widget _buildDateCard({
    required String label,
    required DateTime? date,
    required bool showClear,
  }) {
    final value = date != null ? formatViDate(date) : 'Chọn ngày';
    return _Pressable(
      child: Semantics(
        button: true,
        label: '$label: $value. Chọn ngày nhận và trả phòng',
        child: Material(
          color: AppColors.background,
          borderRadius: AppRadius.mdAll,
          child: InkWell(
            borderRadius: AppRadius.mdAll,
            onTap: widget.onPickDates,
            child: Container(
              constraints: const BoxConstraints(minHeight: 72),
              padding: const EdgeInsets.fromLTRB(10, 10, 6, 10),
              decoration: BoxDecoration(
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      if (showClear)
                        IconButton(
                          tooltip: 'Xóa ngày đã chọn',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 24,
                          ),
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: widget.onClearDates,
                        )
                      else
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      maxLines: 1,
                      style: AppTypography.body.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: date != null
                            ? AppColors.textPrimary
                            : AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNightsBadge(bool reduceMotion) {
    final nights = widget.totalNights;
    return Semantics(
      liveRegion: true,
      child: AnimatedSwitcher(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 550),
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: CurvedAnimation(
            parent: animation,
            curve: Curves.elasticOut,
            reverseCurve: Curves.easeIn,
          ),
          child: child,
        ),
        child: nights > 0
            ? Container(
                key: ValueKey('nights_$nights'),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$nights đêm',
                    style: AppTypography.caption.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              )
            : Container(
                key: const ValueKey('nights_arrow'),
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: AppColors.primaryTint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
      ),
    );
  }

  Widget _buildTimePill({required bool isCheckIn, required bool reduceMotion}) {
    final time = isCheckIn ? widget.checkInTime : widget.checkOutTime;
    final isOpen = _trayForCheckIn == isCheckIn;
    final text = '${isCheckIn ? 'Nhận' : 'Trả'}: ${_formatTimeOfDay(time)}';
    return _Pressable(
      child: Semantics(
        button: true,
        label: isCheckIn
            ? 'Chọn giờ nhận phòng, hiện tại ${_formatTimeOfDay(time)}'
            : 'Chọn giờ trả phòng, hiện tại ${_formatTimeOfDay(time)}',
        child: Material(
          color: isOpen ? AppColors.primaryTint : AppColors.surface,
          borderRadius: AppRadius.mdAll,
          child: InkWell(
            borderRadius: AppRadius.mdAll,
            onTap: () => _toggleTray(isCheckIn),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              decoration: BoxDecoration(
                borderRadius: AppRadius.mdAll,
                border: Border.all(
                  color: isOpen ? AppColors.primarySoft : AppColors.border,
                ),
              ),
              // Màn hẹp (360px) chỉ còn ~110px mỗi cột: bỏ icon đồng hồ để giờ không bị cắt.
              child: LayoutBuilder(
                builder: (context, constraints) => Row(
                  children: [
                    if (constraints.maxWidth >= 140) ...[
                      const Icon(
                        Icons.schedule_rounded,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          text,
                          maxLines: 1,
                          style: AppTypography.body.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: isOpen ? 0.5 : 0,
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTray() {
    final forCheckIn = _trayForCheckIn;
    if (forCheckIn == null) {
      return const SizedBox(
        key: ValueKey('tray_closed'),
        width: double.infinity,
      );
    }
    final current = forCheckIn ? widget.checkInTime : widget.checkOutTime;
    final options = forCheckIn ? _quickCheckInTimes : _quickCheckOutTimes;
    return Padding(
      key: ValueKey('tray_$forCheckIn'),
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              forCheckIn
                  ? 'Chọn nhanh giờ nhận phòng'
                  : 'Chọn nhanh giờ trả phòng',
              style: AppTypography.caption.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final option in options)
                  _Pressable(
                    child: ChoiceChip(
                      label: Text(_formatTimeOfDay(option)),
                      selected: option == current,
                      showCheckmark: false,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.surface,
                      side: BorderSide(
                        color: option == current
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                      labelStyle: AppTypography.caption.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: option == current
                            ? Colors.white
                            : AppColors.textPrimary,
                      ),
                      onSelected: (_) => _pickQuick(forCheckIn, option),
                    ),
                  ),
                _Pressable(
                  child: ActionChip(
                    avatar: const Icon(
                      Icons.more_time_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    label: const Text('Giờ khác'),
                    backgroundColor: AppColors.surface,
                    side: const BorderSide(color: AppColors.border),
                    labelStyle: AppTypography.caption.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                    onPressed: () => _pickCustom(forCheckIn),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Pressable extends StatefulWidget {
  const _Pressable({required this.child});

  final Widget child;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _pressed = false;
  bool _hovered = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Listener(
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: AnimatedScale(
          scale: reduceMotion ? 1 : (_pressed ? 0.96 : (_hovered ? 1.02 : 1)),
          duration: const Duration(milliseconds: 160),
          curve: _pressed ? Curves.easeOut : Curves.easeOutBack,
          child: widget.child,
        ),
      ),
    );
  }
}
