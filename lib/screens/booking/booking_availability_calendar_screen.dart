import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

Future<DateTimeRange?> openBookingAvailabilityCalendar(
  BuildContext context, {
  required String roomTitle,
  String? roomTypeName,
  int? totalRooms,
  List<RoomTypeOccupancySegment> occupancySegments = const [],
  DateTime? initialCheckIn,
  DateTime? initialCheckOut,
  TimeOfDay checkInTime = BookingProvider.defaultCheckInTime,
  TimeOfDay checkOutTime = BookingProvider.defaultCheckOutTime,
  List<BookingUnavailableRange> unavailableRanges = const [],
  bool isLoading = false,
  String? errorMessage,
  Future<List<BookingUnavailableRange>> Function()? onRefreshAvailability,
  bool listenToBookingProvider = false,
  DateTime? nowOverride,
  String title = 'Chọn ngày nhận và trả phòng',
}) {
  return Navigator.of(context, rootNavigator: true).push<DateTimeRange>(
    MaterialPageRoute<DateTimeRange>(
      builder: (_) => BookingAvailabilityCalendarScreen(
        roomTitle: roomTitle,
        roomTypeName: roomTypeName,
        totalRooms: totalRooms,
        occupancySegments: occupancySegments,
        initialCheckIn: initialCheckIn,
        initialCheckOut: initialCheckOut,
        checkInTime: checkInTime,
        checkOutTime: checkOutTime,
        unavailableRanges: unavailableRanges,
        isLoading: isLoading,
        errorMessage: errorMessage,
        onRefreshAvailability: onRefreshAvailability,
        listenToBookingProvider: listenToBookingProvider,
        nowOverride: nowOverride,
        title: title,
      ),
    ),
  );
}

enum _NoticeTone { info, warning, error }

class _CalendarNotice {
  const _CalendarNotice({
    required this.tone,
    required this.title,
    required this.message,
  });

  final _NoticeTone tone;
  final String title;
  final String message;
}

class _PartialDayOccupancy {
  const _PartialDayOccupancy({
    required this.totalRooms,
    required this.bookedRooms,
    required this.holdingRooms,
    required this.occupiedRooms,
    required this.remainingRooms,
    this.holdExpiresAt,
  });

  final int totalRooms;
  final int bookedRooms;
  final int holdingRooms;
  final int occupiedRooms;
  final int remainingRooms;
  final DateTime? holdExpiresAt;
}

class BookingAvailabilityCalendarScreen extends StatefulWidget {
  const BookingAvailabilityCalendarScreen({
    super.key,
    required this.roomTitle,
    this.roomTypeName,
    this.totalRooms,
    this.occupancySegments = const [],
    this.initialCheckIn,
    this.initialCheckOut,
    this.checkInTime = BookingProvider.defaultCheckInTime,
    this.checkOutTime = BookingProvider.defaultCheckOutTime,
    this.unavailableRanges = const [],
    this.isLoading = false,
    this.errorMessage,
    this.onRefreshAvailability,
    this.listenToBookingProvider = false,
    this.nowOverride,
    this.title = 'Chọn ngày nhận và trả phòng',
  });

  final String roomTitle;
  final String? roomTypeName;
  final int? totalRooms;
  final List<RoomTypeOccupancySegment> occupancySegments;
  final DateTime? initialCheckIn;
  final DateTime? initialCheckOut;
  final TimeOfDay checkInTime;
  final TimeOfDay checkOutTime;
  final List<BookingUnavailableRange> unavailableRanges;
  final bool isLoading;
  final String? errorMessage;
  final Future<List<BookingUnavailableRange>> Function()? onRefreshAvailability;
  final bool listenToBookingProvider;
  final DateTime? nowOverride;
  final String title;

  @override
  State<BookingAvailabilityCalendarScreen> createState() =>
      _BookingAvailabilityCalendarScreenState();
}

