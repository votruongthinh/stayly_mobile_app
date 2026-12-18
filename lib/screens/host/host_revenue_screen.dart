import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/host/host_analytics_model.dart';
import 'package:app_stayly/providers/host/host_dashboard_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:app_stayly/widgets/host/host_revenue_chart.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class HostRevenueScreen extends StatefulWidget {
  const HostRevenueScreen({super.key});

  @override
  State<HostRevenueScreen> createState() => _HostRevenueScreenState();
}

class _HostRevenueScreenState extends State<HostRevenueScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<HostDashboardProvider?>(context, listen: false)?.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<HostDashboardProvider?>(context);
    final analytics = provider?.analytics;

    return Scaffold(
      backgroundColor: HostColors.canvas,
      appBar: const StaylyAppBar(title: 'Quản lý doanh thu'),
      body: provider == null
          ? const SizedBox.shrink()
          : (provider.isLoading && analytics == null)
          ? const Center(
              child: CircularProgressIndicator(color: HostColors.brand),
            )
          : (provider.errorMessage != null && analytics == null)
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(provider.errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => provider.load(forceRefresh: true),
                      style: FilledButton.styleFrom(
                        backgroundColor: HostColors.brand,
                      ),
                      child: const Text('Thử lại'),
                    ),
                  ],
                ),
              ),
            )
          : analytics == null
          ? const SizedBox.shrink()
          : RefreshIndicator(
              color: HostColors.brand,
              onRefresh: () => provider.load(forceRefresh: true),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  _RevenueSummaryCard(summary: analytics.summary),
                  const SizedBox(height: 16),
                  HostRevenueChart(analytics: analytics),
                  if (analytics.bookingsByBusinessType.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: HostColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: HostColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Đơn đặt theo loại hình',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: HostColors.inkPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (final type in analytics.bookingsByBusinessType)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      type.label,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        color: HostColors.inkPrimary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${type.bookings} đơn',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: HostColors.brand,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: HostColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: HostColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Phòng nhiều đơn nhất',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: HostColors.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (analytics.bookingsByRoom.isEmpty)
                          const Text(
                            'Chưa có số liệu theo phòng.',
                            style: TextStyle(color: HostColors.inkSecondary),
                          )
                        else
                          for (
                            var i = 0;
                            i < analytics.bookingsByRoom.length;
                            i++
                          ) ...[
                            _TopRoomRow(
                              rank: i + 1,
                              name: analytics.bookingsByRoom[i].label,
                              imageUrl: analytics.bookingsByRoom[i].imageUrl,
                              bookings: analytics.bookingsByRoom[i].bookings,
                              revenue: analytics.bookingsByRoom[i].revenue,
                            ),
                            if (i < analytics.bookingsByRoom.length - 1) ...[
                              const SizedBox(height: 10),
                              const Divider(
                                height: 1,
                                color: HostColors.border,
                              ),
                              const SizedBox(height: 10),
                            ],
                          ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _RevenueSummaryCard extends StatelessWidget {
  const _RevenueSummaryCard({required this.summary});

  final HostAnalyticsSummary summary;

  @override
  Widget build(BuildContext context) {
    // Ròng = gộp − hoàn tiền; Backend cũ chưa trả grossRevenue thì suy ra từ hai số còn lại.
    final gross =
        summary.grossRevenue ?? summary.totalRevenue + summary.totalRefunded;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: HostColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HostColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Doanh thu ròng',
            style: TextStyle(fontSize: 13, color: HostColors.inkSecondary),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatVnd(summary.totalRevenue),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: HostColors.inkPrimary,
                letterSpacing: -0.5,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${summary.paidBookings} đơn đã thanh toán',
            style: const TextStyle(
              fontSize: 12.5,
              color: HostColors.inkSecondary,
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: HostColors.border),
          const SizedBox(height: 10),
          _BreakdownRow(label: 'Doanh thu gộp', amount: gross),
          _BreakdownRow(
            label: 'Đã hoàn tiền',
            amount: -summary.totalRefunded,
            color: summary.totalRefunded > 0 ? HostColors.danger : null,
          ),
          if (summary.totalDiscount > 0)
            _BreakdownRow(
              label: 'Giảm giá VIP & voucher',
              amount: summary.totalDiscount,
              note: 'Đã trừ trước khi khách thanh toán',
            ),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.label,
    required this.amount,
    this.color,
    this.note,
  });

  final String label;
  final double amount;
  final Color? color;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: HostColors.inkPrimary,
                  ),
                ),
                if (note != null)
                  Text(
                    note!,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: HostColors.inkSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            amount < 0 ? '−${formatVnd(-amount)}' : formatVnd(amount),
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: color ?? HostColors.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _TopRoomRow extends StatelessWidget {
  const _TopRoomRow({
    required this.rank,
    required this.name,
    required this.imageUrl,
    required this.bookings,
    required this.revenue,
  });

  final int rank;
  final String name;
  final String? imageUrl;
  final int bookings;
  final double revenue;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: rank == 1 ? HostColors.brandTint : HostColors.neutralTint,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$rank',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: rank == 1 ? HostColors.brand : HostColors.inkPrimary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: (imageUrl != null && imageUrl!.trim().isNotEmpty)
              ? CachedNetworkImage(
                  imageUrl: imageUrl!.trim(),
                  memCacheWidth: networkImageCacheWidth(context, 44),
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                  errorWidget: (_, _, _) => _fallbackThumb(),
                )
              : _fallbackThumb(),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: HostColors.inkPrimary,
                ),
              ),
              Text(
                '$bookings đơn',
                style: const TextStyle(
                  fontSize: 12,
                  color: HostColors.inkSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          formatVnd(revenue),
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: HostColors.success,
          ),
        ),
      ],
    );
  }

  Widget _fallbackThumb() {
    return Container(
      width: 44,
      height: 44,
      color: HostColors.neutralTint,
      child: const Icon(
        Icons.home_work_outlined,
        size: 20,
        color: HostColors.inkSecondary,
      ),
    );
  }
}
