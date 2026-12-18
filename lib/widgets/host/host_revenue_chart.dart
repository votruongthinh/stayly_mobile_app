import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/host/host_analytics_model.dart';
import 'package:app_stayly/widgets/common/stayly_segmented_tabs.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:flutter/material.dart';

enum HostRevenuePeriod { day, week, month }

class HostRevenueChart extends StatefulWidget {
  const HostRevenueChart({
    super.key,
    required this.analytics,
    this.onViewDetailTap,
  });

  final HostAnalyticsModel analytics;
  final VoidCallback? onViewDetailTap;

  @override
  State<HostRevenueChart> createState() => _HostRevenueChartState();
}

class _HostRevenueChartState extends State<HostRevenueChart> {
  static const double _minBarSlot = 44;

  HostRevenuePeriod _period = HostRevenuePeriod.day;
  int? _selectedIndex;

  List<HostRevenuePoint> get _points {
    switch (_period) {
      case HostRevenuePeriod.day:
        return widget.analytics.revenueByDay;
      case HostRevenuePeriod.week:
        return widget.analytics.revenueByWeek;
      case HostRevenuePeriod.month:
        return widget.analytics.revenueByMonth;
    }
  }

  String get _periodCaption {
    switch (_period) {
      case HostRevenuePeriod.day:
        return 'Hôm nay: ${formatVnd(widget.analytics.summary.revenueToday)}';
      case HostRevenuePeriod.week:
        return 'Tuần này: ${formatVnd(widget.analytics.summary.revenueThisWeek)}';
      case HostRevenuePeriod.month:
        return 'Tháng này: ${formatVnd(widget.analytics.summary.revenueThisMonth)}';
    }
  }

  void _selectPeriod(HostRevenuePeriod next) {
    if (_period == next) return;
    setState(() {
      _period = next;
      _selectedIndex = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final points = _points;
    final activeIndex =
        (_selectedIndex != null && _selectedIndex! < points.length)
        ? _selectedIndex!
        : (points.isNotEmpty ? points.length - 1 : null);
    final selectedPoint = activeIndex != null ? points[activeIndex] : null;
    final maxAmount = points.fold<double>(
      0,
      (best, p) => p.amount > best ? p.amount : best,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HostColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HostColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Biểu đồ doanh thu',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: HostColors.inkPrimary,
                  ),
                ),
              ),
              if (widget.onViewDetailTap != null)
                TextButton(
                  onPressed: widget.onViewDetailTap,
                  style: TextButton.styleFrom(
                    foregroundColor: HostColors.brand,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Xem báo cáo',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          StaylySegmentedTabs(
            labels: const ['Ngày', 'Tuần', 'Tháng'],
            selectedIndex: _period.index,
            onChanged: (i) => _selectPeriod(HostRevenuePeriod.values[i]),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: HostColors.canvas,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  _periodCaption,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: HostColors.inkPrimary,
                  ),
                ),
                if (selectedPoint != null)
                  Text(
                    '${selectedPoint.label}: ${formatVnd(selectedPoint.amount)}',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: HostColors.brand,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (points.isEmpty || maxAmount <= 0)
            Container(
              height: 140,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: HostColors.canvas,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Chưa có thanh toán thành công trong giai đoạn này.',
                style: TextStyle(fontSize: 13, color: HostColors.inkSecondary),
              ),
            )
          else
            SizedBox(
              height: 168,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  Widget bar(int i) => _ChartBar(
                    point: points[i],
                    maxAmount: maxAmount,
                    isSelected: activeIndex == i,
                    onTap: () => setState(() => _selectedIndex = i),
                  );
                  // Đủ chỗ thì chia đều; nhiều cột (8 tuần) thì cuộn ngang, mở sẵn ở kỳ mới nhất.
                  if (points.length * _minBarSlot <= constraints.maxWidth) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < points.length; i++)
                          Expanded(child: bar(i)),
                      ],
                    );
                  }
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < points.length; i++)
                          SizedBox(width: _minBarSlot, child: bar(i)),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _ChartBar extends StatelessWidget {
  const _ChartBar({
    required this.point,
    required this.maxAmount,
    required this.isSelected,
    required this.onTap,
  });

  final HostRevenuePoint point;
  final double maxAmount;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ratio = maxAmount > 0
        ? (point.amount / maxAmount).clamp(0.0, 1.0)
        : 0.0;
    const maxBarHeight = 104.0;
    final barHeight = point.amount > 0
        ? (ratio * maxBarHeight).clamp(8.0, maxBarHeight)
        : 4.0;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      // Đọc được giá trị từng cột bằng trình đọc màn hình.
      child: Semantics(
        label: '${point.label}: ${formatVnd(point.amount)}',
        selected: isSelected,
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (isSelected && point.amount > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formatCompactVnd(point.amount),
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: HostColors.brand,
                      ),
                    ),
                  ),
                ),
              // Cột mọc từ 0 khi tải xong (và chuyển mượt khi đổi kỳ); tắt khi giảm chuyển động.
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: barHeight),
                duration: AppMotion.of(context, AppMotion.slow),
                curve: AppMotion.curve,
                builder: (context, height, _) => Container(
                  width: 18,
                  height: height,
                  decoration: BoxDecoration(
                    color: point.amount <= 0
                        ? HostColors.border
                        : (isSelected
                              ? HostColors.brand
                              : HostColors.brandSoft),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                // "Tuần 02/11" quá dài cho một cột; caption phía trên vẫn ghi đủ.
                point.label.startsWith('Tuần ')
                    ? point.label.substring(5)
                    : point.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? HostColors.inkPrimary
                      : HostColors.inkSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