class _BookingAvailabilityCalendarScreenState
    extends State<BookingAvailabilityCalendarScreen> {
  static const int _maxAheadMonths = 12;
  static const int _visibleMonthsWindow = 3;
  static const List<String> _weekdayHeaders = [
    'T2',
    'T3',
    'T4',
    'T5',
    'T6',
    'T7',
    'CN',
  ];

  late final DateTime _now;
  late final DateTime _today;
  late final DateTime _minMonth;
  late final DateTime _maxMonth;
  late DateTime _focusedMonth;

  DateTime? _startDate;
  DateTime? _endDate;
  _CalendarNotice? _notice;

  late List<BookingUnavailableRange> _localRanges;
  late bool _localLoading;
  String? _localError;

  @override
  void initState() {
    super.initState();
    _now = widget.nowOverride ?? DateTime.now();
    _today = DateUtils.dateOnly(_now);
    _minMonth = DateTime(_today.year, _today.month, 1);
    _maxMonth = DateTime(_today.year, _today.month + _maxAheadMonths, 1);
    _localRanges = widget.unavailableRanges;
    _localLoading = widget.isLoading;
    _localError = widget.errorMessage;

    final safeInitial = buildSafeInitialDateRangeForRanges(
      currentCheckIn: widget.initialCheckIn,
      currentCheckOut: widget.initialCheckOut,
      firstDate: _today,
      lastDate: _today.add(const Duration(days: 365)),
      unavailableRanges: widget.unavailableRanges,
      checkInTime: widget.checkInTime,
      checkOutTime: widget.checkOutTime,
      now: _now,
    );

    if (safeInitial != null) {
      _startDate = DateUtils.dateOnly(safeInitial.start);
      _endDate = DateUtils.dateOnly(safeInitial.end);
      _focusedMonth = DateTime(_startDate!.year, _startDate!.month, 1);
    } else {
      _focusedMonth = _minMonth;
    }
  }

  DateTime get _currentNow => widget.nowOverride ?? DateTime.now();

  List<BookingUnavailableRange> _resolveRanges(BuildContext context) {
    final source = widget.listenToBookingProvider
        ? (Provider.of<BookingProvider?>(context)?.unavailableRanges ??
              _localRanges)
        : _localRanges;
    final now = _currentNow;
    return source.where((r) => r.isActiveAt(now)).toList(growable: false);
  }

  int? _resolveTotalRooms(BuildContext context) {
    if (widget.listenToBookingProvider) {
      final provider = Provider.of<BookingProvider?>(context);
      if (provider != null && provider.isHotelRoom) {
        return provider.selectedRoomTypeTotalRooms ?? widget.totalRooms;
      }
    }
    return widget.totalRooms;
  }

  List<RoomTypeOccupancySegment> _resolveOccupancySegments(
    BuildContext context,
  ) {
    final now = _currentNow;
    final source = widget.listenToBookingProvider
        ? (Provider.of<BookingProvider?>(
                context,
              )?.activeOccupancySegmentsForSelectedRoomType(now) ??
              widget.occupancySegments)
        : widget.occupancySegments;
    return source.where((s) => s.isActiveAt(now)).toList(growable: false);
  }

  _PartialDayOccupancy? _findPartialOccupancyForDay(
    List<RoomTypeOccupancySegment> segments,
    int? totalRooms,
    DateTime day,
  ) {
    if (totalRooms == null || totalRooms <= 1 || segments.isEmpty) return null;
    final now = _currentNow;
    var maxOccupied = 0;
    var maxBooked = 0;
    var maxHolding = 0;
    DateTime? earliestExpiry;

    for (final segment in segments) {
      if (!segment.occupiesStayNight(day)) continue;
      final holding = segment.effectiveHoldingRooms(now);
      final occupied = segment.bookedRooms + holding;
      if (occupied <= 0) continue;
      if (occupied > maxOccupied) maxOccupied = occupied;
      if (segment.bookedRooms > maxBooked) maxBooked = segment.bookedRooms;
      if (holding > maxHolding) maxHolding = holding;
      if (holding > 0 && segment.holdExpiresAt != null) {
        final expiry = segment.holdExpiresAt!;
        if (earliestExpiry == null || expiry.isBefore(earliestExpiry)) {
          earliestExpiry = expiry;
        }
      }
    }

    if (maxOccupied <= 0) return null;
    // Đang có người giữ chỗ chờ thanh toán thì ngày đó bị khóa với người khác (không còn phòng).
    final remaining = maxHolding > 0
        ? 0
        : (totalRooms - maxOccupied).clamp(0, totalRooms);
    if (remaining <= 0) return null;

    return _PartialDayOccupancy(
      totalRooms: totalRooms,
      bookedRooms: maxBooked,
      holdingRooms: maxHolding,
      occupiedRooms: maxOccupied,
      remainingRooms: remaining,
      holdExpiresAt: maxHolding > 0 ? earliestExpiry : null,
    );
  }

  _CalendarNotice _buildPartialOccupancyNotice(
    DateTime day,
    _PartialDayOccupancy partial,
  ) {
    final dayText = formatViDate(day);
    final expiryClock = partial.holdExpiresAt != null
        ? ' (dự kiến giải phóng lúc ${formatViTime(partial.holdExpiresAt!)} nếu chưa thanh toán)'
        : '';

    if (partial.holdingRooms > 0 && partial.bookedRooms > 0) {
      return _CalendarNotice(
        tone: _NoticeTone.warning,
        title:
            'Ngày $dayText còn ${partial.remainingRooms}/${partial.totalRooms} phòng trống',
        message:
            'Hiện có ${partial.bookedRooms} phòng đã đặt và ${partial.holdingRooms} phòng đang giữ tạm chờ thanh toán$expiryClock. Bạn vẫn có thể chọn đặt tối đa ${partial.remainingRooms} phòng còn lại.',
      );
    }
    if (partial.holdingRooms > 0) {
      return _CalendarNotice(
        tone: _NoticeTone.warning,
        title:
            'Ngày $dayText còn ${partial.remainingRooms}/${partial.totalRooms} phòng trống',
        message:
            'Hiện đang có ${partial.holdingRooms} phòng được giữ tạm chờ thanh toán$expiryClock. Bạn vẫn có thể chọn đặt tối đa ${partial.remainingRooms} phòng còn lại.',
      );
    }
    return _CalendarNotice(
      tone: _NoticeTone.info,
      title:
          'Ngày $dayText còn ${partial.remainingRooms}/${partial.totalRooms} phòng trống',
      message:
          'Đã có ${partial.bookedRooms} phòng được đặt. Bạn vẫn có thể chọn đặt tối đa ${partial.remainingRooms} phòng còn lại.',
    );
  }

  ({DateTime day, _PartialDayOccupancy partial})? _findTightestPartialInSpan(
    List<RoomTypeOccupancySegment> segments,
    int? totalRooms,
    DateTime startDay,
    DateTime endDay,
  ) {
    if (totalRooms == null || totalRooms <= 1 || segments.isEmpty) return null;
    ({DateTime day, _PartialDayOccupancy partial})? best;
    var cursor = startDay;
    while (cursor.isBefore(endDay)) {
      final partial = _findPartialOccupancyForDay(segments, totalRooms, cursor);
      if (partial != null) {
        if (best == null ||
            partial.remainingRooms < best.partial.remainingRooms ||
            (partial.remainingRooms == best.partial.remainingRooms &&
                partial.holdingRooms > best.partial.holdingRooms)) {
          best = (day: cursor, partial: partial);
        }
      }
      cursor = cursor.add(const Duration(days: 1));
    }
    return best;
  }

  bool _resolveLoading(BuildContext context) {
    if (widget.listenToBookingProvider) {
      final provider = Provider.of<BookingProvider?>(context);
      if (provider != null) {
        return provider.isLoadingAvailability || _localLoading;
      }
    }
    return _localLoading;
  }

  String? _resolveError(BuildContext context) {
    if (widget.listenToBookingProvider) {
      final provider = Provider.of<BookingProvider?>(context);
      if (provider != null && provider.availabilityErrorMessage != null) {
        return provider.availabilityErrorMessage;
      }
    }
    return _localError;
  }

  bool get _canGoPrevMonth => _focusedMonth.isAfter(_minMonth);
  bool get _canGoNextMonth => _focusedMonth.isBefore(_maxMonth);

  int get _nightsCount {
    if (_startDate == null || _endDate == null) return 0;
    final diff = _endDate!.difference(_startDate!).inDays;
    return diff > 0 ? diff : 0;
  }

  bool _canConfirmWith(List<BookingUnavailableRange> ranges) {
    if (_startDate == null || _endDate == null) return false;
    if (!_endDate!.isAfter(_startDate!)) return false;
    if (_startDate!.isBefore(_today)) return false;
    return _findOverlap(ranges, _startDate!, _endDate!) == null;
  }

  DateTime _withCheckInTime(DateTime day) => DateTime(
    day.year,
    day.month,
    day.day,
    widget.checkInTime.hour,
    widget.checkInTime.minute,
  );

  DateTime _withCheckOutTime(DateTime day) => DateTime(
    day.year,
    day.month,
    day.day,
    widget.checkOutTime.hour,
    widget.checkOutTime.minute,
  );

  BookingUnavailableRange? _findOverlap(
    List<BookingUnavailableRange> ranges,
    DateTime startDay,
    DateTime endDay,
  ) {
    final start = _withCheckInTime(startDay);
    final end = _withCheckOutTime(endDay);
    for (final range in ranges) {
      if (range.overlapsRange(start, end)) return range;
    }
    return null;
  }

  ({int index, BookingUnavailableRange range})? _findOccupierForDay(
    List<BookingUnavailableRange> ranges,
    DateTime day,
  ) {
    ({int index, BookingUnavailableRange range})? holdMatch;
    for (var i = 0; i < ranges.length; i++) {
      final range = ranges[i];
      if (!range.occupiesStayNight(day)) continue;
      if (range.isBooked) return (index: i, range: range);
      holdMatch ??= (index: i, range: range);
    }
    return holdMatch;
  }

  String _formatTimeOfDay(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _refreshAvailability() async {
    if (widget.onRefreshAvailability != null) {
      setState(() {
        _localLoading = true;
        _localError = null;
      });
      try {
        final next = await widget.onRefreshAvailability!();
        if (!mounted) return;
        setState(() {
          _localRanges = next;
          _localLoading = false;
          _localError = null;
        });
      } catch (err) {
        if (!mounted) return;
        setState(() {
          _localLoading = false;
          _localError = err.toString().trim().isNotEmpty
              ? err.toString()
              : 'Không thể tải lại lịch trống của phòng.';
        });
      }
      return;
    }

    if (widget.listenToBookingProvider) {
      final provider = Provider.of<BookingProvider?>(context, listen: false);
      final roomId = provider?.currentRoomId;
      if (provider != null && roomId != null && roomId > 0) {
        await provider.fetchRoomAvailability(roomId, forceRefresh: true);
      }
    }
  }

  void _shiftMonth(int delta) {
    final candidate = DateTime(
      _focusedMonth.year,
      _focusedMonth.month + delta,
      1,
    );
    if (candidate.isBefore(_minMonth) || candidate.isAfter(_maxMonth)) return;
    setState(() => _focusedMonth = candidate);
  }

  void _jumpToToday() {
    setState(() => _focusedMonth = _minMonth);
  }

  void _clearSelection() {
    setState(() {
      _startDate = null;
      _endDate = null;
      _notice = null;
    });
  }

  void _showBlockedDayReason(DateTime day, BookingUnavailableRange range) {
    final dayText = formatViDate(day);
    final rangeInText =
        '${formatViDate(range.checkIn)} ${formatViTime(range.checkIn)}';
    final rangeOutText =
        '${formatViDate(range.checkOut)} ${formatViTime(range.checkOut)}';
    final nextCheckInDay = formatViDate(range.checkOutDateOnly);
    final checkInClock = _formatTimeOfDay(widget.checkInTime);

    if (range.isHolding) {
      final expiryClock = range.holdExpiresAt != null
          ? ' (dự kiến giải phóng lúc ${formatViTime(range.holdExpiresAt!)} nếu chưa thanh toán)'
          : '';
      setState(() {
        _notice = _CalendarNotice(
          tone: _NoticeTone.warning,
          title: 'Ngày $dayText đang được giữ phòng tạm thời',
          message:
              'Đang có giao dịch chờ thanh toán từ $rangeInText đến $rangeOutText$expiryClock. Vui lòng chọn ngày khác hoặc tải lại lịch sau ít phút.',
        );
      });
    } else {
      setState(() {
        _notice = _CalendarNotice(
          tone: _NoticeTone.info,
          title: 'Ngày $dayText đã có khách đặt',
          message:
              'Phòng không khả dụng từ $rangeInText đến $rangeOutText. Gợi ý: bạn có thể chọn nhận phòng từ $nextCheckInDay lúc $checkInClock.',
        );
      });
    }
  }

  void _onDayTapped(
    DateTime day,
    List<BookingUnavailableRange> ranges,
    List<RoomTypeOccupancySegment> occupancySegments,
    int? totalRooms,
  ) {
    final normalized = DateUtils.dateOnly(day);
    if (normalized.isBefore(_today)) return;

    final now = _currentNow;
    final occupier = _findOccupierForDay(ranges, normalized);

    if (_startDate == null || _endDate != null) {
      final canStartHere = canSelectCalendarDayForRanges(
        day: normalized,
        selectedStartDay: null,
        selectedEndDay: null,
        unavailableRanges: ranges,
        checkInTime: widget.checkInTime,
        checkOutTime: widget.checkOutTime,
        now: now,
      );

      if (!canStartHere) {
        if (occupier != null) {
          _showBlockedDayReason(normalized, occupier.range);
        } else {
          // Bị chặn do giờ nhận phòng quá sát với giờ trả phòng của booking giao ca
          final checkOuts = ranges
              .where((r) => r.isCheckOutDay(normalized))
              .toList(growable: false);
          if (checkOuts.isNotEmpty) {
            final blocking = checkOuts.first;
            setState(() {
              _notice = _CalendarNotice(
                tone: _NoticeTone.warning,
                title: 'Giờ nhận phòng giao ca chưa phù hợp',
                message:
                    'Khách trước trả phòng vào ${formatViTime(blocking.checkOut)} ngày ${formatViDate(normalized)}. Vui lòng chỉnh giờ nhận phòng sau ${formatViTime(blocking.checkOut)} hoặc chọn ngày khác.',
              );
            });
          }
        }
        return;
      }

      final partial = _findPartialOccupancyForDay(
        occupancySegments,
        totalRooms,
        normalized,
      );
      setState(() {
        _startDate = normalized;
        _endDate = null;
        _notice = partial != null
            ? _buildPartialOccupancyNotice(normalized, partial)
            : null;
      });
      return;
    }

    if (normalized.isAtSameMomentAs(_startDate!)) {
      setState(() {
        _notice = const _CalendarNotice(
          tone: _NoticeTone.warning,
          title: 'Cần lưu trú tối thiểu 1 đêm',
          message:
              'Ngày trả phòng phải sau ngày nhận phòng ít nhất 1 đêm. Vui lòng chọn ngày tiếp theo.',
        );
      });
      return;
    }

    if (normalized.isBefore(_startDate!)) {
      final canStartEarlier = canSelectCalendarDayForRanges(
        day: normalized,
        selectedStartDay: null,
        selectedEndDay: null,
        unavailableRanges: ranges,
        checkInTime: widget.checkInTime,
        checkOutTime: widget.checkOutTime,
        now: now,
      );
      if (!canStartEarlier) {
        if (occupier != null) {
          _showBlockedDayReason(normalized, occupier.range);
        }
        return;
      }
      final partial = _findPartialOccupancyForDay(
        occupancySegments,
        totalRooms,
        normalized,
      );
      setState(() {
        _startDate = normalized;
        _endDate = null;
        _notice = partial != null
            ? _buildPartialOccupancyNotice(normalized, partial)
            : null;
      });
      return;
    }

    final overlap = _findOverlap(ranges, _startDate!, normalized);
    if (overlap != null) {
      final kindLabel = overlap.isHolding
          ? 'đang giữ phòng'
          : 'đã có khách đặt';
      final suggestCheckout = formatViDate(overlap.checkInDateOnly);
      final suggestAfter = formatViDate(overlap.checkOutDateOnly);
      final canCheckoutOnConflictStart =
          overlap.checkInDateOnly.isAfter(_startDate!) &&
          _findOverlap(ranges, _startDate!, overlap.checkInDateOnly) == null;
      final suggestion = canCheckoutOnConflictStart
          ? 'Gợi ý: bạn có thể trả phòng vào $suggestCheckout (${_formatTimeOfDay(widget.checkOutTime)}) hoặc chọn lịch mới từ $suggestAfter.'
          : 'Vui lòng chọn khoảng ngày khác từ $suggestAfter trở đi.';
      setState(() {
        _endDate = null;
        _notice = _CalendarNotice(
          tone: _NoticeTone.error,
          title: 'Khoảng ngày đã chọn bị trùng lịch',
          message:
              'Khoảng ${formatViDate(_startDate!)} – ${formatViDate(normalized)} trùng với lịch $kindLabel (${formatViDate(overlap.checkIn)} – ${formatViDate(overlap.checkOut)}). $suggestion',
        );
      });
      return;
    }

    final spanPartial = _findTightestPartialInSpan(
      occupancySegments,
      totalRooms,
      _startDate!,
      normalized,
    );
    setState(() {
      _endDate = normalized;
      _notice = spanPartial != null
          ? _buildPartialOccupancyNotice(spanPartial.day, spanPartial.partial)
          : null;
    });
  }

  void _confirm(List<BookingUnavailableRange> ranges) {
    if (!_canConfirmWith(ranges)) return;
    Navigator.of(
      context,
    ).pop(DateTimeRange(start: _startDate!, end: _endDate!));
  }

  List<DateTime> _buildVisibleMonths() {
    final months = <DateTime>[];
    for (var i = 0; i < _visibleMonthsWindow; i++) {
      final candidate = DateTime(
        _focusedMonth.year,
        _focusedMonth.month + i,
        1,
      );
      if (candidate.isAfter(_maxMonth)) break;
      months.add(candidate);
    }
    return months;
  }

  @override
  Widget build(BuildContext context) {
    final ranges = _resolveRanges(context);
    final totalRooms = _resolveTotalRooms(context);
    final occupancySegments = _resolveOccupancySegments(context);
    final isLoading = _resolveLoading(context);
    final errorMessage = _resolveError(context);
    final canConfirm = _canConfirmWith(ranges);
    final now = _currentNow;
    var peakPartialHoldingRooms = 0;
    if (totalRooms != null && totalRooms > 1) {
      for (final seg in occupancySegments) {
        final holding = seg.effectiveHoldingRooms(now);
        if (holding > peakPartialHoldingRooms) {
          peakPartialHoldingRooms = holding;
        }
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StaylyAppBar(
        title: widget.title,
        actions: [
          IconButton(
            tooltip: 'Tải lại lịch trống',
            onPressed: isLoading ? null : _refreshAvailability,
            icon: const Icon(Icons.refresh_rounded, size: 20),
          ),
          if (_startDate != null)
            TextButton(onPressed: _clearSelection, child: const Text('Xóa')),
        ],
      ),
      body: Column(
        children: [
          _SelectedRangeHeader(
            roomTitle: widget.roomTitle,
            roomTypeName: widget.roomTypeName,
            totalRooms: totalRooms,
            startDate: _startDate,
            endDate: _endDate,
            checkInTimeLabel: _formatTimeOfDay(widget.checkInTime),
            checkOutTimeLabel: _formatTimeOfDay(widget.checkOutTime),
            nightsCount: _nightsCount,
          ),
          _AvailabilityLegendStrip(
            bookedCount: ranges.where((r) => r.isBooked).length,
            holdingCount: ranges.where((r) => r.isHolding).length,
            partialHoldRooms: peakPartialHoldingRooms,
          ),
          if (isLoading)
            const LinearProgressIndicator(
              minHeight: 2.5,
              color: AppColors.primary,
              backgroundColor: AppColors.primaryTint,
            ),
          if (errorMessage != null)
            _AvailabilityErrorBanner(
              message: errorMessage,
              onRetry: _refreshAvailability,
            ),
          _MonthControlsBar(
            focusedMonth: _focusedMonth,
            canGoPrev: _canGoPrevMonth,
            canGoNext: _canGoNextMonth,
            onPrev: () => _shiftMonth(-1),
            onNext: () => _shiftMonth(1),
            onJumpToday: _focusedMonth.isAfter(_minMonth) ? _jumpToToday : null,
          ),
          _buildWeekdayHeader(),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: _buildMonthList(
              isLoading: isLoading,
              ranges: ranges,
              occupancySegments: occupancySegments,
              totalRooms: totalRooms,
            ),
          ),
          if (_notice != null)
            _NoticeBannerCard(
              notice: _notice!,
              onDismiss: () => setState(() => _notice = null),
            ),
          _AvailabilityFooter(
            startDate: _startDate,
            endDate: _endDate,
            nightsCount: _nightsCount,
            canConfirm: canConfirm,
            onConfirm: () => _confirm(ranges),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekdayHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: _weekdayHeaders
            .map(
              (label) => Expanded(
                child: Center(
                  child: Text(
                    label,
                    style: AppTypography.caption.copyWith(
                      fontWeight: FontWeight.w700,
                      color: label == 'CN'
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            )
            .toList(growable: false),
      ),
    );
  }

  Widget _buildMonthList({
    required bool isLoading,
    required List<BookingUnavailableRange> ranges,
    required List<RoomTypeOccupancySegment> occupancySegments,
    required int? totalRooms,
  }) {
    final visibleMonths = _buildVisibleMonths();
    return (isLoading && ranges.isEmpty && _startDate == null)
        ? const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: AppColors.primary),
                SizedBox(height: AppSpacing.sm),
                Text('Đang tải lịch khả dụng của phòng...'),
              ],
            ),
          )
        : ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xl,
            ),
            itemCount: visibleMonths.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.lg),
            itemBuilder: (_, idx) {
              final month = visibleMonths[idx];
              return _GuestAvailabilityMonthGrid(
                month: month,
                today: _today,
                now: _currentNow,
                startDate: _startDate,
                endDate: _endDate,
                checkInTime: widget.checkInTime,
                checkOutTime: widget.checkOutTime,
                ranges: ranges,
                findOccupier: (day) => _findOccupierForDay(ranges, day),
                findPartialOccupancy: (day) => _findPartialOccupancyForDay(
                  occupancySegments,
                  totalRooms,
                  day,
                ),
                onDayTapped: (day) =>
                    _onDayTapped(day, ranges, occupancySegments, totalRooms),
              );
            },
          );
  }
}

