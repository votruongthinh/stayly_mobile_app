import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/host/host_booking_model.dart';
import 'package:app_stayly/widgets/host/host_guest_avatar.dart';
import 'package:app_stayly/widgets/host/host_status_chip.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:flutter/material.dart';

Future<void> showHostDayBookingsSheet(
  BuildContext context, {
  required DateTime day,
  required List<HostBookingModel> bookings,
  required ValueChanged<HostBookingModel> onOpenBookingDetail,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: HostColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.78,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: HostColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lịch ngày ${formatViDate(day)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: HostColors.inkPrimary,
                            ),
                          ),
                          Text(
                            bookings.isEmpty
                                ? 'Chưa có booking chiếm lịch trong ngày này'
                                : '${bookings.length} đơn đặt phòng liên quan',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: HostColors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Đóng',
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: HostColors.border),
              if (bookings.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Ngày này hiện còn trống, chưa có khách lưu trú.',
                    style: TextStyle(color: HostColors.inkSecondary),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                    itemCount: bookings.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, index) {
                      final booking = bookings[index];
                      return _HostDayBookingDetailTile(
                        booking: booking,
                        day: day,
                        onOpenDetail: () {
                          Navigator.of(sheetContext).pop();
                          onOpenBookingDetail(booking);
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _HostDayBookingDetailTile extends StatelessWidget {
  const _HostDayBookingDetailTile({
    required this.booking,
    required this.day,
    required this.onOpenDetail,
  });

  final HostBookingModel booking;
  final DateTime day;
  final VoidCallback onOpenDetail;

  String _dayRoleLabel() {
    final target = DateTime(day.year, day.month, day.day);
    final inLocal = booking.checkIn.toLocal();
    final outLocal = booking.checkOut.toLocal();
    final inDay = DateTime(inLocal.year, inLocal.month, inLocal.day);
    final outDay = DateTime(outLocal.year, outLocal.month, outLocal.day);
    if (target.isAtSameMomentAs(inDay)) {
      return 'Nhận phòng ${formatViTime(inLocal)}';
    }
    if (target.isAtSameMomentAs(outDay) && outDay.isAfter(inDay)) {
      return 'Trả phòng ${formatViTime(outLocal)}';
    }
    return 'Đang lưu trú';
  }

  @override
  Widget build(BuildContext context) {
    final guestName = booking.bookerName?.trim().isNotEmpty == true
        ? booking.bookerName!
        : (booking.guest?.name.trim().isNotEmpty == true
              ? booking.guest!.name
              : 'Khách đặt phòng');
    final roomTitle = booking.room?.tenPhong.trim().isNotEmpty == true
        ? booking.room!.tenPhong
        : 'Phòng #${booking.roomId}';
    final roleLabel = _dayRoleLabel();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HostColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HostColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              HostGuestAvatar(
                name: guestName,
                avatarUrl: booking.guest?.avatar,
                size: 38,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            guestName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: HostColors.inkPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: HostColors.neutralTint,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: HostColors.border),
                          ),
                          child: Text(
                            'Mã #${booking.id}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: HostColors.inkPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      booking.roomTypeSummaryText != null
                          ? '$roomTitle · ${booking.roomTypeSummaryText}'
                          : roomTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: HostColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              HostStatusChip.booking(booking),
              HostStatusChip.payment(isPaid: booking.hasPaidPayment),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: HostColors.brandTint,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  roleLabel,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: HostColors.brand,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _sheetInfoRow(
            Icons.date_range_rounded,
            'Nhận → Trả:',
            '${formatViDateTime(booking.checkIn)} → ${formatViDateTime(booking.checkOut)}',
          ),
          const SizedBox(height: 4),
          _sheetInfoRow(
            Icons.people_outline_rounded,
            'Số lượng khách:',
            '${booking.guestSummaryText} (${booking.nights} đêm)',
          ),
          if (booking.displayAmount > 0) ...[
            const SizedBox(height: 4),
            _sheetInfoRow(
              Icons.payments_outlined,
              'Tổng tiền:',
              '${formatVnd(booking.displayAmount)} (${booking.amountLabel})',
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onOpenDetail,
              style: OutlinedButton.styleFrom(
                foregroundColor: HostColors.brand,
                side: const BorderSide(color: HostColors.brandSoft),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Icons.open_in_new_rounded, size: 15),
              label: const Text(
                'Xem chi tiết đơn đặt phòng',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sheetInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: HostColors.inkSecondary),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: HostColors.inkSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              color: HostColors.inkPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class HostBookingCalendar extends StatelessWidget {
  const HostBookingCalendar({
    super.key,
    required this.focusedMonth,
    required this.bookings,
    required this.selectedDay,
    required this.onSelectDay,
    this.nowOverride,
  });

  final DateTime focusedMonth;
  final List<HostBookingModel> bookings;
  final DateTime? selectedDay;
  final ValueChanged<DateTime> onSelectDay;
  final DateTime? nowOverride;

  static const List<String> _weekdayLabels = [
    'T2',
    'T3',
    'T4',
    'T5',
    'T6',
    'T7',
    'CN',
  ];

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool isCalendarVisibleBooking(
    HostBookingModel booking, {
    DateTime? now,
  }) {
    if (booking.isCancelled || booking.isExpired || booking.isNoShow) {
      return false;
    }
    if (booking.isPending && !booking.hasPaidPayment) {
      final expiry = booking.holdExpiresAt;
      if (expiry != null && !expiry.toLocal().isAfter(now ?? DateTime.now())) {
        return false;
      }
    }
    return true;
  }

  static bool bookingTouchesDay(
    HostBookingModel booking,
    DateTime day, {
    DateTime? now,
  }) {
    if (!isCalendarVisibleBooking(booking, now: now)) return false;
    final target = DateTime(day.year, day.month, day.day);
    final inLocal = booking.checkIn.toLocal();
    final outLocal = booking.checkOut.toLocal();
    final inDay = DateTime(inLocal.year, inLocal.month, inLocal.day);
    final outDay = DateTime(outLocal.year, outLocal.month, outLocal.day);
    return !target.isBefore(inDay) && !target.isAfter(outDay);
  }

  static int _bookingPriority(HostBookingModel b) {
    if (b.isCheckedIn) return 0;
    if (b.isConfirmed) return 1;
    if (b.isPending && b.hasPaidPayment) return 2;
    if (b.isPending) return 3;
    if (b.isCompleted) return 4;
    return 5;
  }

  _HostDayCellInfo _summarizeDay(DateTime day, DateTime effectiveNow) {
    final target = DateTime(day.year, day.month, day.day);
    final touching = <HostBookingModel>[];
    final activeStays = <HostBookingModel>[];
    final checkOuts = <HostBookingModel>[];
    double nightlyAmountSum = 0;

    for (final booking in bookings) {
      if (!bookingTouchesDay(booking, target, now: effectiveNow)) continue;
      touching.add(booking);

      final inLocal = booking.checkIn.toLocal();
      final outLocal = booking.checkOut.toLocal();
      final inDay = DateTime(inLocal.year, inLocal.month, inLocal.day);
      final outDay = DateTime(outLocal.year, outLocal.month, outLocal.day);

      final isCheckOutOnly =
          target.isAtSameMomentAs(outDay) && outDay.isAfter(inDay);
      if (isCheckOutOnly) {
        checkOuts.add(booking);
      } else {
        activeStays.add(booking);
        if (booking.displayAmount > 0) {
          nightlyAmountSum += booking.displayAmount / booking.nights;
        }
      }
    }

    activeStays.sort(
      (a, b) => _bookingPriority(a).compareTo(_bookingPriority(b)) != 0
          ? _bookingPriority(a).compareTo(_bookingPriority(b))
          : a.id.compareTo(b.id),
    );
    checkOuts.sort((a, b) => a.id.compareTo(b.id));

    return _HostDayCellInfo(
      touching: touching,
      activeStays: activeStays,
      checkOuts: checkOuts,
      dayAmount: nightlyAmountSum,
    );
  }

  @override
  Widget build(BuildContext context) {
    final monthStart = DateTime(focusedMonth.year, focusedMonth.month, 1);
    final daysInMonth = DateTime(
      focusedMonth.year,
      focusedMonth.month + 1,
      0,
    ).day;
    final leadingEmpty = monthStart.weekday - 1; // Monday = 0 .. Sunday = 6
    final totalCells = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;
    final rowCount = totalCells ~/ 7;
    final effectiveNow = nowOverride ?? DateTime.now();
    final today = DateTime(
      effectiveNow.year,
      effectiveNow.month,
      effectiveNow.day,
    );

    final dayInfos = <int, _HostDayCellInfo>{
      for (var d = 1; d <= daysInMonth; d++)
        d: _summarizeDay(
          DateTime(focusedMonth.year, focusedMonth.month, d),
          effectiveNow,
        ),
    };

    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final cellHeight = 70 * textScale.clamp(1.0, 1.35);

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
      decoration: BoxDecoration(
        color: HostColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HostColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Wrap(
              spacing: 12,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: const [
                _LegendDot(color: HostColors.brand, label: 'Đã đặt'),
                _LegendDot(color: Color(0xFF00695C), label: 'Đang lưu trú'),
                _LegendDot(
                  color: HostColors.warning,
                  label: 'Giữ chỗ / Chờ TT',
                ),
                _LegendDot(color: Color(0xFF64748B), label: 'Hoàn thành'),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: _weekdayLabels
                .map(
                  (label) => Expanded(
                    child: Center(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: label == 'CN'
                              ? HostColors.brand
                              : HostColors.inkSecondary,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 6),
          for (var row = 0; row < rowCount; row++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2.5),
              child: Row(
                children: List.generate(7, (col) {
                  final index = row * 7 + col;
                  final dayNumber = index - leadingEmpty + 1;
                  if (dayNumber < 1 || dayNumber > daysInMonth) {
                    return Expanded(child: SizedBox(height: cellHeight));
                  }

                  final day = DateTime(
                    focusedMonth.year,
                    focusedMonth.month,
                    dayNumber,
                  );
                  final info = dayInfos[dayNumber]!;
                  final primaryStay = info.primaryStay;
                  final prevInfo = (col > 0 && dayNumber > 1)
                      ? dayInfos[dayNumber - 1]
                      : null;
                  final nextInfo = (col < 6 && dayNumber < daysInMonth)
                      ? dayInfos[dayNumber + 1]
                      : null;

                  // Nối dải màu liên tục CHỈ KHI cùng một booking (cùng id) chiếm đêm lưu trú kề nhau.
                  final connectLeft =
                      primaryStay != null &&
                      prevInfo?.primaryStay?.id == primaryStay.id;
                  final connectRight =
                      primaryStay != null &&
                      nextInfo?.primaryStay?.id == primaryStay.id;

                  // Hiện Avatar khách (18-20px) ở ngày bắt đầu booking (hoặc đầu hàng tuần/tháng nếu vắt ngang),
                  // và hiện ở ô trả phòng chỉ khi ô đó chỉ có checkout mà không có stay mới.
                  final showAvatar =
                      (primaryStay != null && !connectLeft) ||
                      (primaryStay == null && info.checkOuts.isNotEmpty);

                  return Expanded(
                    child: _HostCalendarDayCell(
                      day: day,
                      height: cellHeight,
                      info: info,
                      isToday: isSameDay(day, today),
                      isPast: day.isBefore(today),
                      isSelected:
                          selectedDay != null && isSameDay(day, selectedDay!),
                      connectLeft: connectLeft,
                      connectRight: connectRight,
                      showAvatar: showAvatar,
                      onTap: () => onSelectDay(day),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}

class _HostCalendarDayCell extends StatelessWidget {
  const _HostCalendarDayCell({
    required this.day,
    required this.height,
    required this.info,
    required this.isToday,
    required this.isPast,
    required this.isSelected,
    required this.connectLeft,
    required this.connectRight,
    required this.showAvatar,
    required this.onTap,
  });

  final DateTime day;
  final double height;
  final _HostDayCellInfo info;
  final bool isToday;
  final bool isPast;
  final bool isSelected;
  final bool connectLeft;
  final bool connectRight;
  final bool showAvatar;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primaryBooking = info.primaryBooking;
    final primaryStay = info.primaryStay;
    final hasStay = primaryStay != null;
    final hasCheckOutOnly = !hasStay && info.checkOuts.isNotEmpty;

    Color cellBg = isPast
        ? HostColors.neutralTint.withValues(alpha: 0.7)
        : HostColors.surface;
    Color borderColor = isPast ? Colors.transparent : HostColors.border;
    Color numberColor = isPast
        ? const Color(0xFF9E9E9E)
        : HostColors.inkPrimary;
    Color tagColor = HostColors.inkSecondary;
    bool showInStayDot = false;

    if (hasStay) {
      if (primaryStay.isCheckedIn) {
        cellBg = HostColors.brandTint;
        borderColor = HostColors.brandSoft;
        numberColor = HostColors.brand;
        tagColor = const Color(0xFF00695C);
        showInStayDot = true;
      } else if (primaryStay.isConfirmed ||
          (primaryStay.isPending && primaryStay.hasPaidPayment)) {
        cellBg = HostColors.brandTint;
        borderColor = HostColors.brandSoft;
        numberColor = HostColors.brand;
        tagColor = HostColors.brand;
      } else if (primaryStay.isPending) {
        cellBg = HostColors.warningTint;
        borderColor = HostColors.warning.withValues(alpha: 0.5);
        numberColor = const Color(0xFF9A5B00);
        tagColor = const Color(0xFF9A5B00);
      } else if (primaryStay.isCompleted) {
        cellBg = const Color(0xFFF1F5F9);
        borderColor = const Color(0xFFCBD5E1);
        numberColor = const Color(0xFF475569);
        tagColor = const Color(0xFF475569);
      }
    } else if (hasCheckOutOnly) {
      cellBg = HostColors.neutralTint;
      borderColor = HostColors.border;
      numberColor = HostColors.inkPrimary;
      tagColor = HostColors.inkSecondary;
    }

    if (isSelected) {
      borderColor = HostColors.brand;
      if (!hasStay && !hasCheckOutOnly) {
        cellBg = HostColors.brandTint;
      }
    } else if (isToday && !hasStay) {
      borderColor = HostColors.brandSoft;
      numberColor = HostColors.brand;
    }

    String? bottomTag;
    if (info.dayAmount > 0) {
      bottomTag = formatCompactVnd(info.dayAmount);
    } else if (info.checkOuts.isNotEmpty) {
      final outLocal = info.checkOuts.first.checkOut.toLocal();
      final hh = outLocal.hour.toString().padLeft(2, '0');
      final mm = outLocal.minute.toString().padLeft(2, '0');
      bottomTag = 'Trả $hh:$mm';
    }

    const radius = Radius.circular(10);
    final borderRadius = BorderRadius.horizontal(
      left: connectLeft ? Radius.zero : radius,
      right: connectRight ? Radius.zero : radius,
    );
    final margin = EdgeInsets.only(
      left: connectLeft ? 0 : 1.5,
      right: connectRight ? 0 : 1.5,
    );
    final side = BorderSide(color: borderColor, width: isSelected ? 1.7 : 1);
    final border = Border(
      top: side,
      bottom: side,
      left: (connectLeft && !isSelected) ? BorderSide.none : side,
      right: (connectRight && !isSelected) ? BorderSide.none : side,
    );

    final dayKey = ValueKey(
      'host_cal_${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}',
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: dayKey,
        onTap: onTap,
        borderRadius: borderRadius,
        child: Container(
          height: height,
          margin: margin,
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          decoration: BoxDecoration(
            color: cellBg,
            borderRadius: borderRadius,
            border: border,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _DayNumberRow(
                day: day,
                isBold: isSelected || isToday || hasStay,
                color: isSelected ? HostColors.brand : numberColor,
                showInStayDot: showInStayDot,
              ),
              _DayCellIndicator(
                primaryBooking: primaryBooking,
                primaryStay: primaryStay,
                extraCount: info.touching.length - 1,
                showAvatar: showAvatar,
                connectLeft: connectLeft,
              ),
              _DayCellBottomTag(text: bottomTag, color: tagColor),
            ],
          ),
        ),
      ),
    );
  }
}

class _HostDayCellInfo {
  const _HostDayCellInfo({
    required this.touching,
    required this.activeStays,
    required this.checkOuts,
    required this.dayAmount,
  });

  final List<HostBookingModel> touching;
  final List<HostBookingModel> activeStays;
  final List<HostBookingModel> checkOuts;
  final double dayAmount;

  HostBookingModel? get primaryStay =>
      activeStays.isNotEmpty ? activeStays.first : null;

  HostBookingModel? get primaryBooking {
    if (activeStays.isNotEmpty) return activeStays.first;
    if (checkOuts.isNotEmpty) return checkOuts.first;
    return null;
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: HostColors.inkSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _DayNumberRow extends StatelessWidget {
  const _DayNumberRow({
    required this.day,
    required this.isBold,
    required this.color,
    required this.showInStayDot,
  });

  final DateTime day;
  final bool isBold;
  final Color color;
  final bool showInStayDot;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '${day.day}',
          maxLines: 1,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (showInStayDot) ...[
          const SizedBox(width: 2.5),
          Container(
            width: 5,
            height: 5,
            decoration: const BoxDecoration(
              color: Color(0xFF00695C),
              shape: BoxShape.circle,
            ),
          ),
        ],
      ],
    );
  }
}

/// Phần giữa ô ngày: avatar khách, số đơn chồng, vạch nối lưu trú hoặc khoảng trống.
class _DayCellIndicator extends StatelessWidget {
  const _DayCellIndicator({
    required this.primaryBooking,
    required this.primaryStay,
    required this.extraCount,
    required this.showAvatar,
    required this.connectLeft,
  });

  final HostBookingModel? primaryBooking;
  final HostBookingModel? primaryStay;
  final int extraCount;
  final bool showAvatar;
  final bool connectLeft;

  @override
  Widget build(BuildContext context) {
    final primaryBooking = this.primaryBooking;
    final primaryStay = this.primaryStay;
    final primaryGuestName =
        primaryBooking?.bookerName?.trim().isNotEmpty == true
        ? primaryBooking!.bookerName!
        : (primaryBooking?.guest?.name.trim().isNotEmpty == true
              ? primaryBooking!.guest!.name
              : (primaryBooking != null ? 'Khách' : ''));

    if (primaryBooking != null && showAvatar) {
      return Stack(
        clipBehavior: Clip.none,
        children: [
          HostGuestAvatar(
            name: primaryGuestName,
            avatarUrl: primaryBooking.guest?.avatar,
            size: 20,
          ),
          if (extraCount > 0)
            Positioned(
              right: -7,
              top: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 3.5,
                  vertical: 0.5,
                ),
                decoration: BoxDecoration(
                  color: HostColors.brand,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '+$extraCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      );
    }
    if (primaryBooking != null && extraCount > 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
        decoration: BoxDecoration(
          color: HostColors.brand,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          '+$extraCount',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }
    if (primaryStay != null && connectLeft) {
      return Container(
        height: 3,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: primaryStay.isPending && !primaryStay.hasPaidPayment
              ? HostColors.warning.withValues(alpha: 0.55)
              : primaryStay.isCompleted
              ? const Color(0xFF94A3B8)
              : HostColors.brandSoft,
          borderRadius: BorderRadius.circular(2),
        ),
      );
    }
    return const SizedBox(height: 20);
  }
}

class _DayCellBottomTag extends StatelessWidget {
  const _DayCellBottomTag({required this.text, required this.color});

  final String? text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = this.text;
    if (text == null) return const SizedBox(height: 13);
    return SizedBox(
      height: 13,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );
  }
}
