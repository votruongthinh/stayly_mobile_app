import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:flutter/material.dart';

Future<DateTimeRange?> openSearchDatePicker(
  BuildContext context, {
  DateTime? initialCheckIn,
  DateTime? initialCheckOut,
  DateTime? nowOverride,
}) {
  return Navigator.of(context, rootNavigator: true).push<DateTimeRange>(
    MaterialPageRoute<DateTimeRange>(
      builder: (_) => SearchDatePickerScreen(
        initialCheckIn: initialCheckIn,
        initialCheckOut: initialCheckOut,
        nowOverride: nowOverride,
      ),
    ),
  );
}

class SearchDatePickerScreen extends StatefulWidget {
  const SearchDatePickerScreen({
    super.key,
    this.initialCheckIn,
    this.initialCheckOut,
    this.nowOverride,
  });

  final DateTime? initialCheckIn;
  final DateTime? initialCheckOut;
  final DateTime? nowOverride;

  @override
  State<SearchDatePickerScreen> createState() => _SearchDatePickerScreenState();
}

class _SearchDatePickerScreenState extends State<SearchDatePickerScreen> {
  static const int _maxAheadMonths = 12;
  static const List<String> _weekdayHeaders = [
    'T2',
    'T3',
    'T4',
    'T5',
    'T6',
    'T7',
    'CN',
  ];

  late final DateTime _today;
  late final DateTime _minMonth;
  late final DateTime _maxMonth;
  late DateTime _focusedMonth;

  DateTime? _startDate;
  DateTime? _endDate;
  String? _hintMessage;

  @override
  void initState() {
    super.initState();
    final rawNow = widget.nowOverride ?? DateTime.now();
    _today = _dateOnly(rawNow);
    _minMonth = DateTime(_today.year, _today.month, 1);
    _maxMonth = DateTime(_today.year, _today.month + _maxAheadMonths, 1);

    final initStart = widget.initialCheckIn != null
        ? _dateOnly(widget.initialCheckIn!)
        : null;
    final initEnd = widget.initialCheckOut != null
        ? _dateOnly(widget.initialCheckOut!)
        : null;

    if (initStart != null && !initStart.isBefore(_today)) {
      _startDate = initStart;
      if (initEnd != null && initEnd.isAfter(initStart)) {
        _endDate = initEnd;
      }
      _focusedMonth = DateTime(initStart.year, initStart.month, 1);
    } else {
      _focusedMonth = _minMonth;
    }
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  bool get _canGoPrevMonth => _focusedMonth.isAfter(_minMonth);

  bool get _canGoNextMonth => _focusedMonth.isBefore(_maxMonth);

  int get _nightsCount {
    if (_startDate == null || _endDate == null) return 0;
    final diff = _endDate!.difference(_startDate!).inDays;
    return diff > 0 ? diff : 0;
  }

  bool get _canConfirm =>
      _startDate != null &&
      _endDate != null &&
      _endDate!.isAfter(_startDate!) &&
      !_startDate!.isBefore(_today);

  void _shiftMonth(int delta) {
    final candidate = DateTime(
      _focusedMonth.year,
      _focusedMonth.month + delta,
      1,
    );
    if (candidate.isBefore(_minMonth) || candidate.isAfter(_maxMonth)) return;
    setState(() => _focusedMonth = candidate);
  }

  void _onDayTapped(DateTime day) {
    final normalized = _dateOnly(day);
    if (normalized.isBefore(_today)) return;

    setState(() {
      _hintMessage = null;
      if (_startDate == null || _endDate != null) {
        _startDate = normalized;
        _endDate = null;
        return;
      }

      if (normalized.isAfter(_startDate!)) {
        _endDate = normalized;
      } else if (normalized.isAtSameMomentAs(_startDate!)) {
        _hintMessage = 'Ngày trả phòng phải sau ngày nhận phòng ít nhất 1 đêm.';
      } else {
        _startDate = normalized;
        _endDate = null;
      }
    });
  }

  void _clearSelection() {
    setState(() {
      _startDate = null;
      _endDate = null;
      _hintMessage = null;
    });
  }

  void _confirm() {
    if (!_canConfirm) return;
    Navigator.of(
      context,
    ).pop(DateTimeRange(start: _startDate!, end: _endDate!));
  }

  @override
  Widget build(BuildContext context) {
    final secondMonth = DateTime(
      _focusedMonth.year,
      _focusedMonth.month + 1,
      1,
    );
    final showSecondMonth = !secondMonth.isAfter(_maxMonth);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StaylyAppBar(
        title: 'Chọn ngày lưu trú',
        actions: [
          if (_startDate != null)
            TextButton(
              onPressed: _clearSelection,
              child: const Text('Xóa ngày'),
            ),
        ],
      ),
      body: Column(
        children: [
          _SelectedRangeSummaryBanner(
            startDate: _startDate,
            endDate: _endDate,
            nightsCount: _nightsCount,
          ),
          if (_hintMessage != null)
            Container(
              width: double.infinity,
              color: AppColors.warningTint,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      _hintMessage!,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          _MonthNavigatorBar(
            focusedMonth: _focusedMonth,
            canGoPrev: _canGoPrevMonth,
            canGoNext: _canGoNextMonth,
            onPrev: () => _shiftMonth(-1),
            onNext: () => _shiftMonth(1),
          ),
          Padding(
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
                            fontWeight: FontWeight.w600,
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
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              children: [
                _MonthCalendarGrid(
                  month: _focusedMonth,
                  today: _today,
                  startDate: _startDate,
                  endDate: _endDate,
                  onDayTapped: _onDayTapped,
                ),
                if (showSecondMonth) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _MonthCalendarGrid(
                    month: secondMonth,
                    today: _today,
                    startDate: _startDate,
                    endDate: _endDate,
                    onDayTapped: _onDayTapped,
                  ),
                ],
              ],
            ),
          ),
          _CalendarFooterBar(
            startDate: _startDate,
            endDate: _endDate,
            nightsCount: _nightsCount,
            canConfirm: _canConfirm,
            onConfirm: _confirm,
          ),
        ],
      ),
    );
  }
}