class _SelectedRangeHeader extends StatelessWidget {
  const _SelectedRangeHeader({
    required this.roomTitle,
    this.roomTypeName,
    this.totalRooms,
    required this.startDate,
    required this.endDate,
    required this.checkInTimeLabel,
    required this.checkOutTimeLabel,
    required this.nightsCount,
  });

  final String roomTitle;
  final String? roomTypeName;
  final int? totalRooms;
  final DateTime? startDate;
  final DateTime? endDate;
  final String checkInTimeLabel;
  final String checkOutTimeLabel;
  final int nightsCount;

  @override
  Widget build(BuildContext context) {
    final totalSuffix = (totalRooms != null && totalRooms! > 1)
        ? ' · Tổng $totalRooms phòng'
        : '';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (roomTypeName != null && roomTypeName!.trim().isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: AppColors.primaryTint,
                borderRadius: AppRadius.smAll,
                border: Border.all(color: AppColors.primarySoft),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.meeting_room_outlined,
                    size: 14,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Hạng phòng: $roomTypeName$totalSuffix',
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
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          Row(
            children: [
              Expanded(
                child: _RangeEndpointBox(
                  label: 'Nhận phòng ($checkInTimeLabel)',
                  value: startDate != null
                      ? formatViDate(startDate!)
                      : 'Chọn ngày',
                  isActive: startDate != null,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: nightsCount > 0
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
              ),
              Expanded(
                child: _RangeEndpointBox(
                  label: 'Trả phòng ($checkOutTimeLabel)',
                  value: endDate != null ? formatViDate(endDate!) : 'Chọn ngày',
                  isActive: endDate != null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RangeEndpointBox extends StatelessWidget {
  const _RangeEndpointBox({
    required this.label,
    required this.value,
    required this.isActive,
  });

  final String label;
  final String value;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: isActive ? AppColors.primaryTint : AppColors.surfaceSubtle,
        borderRadius: AppRadius.mdAll,
        border: Border.all(
          color: isActive ? AppColors.primary : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(fontSize: 11.5),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body.copyWith(
              fontWeight: FontWeight.w700,
              color: isActive ? AppColors.primary : AppColors.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _AvailabilityLegendStrip extends StatelessWidget {
  const _AvailabilityLegendStrip({
    required this.bookedCount,
    required this.holdingCount,
    this.partialHoldRooms = 0,
  });

  final int bookedCount;
  final int holdingCount;
  final int partialHoldRooms;

  @override
  Widget build(BuildContext context) {
    final holdingLabel = holdingCount > 0
        ? 'Đang giữ ($holdingCount)'
        : (partialHoldRooms > 0
              ? 'Đang giữ tạm ($partialHoldRooms phòng)'
              : 'Đang giữ');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs + 2,
      ),
      color: AppColors.surfaceSubtle,
      child: Wrap(
        spacing: 14,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const _LegendPillItem(
            dotColor: AppColors.success,
            label: 'Còn trống',
          ),
          _LegendPillItem(
            dotColor: AppColors.primary,
            label: bookedCount > 0 ? 'Đã đặt ($bookedCount)' : 'Đã đặt',
          ),
          _LegendPillItem(dotColor: AppColors.warning, label: holdingLabel),
          const _LegendPillItem(dotColor: Color(0xFFBDBDBD), label: 'Đã qua'),
        ],
      ),
    );
  }
}

class _LegendPillItem extends StatelessWidget {
  const _LegendPillItem({required this.dotColor, required this.label});

  final Color dotColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTypography.caption.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _AvailabilityErrorBanner extends StatelessWidget {
  const _AvailabilityErrorBanner({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      color: AppColors.errorTint,
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded, size: 16, color: AppColors.error),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: AppTypography.caption.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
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
}

class _MonthControlsBar extends StatelessWidget {
  const _MonthControlsBar({
    required this.focusedMonth,
    required this.canGoPrev,
    required this.canGoNext,
    required this.onPrev,
    required this.onNext,
    this.onJumpToday,
  });

  final DateTime focusedMonth;
  final bool canGoPrev;
  final bool canGoNext;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback? onJumpToday;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
        0,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Tháng trước',
            onPressed: canGoPrev ? onPrev : null,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    'Tháng ${focusedMonth.month} năm ${focusedMonth.year}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.cardTitle.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (onJumpToday != null) ...[
                  const SizedBox(width: 6),
                  TextButton(
                    onPressed: onJumpToday,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: Size.zero,
                    ),
                    child: const Text(
                      'Hôm nay',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Tháng sau',
            onPressed: canGoNext ? onNext : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _GuestAvailabilityMonthGrid extends StatelessWidget {
  const _GuestAvailabilityMonthGrid({
    required this.month,
    required this.today,
    required this.now,
    required this.startDate,
    required this.endDate,
    required this.checkInTime,
    required this.checkOutTime,
    required this.ranges,
    required this.findOccupier,
    required this.findPartialOccupancy,
    required this.onDayTapped,
  });

  final DateTime month;
  final DateTime today;
  final DateTime now;
  final DateTime? startDate;
  final DateTime? endDate;
  final TimeOfDay checkInTime;
  final TimeOfDay checkOutTime;
  final List<BookingUnavailableRange> ranges;
  final ({int index, BookingUnavailableRange range})? Function(DateTime day)
  findOccupier;
  final _PartialDayOccupancy? Function(DateTime day) findPartialOccupancy;
  final ValueChanged<DateTime> onDayTapped;

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
    final firstWeekdayOffset = DateTime(month.year, month.month, 1).weekday - 1;
    final totalCells = firstWeekdayOffset + daysInMonth;
    final rowCount = (totalCells / 7).ceil();
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final cellHeight = 58 * textScale.clamp(1.0, 1.3);

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
            child: Text(
              'Tháng ${month.month} năm ${month.year}',
              style: AppTypography.bodyLarge.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          for (var row = 0; row < rowCount; row++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2.5),
              child: Row(
                children: List.generate(7, (col) {
                  final cellIndex = row * 7 + col;
                  final dayNumber = cellIndex - firstWeekdayOffset + 1;
                  if (dayNumber < 1 || dayNumber > daysInMonth) {
                    return Expanded(child: SizedBox(height: cellHeight));
                  }

                  final date = DateTime(month.year, month.month, dayNumber);
                  final isPast = date.isBefore(today);
                  final isToday = date.isAtSameMomentAs(today);
                  final isStart =
                      startDate != null && date.isAtSameMomentAs(startDate!);
                  final isEnd =
                      endDate != null && date.isAtSameMomentAs(endDate!);
                  final isInSelectedRange =
                      startDate != null &&
                      endDate != null &&
                      date.isAfter(startDate!) &&
                      date.isBefore(endDate!);
                  final hasSelectedSpan = startDate != null && endDate != null;

                  final occupier = isPast ? null : findOccupier(date);
                  final prevDate = date.subtract(const Duration(days: 1));
                  final nextDate = date.add(const Duration(days: 1));
                  final prevOccupier =
                      (occupier != null &&
                          col > 0 &&
                          prevDate.month == month.month &&
                          !prevDate.isBefore(today))
                      ? findOccupier(prevDate)
                      : null;
                  final nextOccupier =
                      (occupier != null &&
                          col < 6 &&
                          nextDate.month == month.month)
                      ? findOccupier(nextDate)
                      : null;

                  final connectLeft =
                      occupier != null &&
                      prevOccupier != null &&
                      prevOccupier.index == occupier.index;
                  final connectRight =
                      occupier != null &&
                      nextOccupier != null &&
                      nextOccupier.index == occupier.index;

                  final isChangeoverCheckOutMorning =
                      !isPast &&
                      occupier == null &&
                      ranges.any((r) => r.isCheckOutDay(date));

                  final canUseAsChangeoverCheckout =
                      !isPast &&
                      occupier != null &&
                      startDate != null &&
                      endDate == null &&
                      date.isAfter(startDate!) &&
                      canSelectCalendarDayForRanges(
                        day: date,
                        selectedStartDay: startDate,
                        selectedEndDay: null,
                        unavailableRanges: ranges,
                        checkInTime: checkInTime,
                        checkOutTime: checkOutTime,
                        now: now,
                      );

                  final partialOccupancy = (!isPast && occupier == null)
                      ? findPartialOccupancy(date)
                      : null;

                  return Expanded(
                    child: _GuestAvailabilityDayCell(
                      date: date,
                      height: cellHeight,
                      isPast: isPast,
                      isToday: isToday,
                      isStart: isStart,
                      isEnd: isEnd,
                      isInSelectedRange: isInSelectedRange,
                      hasSelectedSpan: hasSelectedSpan,
                      occupier: occupier?.range,
                      partialOccupancy: partialOccupancy,
                      connectLeft: connectLeft,
                      connectRight: connectRight,
                      isChangeoverCheckOutMorning: isChangeoverCheckOutMorning,
                      canUseAsChangeoverCheckout: canUseAsChangeoverCheckout,
                      checkOutHourLabel:
                          '${checkOutTime.hour.toString().padLeft(2, '0')}h',
                      onTap: isPast ? null : () => onDayTapped(date),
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

class _GuestAvailabilityDayCell extends StatelessWidget {
  const _GuestAvailabilityDayCell({
    required this.date,
    required this.height,
    required this.isPast,
    required this.isToday,
    required this.isStart,
    required this.isEnd,
    required this.isInSelectedRange,
    required this.hasSelectedSpan,
    required this.occupier,
    this.partialOccupancy,
    required this.connectLeft,
    required this.connectRight,
    required this.isChangeoverCheckOutMorning,
    required this.canUseAsChangeoverCheckout,
    required this.checkOutHourLabel,
    required this.onTap,
  });

  final DateTime date;
  final double height;
  final bool isPast;
  final bool isToday;
  final bool isStart;
  final bool isEnd;
  final bool isInSelectedRange;
  final bool hasSelectedSpan;
  final BookingUnavailableRange? occupier;
  final _PartialDayOccupancy? partialOccupancy;
  final bool connectLeft;
  final bool connectRight;
  final bool isChangeoverCheckOutMorning;
  final bool canUseAsChangeoverCheckout;
  final String checkOutHourLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dayKey = ValueKey(
      'booking_cal_${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
    );
    final isEndpoint = isStart || isEnd;
    final isHolding = occupier?.isHolding == true;
    final isBooked = occupier?.isBooked == true;

    final (
      :bgColor,
      :borderColor,
      :numberColor,
      :badgeLabel,
      :badgeBg,
      :badgeText,
      :semanticState,
    ) = _resolveCellStyle(
      isEndpoint: isEndpoint,
      isBooked: isBooked,
      isHolding: isHolding,
    );

    // Dải màu liên tục cho khoảng đang chọn hoặc khoảng booking cùng 1 đơn (tách khe 2px giữa các đơn khác nhau).
    final bool joinLeft =
        (!isPast && isInSelectedRange) ||
        (hasSelectedSpan && isEnd) ||
        (!isEndpoint && !isInSelectedRange && connectLeft);
    final bool joinRight =
        (!isPast && isInSelectedRange) ||
        (hasSelectedSpan && isStart) ||
        (!isEndpoint && !isInSelectedRange && connectRight);

    const radius = Radius.circular(10);
    final borderRadius = BorderRadius.horizontal(
      left: joinLeft ? Radius.zero : radius,
      right: joinRight ? Radius.zero : radius,
    );

    final margin = EdgeInsets.only(
      left: joinLeft ? 0 : 1.5,
      right: joinRight ? 0 : 1.5,
    );

    final borderSide = BorderSide(
      color: borderColor,
      width:
          (isToday && !isPast && !isEndpoint && occupier == null) ||
              canUseAsChangeoverCheckout
          ? 1.4
          : 1,
    );

    final border = Border(
      top: borderSide,
      bottom: borderSide,
      left: joinLeft ? BorderSide.none : borderSide,
      right: joinRight ? BorderSide.none : borderSide,
    );

    return Semantics(
      button: !isPast,
      enabled: !isPast,
      selected: isEndpoint || isInSelectedRange,
      label: '${formatViDate(date)}, $semanticState',
      child: GestureDetector(
        key: dayKey,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: height,
          margin: margin,
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: borderRadius,
            border: border,
          ),
          child: Stack(
            children: [
              if (isChangeoverCheckOutMorning &&
                  !isEndpoint &&
                  !isInSelectedRange)
                Positioned(
                  left: 0,
                  top: 6,
                  bottom: 6,
                  child: Container(
                    width: 2.5,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Center(
                    child: Text(
                      '${date.day}',
                      maxLines: 1,
                      style: AppTypography.body.copyWith(
                        fontSize: 13,
                        fontWeight:
                            (isEndpoint ||
                                isInSelectedRange ||
                                isToday ||
                                isBooked ||
                                isHolding)
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: numberColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  _buildBadge(badgeLabel, badgeBg, badgeText),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Màu nền/viền/số, nhãn và mô tả trợ năng của ô theo trạng thái ngày (đã qua → đang chọn → đã đặt → giữ chỗ → còn một phần → trống).
  ({
    Color bgColor,
    Color borderColor,
    Color numberColor,
    String? badgeLabel,
    Color badgeBg,
    Color badgeText,
    String semanticState,
  })
  _resolveCellStyle({
    required bool isEndpoint,
    required bool isBooked,
    required bool isHolding,
  }) {
    if (isPast) {
      return (
        bgColor: AppColors.surfaceSubtle,
        borderColor: Colors.transparent,
        numberColor: const Color(0xFF9E9E9E),
        badgeLabel: null,
        badgeBg: Colors.transparent,
        badgeText: AppColors.textSecondary,
        semanticState: 'Ngày đã qua',
      );
    }
    if (isEndpoint) {
      return (
        bgColor: AppColors.primary,
        borderColor: AppColors.primary,
        numberColor: Colors.white,
        badgeLabel: isStart ? 'Nhận' : 'Trả',
        badgeBg: Colors.white.withValues(alpha: 0.22),
        badgeText: Colors.white,
        semanticState: isStart
            ? 'Ngày nhận phòng đang chọn'
            : 'Ngày trả phòng đang chọn',
      );
    }
    if (isInSelectedRange) {
      return (
        bgColor: AppColors.primaryTint,
        borderColor: AppColors.primarySoft,
        numberColor: AppColors.primary,
        badgeLabel: 'Chọn',
        badgeBg: AppColors.primarySoft.withValues(alpha: 0.35),
        badgeText: AppColors.primaryDark,
        semanticState: 'Trong khoảng ngày đang chọn',
      );
    }
    if (isBooked) {
      return (
        bgColor: AppColors.primaryTint,
        borderColor: canUseAsChangeoverCheckout
            ? AppColors.primary
            : AppColors.primarySoft,
        numberColor: AppColors.primary,
        badgeLabel: canUseAsChangeoverCheckout
            ? 'Trả $checkOutHourLabel'
            : 'Đã đặt',
        badgeBg: canUseAsChangeoverCheckout
            ? AppColors.primary.withValues(alpha: 0.14)
            : AppColors.primarySoft.withValues(alpha: 0.55),
        badgeText: AppColors.primaryDark,
        semanticState: canUseAsChangeoverCheckout
            ? 'Có thể chọn làm ngày trả phòng giao ca'
            : 'Đã đặt',
      );
    }
    if (isHolding) {
      return (
        bgColor: AppColors.warningTint,
        borderColor: canUseAsChangeoverCheckout
            ? AppColors.primary
            : AppColors.warning.withValues(alpha: 0.55),
        numberColor: const Color(0xFF9A5B00),
        badgeLabel: canUseAsChangeoverCheckout
            ? 'Trả $checkOutHourLabel'
            : 'Giữ chỗ',
        badgeBg: const Color(0xFFFFE0A3),
        badgeText: const Color(0xFF8A4B00),
        semanticState: canUseAsChangeoverCheckout
            ? 'Có thể chọn làm ngày trả phòng giao ca'
            : 'Đang giữ phòng tạm thời',
      );
    }
    final partial = partialOccupancy;
    if (partial != null) {
      final hasHold = partial.holdingRooms > 0;
      return (
        bgColor: hasHold ? const Color(0xFFFFFBF0) : AppColors.surface,
        borderColor: isToday
            ? AppColors.primary
            : (hasHold
                  ? AppColors.warning.withValues(alpha: 0.55)
                  : AppColors.primarySoft),
        numberColor: isToday
            ? AppColors.primary
            : (hasHold ? const Color(0xFF9A5B00) : AppColors.textPrimary),
        badgeLabel: 'Còn ${partial.remainingRooms}/${partial.totalRooms}',
        badgeBg: hasHold ? const Color(0xFFFFECC2) : AppColors.primaryTint,
        badgeText: hasHold ? const Color(0xFF8A4B00) : AppColors.primaryDark,
        semanticState: hasHold
            ? 'Còn ${partial.remainingRooms} trên ${partial.totalRooms} phòng trống, đang giữ tạm ${partial.holdingRooms} phòng'
            : 'Còn ${partial.remainingRooms} trên ${partial.totalRooms} phòng trống',
      );
    }
    return (
      bgColor: AppColors.surface,
      borderColor: isToday ? AppColors.primary : AppColors.border,
      numberColor: isToday ? AppColors.primary : AppColors.textPrimary,
      badgeLabel: 'Trống',
      badgeBg: AppColors.successTint,
      badgeText: AppColors.success,
      semanticState: isChangeoverCheckOutMorning
          ? 'Còn trống nhận phòng chiều (giao ca sáng)'
          : 'Còn trống',
    );
  }

  Widget _buildBadge(String? badgeLabel, Color badgeBg, Color badgeText) {
    if (badgeLabel == null) return const SizedBox(height: 14);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
      decoration: BoxDecoration(
        color: badgeBg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          badgeLabel,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            color: badgeText,
            height: 1.15,
          ),
        ),
      ),
    );
  }
}

class _NoticeBannerCard extends StatelessWidget {
  const _NoticeBannerCard({required this.notice, required this.onDismiss});

  final _CalendarNotice notice;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final (bg, border, accent, icon) = switch (notice.tone) {
      _NoticeTone.error => (
        AppColors.errorTint,
        AppColors.error.withValues(alpha: 0.35),
        AppColors.error,
        Icons.error_outline_rounded,
      ),
      _NoticeTone.warning => (
        AppColors.warningTint,
        AppColors.warning.withValues(alpha: 0.45),
        const Color(0xFF9A5B00),
        Icons.hourglass_top_rounded,
      ),
      _NoticeTone.info => (
        AppColors.primaryTint,
        AppColors.primarySoft,
        AppColors.primaryDark,
        Icons.event_busy_rounded,
      ),
    };

    return Container(
      key: const ValueKey('booking_cal_notice_banner'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: bg,
        border: Border(top: BorderSide(color: border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 18, color: accent),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notice.title,
                  style: AppTypography.body.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  notice.message,
                  style: AppTypography.caption.copyWith(
                    fontSize: 12,
                    color: AppColors.textPrimary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Đóng thông báo',
            visualDensity: VisualDensity.compact,
            onPressed: onDismiss,
            icon: Icon(Icons.close_rounded, size: 18, color: accent),
          ),
        ],
      ),
    );
  }
}

class _AvailabilityFooter extends StatelessWidget {
  const _AvailabilityFooter({
    required this.startDate,
    required this.endDate,
    required this.nightsCount,
    required this.canConfirm,
    required this.onConfirm,
  });

  final DateTime? startDate;
  final DateTime? endDate;
  final int nightsCount;
  final bool canConfirm;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final String summary;
    if (canConfirm && startDate != null && endDate != null) {
      summary =
          'Tổng thời gian: $nightsCount đêm (${formatViDate(startDate!)} – ${formatViDate(endDate!)})';
    } else if (startDate != null) {
      summary = 'Chọn ngày trả phòng sau ${formatViDate(startDate!)}';
    } else {
      summary = 'Chọn ngày nhận phòng và ngày trả phòng còn trống';
    }

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: AppShadows.stickyBar,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                summary,
                style: AppTypography.body.copyWith(
                  fontSize: 13.5,
                  fontWeight: canConfirm ? FontWeight.w700 : FontWeight.w500,
                  color: canConfirm
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('booking_cal_confirm_btn'),
                  onPressed: canConfirm ? onConfirm : null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                  ),
                  child: Text(
                    canConfirm ? 'Xác nhận ($nightsCount đêm)' : 'Xác nhận',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
