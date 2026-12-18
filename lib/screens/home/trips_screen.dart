import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/providers/favorite/favorite_provider.dart';
import 'package:app_stayly/screens/favorite/favorite_screen.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_segmented_tabs.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/trip/trip_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key, this.initialTab});

  final String? initialTab;

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  static const List<_TripStatusTab> _statusTabs = [
    _TripStatusTab(
      id: 'upcoming',
      label: 'Sắp tới',
      group: TripTabGroup.upcoming,
      emptyIcon: Icons.luggage_outlined,
      emptyTitle: 'Chưa có chuyến đi sắp tới',
      emptyDescription:
          'Các đơn chờ thanh toán, đã xác nhận hoặc đang lưu trú của bạn sẽ xuất hiện tại đây.',
    ),
    _TripStatusTab(
      id: 'completed',
      label: 'Hoàn tất',
      group: TripTabGroup.completed,
      emptyIcon: Icons.check_circle_outline_rounded,
      emptyTitle: 'Chưa có chuyến đi hoàn tất',
      emptyDescription:
          'Sau khi hoàn tất trả phòng, bạn có thể xem lại lịch sử lưu trú và viết đánh giá tại đây.',
    ),
    _TripStatusTab(
      id: 'cancelled',
      label: 'Đã hủy',
      group: TripTabGroup.cancelled,
      emptyIcon: Icons.event_busy_outlined,
      emptyTitle: 'Chưa có đơn đã hủy',
      emptyDescription:
          'Các đơn đặt phòng đã hủy, hết hạn giữ chỗ hoặc không đến sẽ được lưu tại đây.',
    ),
  ];

  late int _segmentIndex;

  int _resolveSegment(String? tab) {
    final normalized = (tab ?? '').trim().toLowerCase();
    if (normalized == 'saved' || normalized == 'favorites') return 1;
    return 0;
  }

  _TripStatusTab _resolveActiveTab(String filterId) {
    for (final tab in _statusTabs) {
      if (tab.id == filterId) return tab;
    }
    return _statusTabs.first;
  }

  @override
  void initState() {
    super.initState();
    _segmentIndex = _resolveSegment(widget.initialTab);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bookingProvider = Provider.of<BookingProvider?>(
        context,
        listen: false,
      );
      if (bookingProvider != null) {
        if (!_statusTabs.any(
          (tab) => tab.id == bookingProvider.selectedFilter,
        )) {
          bookingProvider.setFilter('upcoming');
        }
        bookingProvider.fetchMyBookings();
      }
      final favProvider = Provider.of<FavoriteProvider?>(
        context,
        listen: false,
      );
      if (favProvider != null && !favProvider.hasLoaded) {
        favProvider.loadFavorites();
      }
    });
  }

  @override
  void didUpdateWidget(covariant TripsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab &&
        widget.initialTab != null &&
        widget.initialTab!.isNotEmpty) {
      final next = _resolveSegment(widget.initialTab);
      if (next != _segmentIndex) {
        setState(() => _segmentIndex = next);
      }
    }
  }

  Future<void> _handleRefresh() async {
    final bookingProvider = Provider.of<BookingProvider?>(
      context,
      listen: false,
    );
    await bookingProvider?.fetchMyBookings(forceRefresh: true);
  }

  Future<void> _shareFavorites(BuildContext context) async {
    final favorites =
        Provider.of<FavoriteProvider?>(context, listen: false)?.favorites ??
        const [];
    final messenger = ScaffoldMessenger.of(context);
    if (favorites.isEmpty) {
      messenger.showStaylySnackBar('Danh sách phòng đã lưu hiện đang trống.');
      return;
    }

    final lines = favorites
        .map((item) {
          final name = item.phong?.tenPhong ?? 'Phòng lưu trú';
          final place = item.phong?.diaDiemHienThi ?? 'Việt Nam';
          return '• $name ($place)';
        })
        .join('\n');

    await Clipboard.setData(
      ClipboardData(text: 'Danh sách phòng yêu thích trên Stayly:\n$lines'),
    );
    if (!context.mounted) return;
    messenger.showStaylySnackBar(
      'Đã sao chép danh sách phòng đã lưu để chia sẻ.',
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bookingProvider = context.watch<BookingProvider>();
    final favoriteCount =
        Provider.of<FavoriteProvider?>(context)?.favorites.length ?? 0;
    final bookings = bookingProvider.filteredMyBookings;
    final isLoading = bookingProvider.isLoadingMyBookings;
    final error = bookingProvider.myBookingsError;
    final activeTab = _resolveActiveTab(bookingProvider.selectedFilter);

    return Scaffold(
      backgroundColor: AppColors.surfaceSubtle,
      appBar: StaylyAppBar(
        title: 'Chuyến đi của tôi',
        automaticallyImplyLeading: false,
        showBottomBorder: false,
        actions: [
          if (_segmentIndex == 1)
            IconButton(
              tooltip: 'Chia sẻ danh sách',
              onPressed: () => _shareFavorites(context),
              icon: const Icon(Icons.ios_share_rounded, size: 20),
            ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: StaylySegmentedTabs(
              labels: [
                'Chuyến đi',
                favoriteCount > 0
                    ? 'Phòng đã lưu ($favoriteCount)'
                    : 'Phòng đã lưu',
              ],
              selectedIndex: _segmentIndex,
              onChanged: (index) => setState(() => _segmentIndex = index),
            ),
          ),
          if (_segmentIndex == 0)
            Material(
              color: AppColors.surface,
              child: Column(
                children: [
                  Row(
                    children: _statusTabs.map((tab) {
                      final isSelected = activeTab.id == tab.id;
                      final count = bookingProvider.countForTripGroup(
                        tab.group,
                      );
                      return Expanded(
                        child: InkWell(
                          key: Key('trips_status_tab_${tab.id}'),
                          onTap: () => bookingProvider.setFilter(tab.id),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: isSelected
                                      ? AppColors.primary
                                      : Colors.transparent,
                                  width: 2.5,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    tab.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.body.copyWith(
                                      fontSize: 13.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? AppColors.primary
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                if (count > 0) ...[
                                  const SizedBox(width: 5),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AppColors.primaryTint
                                          : AppColors.surfaceSubtle,
                                      borderRadius: AppRadius.pillAll,
                                    ),
                                    child: Text(
                                      count > 99 ? '99+' : '$count',
                                      style: AppTypography.caption.copyWith(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: isSelected
                                            ? AppColors.primary
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                ],
              ),
            )
          else
            const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: _segmentIndex == 0
                ? RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: _handleRefresh,
                    child: _buildTripsBody(
                      context,
                      bookings: bookings,
                      isLoading: isLoading,
                      error: error,
                      activeTab: activeTab,
                      bookingProvider: bookingProvider,
                    ),
                  )
                : const FavoriteScreen(embedded: true),
          ),
        ],
      ),
    );
  }

  Widget _buildTripsBody(
    BuildContext context, {
    required List<BookingModel> bookings,
    required bool isLoading,
    required String? error,
    required _TripStatusTab activeTab,
    required BookingProvider bookingProvider,
  }) {
    if (isLoading && bookingProvider.myBookings.isEmpty) {
      return const StaylyLoadingView(
        message: 'Đang tải danh sách chuyến đi...',
      );
    }

    if (error != null && bookingProvider.myBookings.isEmpty) {
      return StaylyErrorView(
        title: 'Không thể tải danh sách chuyến đi',
        message: error,
        onRetry: () => bookingProvider.fetchMyBookings(forceRefresh: true),
      );
    }

    if (bookings.isEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: StaylyEmptyView(
              icon: activeTab.emptyIcon,
              title: activeTab.emptyTitle,
              description: activeTab.emptyDescription,
              actionLabel: 'Khám phá chỗ ở ngay',
              onAction: () => context.go('/home'),
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xxl,
      ),
      itemCount: bookings.length,
      itemBuilder: (context, index) => TripCard(booking: bookings[index]),
    );
  }
}

class _TripStatusTab {
  const _TripStatusTab({
    required this.id,
    required this.label,
    required this.group,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyDescription,
  });

  final String id;
  final String label;
  final TripTabGroup group;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyDescription;
}