class _SelectedRangeSummaryBanner extends StatelessWidget {
  const _SelectedRangeSummaryBanner({
    required this.startDate,
    required this.endDate,
    required this.nightsCount,
  });

  final DateTime? startDate;
  final DateTime? endDate;
  final int nightsCount;

  @override
  Widget build(BuildContext context) {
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
      child: Row(
        children: [
          Expanded(
            child: _SummaryDateBox(
              label: 'Nhận phòng',
              value: startDate != null ? formatViDate(startDate!) : 'Chọn ngày',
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
            child: _SummaryDateBox(
              label: 'Trả phòng',
              value: endDate != null ? formatViDate(endDate!) : 'Chọn ngày',
              isActive: endDate != null,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryDateBox extends StatelessWidget {
  const _SummaryDateBox({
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
          Text(label, style: AppTypography.caption),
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

class _MonthNavigatorBar extends StatelessWidget {
  const _MonthNavigatorBar({
    required this.focusedMonth,
    required this.canGoPrev,
    required this.canGoNext,
    required this.onPrev,
    required this.onNext,
  });

  final DateTime focusedMonth;
  final bool canGoPrev;
  final bool canGoNext;
  final VoidCallback onPrev;
  final VoidCallback onNext;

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
            child: Text(
              'Tháng ${focusedMonth.month}/${focusedMonth.year}',
              textAlign: TextAlign.center,
              style: AppTypography.cardTitle.copyWith(
                fontWeight: FontWeight.w700,
              ),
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

class _MonthCalendarGrid extends StatelessWidget {
  const _MonthCalendarGrid({
    required this.month,
    required this.today,
    required this.startDate,
    required this.endDate,
    required this.onDayTapped,
  });

  final DateTime month;
  final DateTime today;
  final DateTime? startDate;
  final DateTime? endDate;
  final ValueChanged<DateTime> onDayTapped;

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
    final firstWeekdayOffset = DateTime(month.year, month.month, 1).weekday - 1;
    final totalCells = firstWeekdayOffset + daysInMonth;
    final rowCount = (totalCells / 7).ceil();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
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
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: List.generate(7, (col) {
                final cellIndex = row * 7 + col;
                final dayNumber = cellIndex - firstWeekdayOffset + 1;
                if (dayNumber < 1 || dayNumber > daysInMonth) {
                  return const Expanded(child: SizedBox(height: 44));
                }
                final date = DateTime(month.year, month.month, dayNumber);
                final isPast = date.isBefore(today);
                final isToday = date.isAtSameMomentAs(today);
                final isStart =
                    startDate != null && date.isAtSameMomentAs(startDate!);
                final isEnd =
                    endDate != null && date.isAtSameMomentAs(endDate!);
                final isInRange =
                    startDate != null &&
                    endDate != null &&
                    date.isAfter(startDate!) &&
                    date.isBefore(endDate!);
                final hasRange = startDate != null && endDate != null;

                return Expanded(
                  child: _CalendarDayCell(
                    date: date,
                    isPast: isPast,
                    isToday: isToday,
                    isStart: isStart,
                    isEnd: isEnd,
                    isInRange: isInRange,
                    hasRange: hasRange,
                    onTap: isPast ? null : () => onDayTapped(date),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.date,
    required this.isPast,
    required this.isToday,
    required this.isStart,
    required this.isEnd,
    required this.isInRange,
    required this.hasRange,
    required this.onTap,
  });

  final DateTime date;
  final bool isPast;
  final bool isToday;
  final bool isStart;
  final bool isEnd;
  final bool isInRange;
  final bool hasRange;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isEndpoint = isStart || isEnd;
    final dayKey = ValueKey(
      'cal_${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
    );

    final Color textColor;
    if (isPast) {
      textColor = AppColors.textSecondary.withValues(alpha: 0.4);
    } else if (isEndpoint) {
      textColor = AppColors.surface;
    } else if (isInRange || isToday) {
      textColor = AppColors.primary;
    } else {
      textColor = AppColors.textPrimary;
    }

    return Semantics(
      button: !isPast,
      enabled: !isPast,
      selected: isEndpoint || isInRange,
      label: formatViDate(date),
      child: GestureDetector(
        key: dayKey,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (isInRange)
                Container(height: 38, color: AppColors.primaryTint),
              if (hasRange && isStart)
                Align(
                  alignment: Alignment.centerRight,
                  child: FractionallySizedBox(
                    widthFactor: 0.5,
                    child: Container(height: 38, color: AppColors.primaryTint),
                  ),
                ),
              if (hasRange && isEnd)
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: 0.5,
                    child: Container(height: 38, color: AppColors.primaryTint),
                  ),
                ),
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isEndpoint ? AppColors.primary : Colors.transparent,
                  shape: BoxShape.circle,
                  border: !isEndpoint && isToday
                      ? Border.all(color: AppColors.primary, width: 1.5)
                      : null,
                ),
                child: Text(
                  '${date.day}',
                  style: AppTypography.body.copyWith(
                    color: textColor,
                    fontWeight: isEndpoint || isInRange || isToday
                        ? FontWeight.w700
                        : FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    decoration: isPast ? TextDecoration.lineThrough : null,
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

class _CalendarFooterBar extends StatelessWidget {
  const _CalendarFooterBar({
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
      summary = 'Tổng thời gian: $nightsCount đêm';
    } else if (startDate != null) {
      summary = 'Chọn ngày trả phòng sau ${formatViDate(startDate!)}';
    } else {
      summary = 'Chọn ngày nhận phòng và ngày trả phòng';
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
