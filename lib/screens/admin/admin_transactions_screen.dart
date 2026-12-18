import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/providers/admin/admin_transactions_provider.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/widgets/admin/admin_common_widgets.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_data_card.dart';
import 'package:app_stayly/widgets/common/stayly_filter_chip.dart';
import 'package:app_stayly/widgets/common/stayly_pagination.dart';
import 'package:app_stayly/widgets/common/stayly_search_bar.dart';
import 'package:app_stayly/widgets/common/stayly_segmented_tabs.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/common/stayly_status_badge.dart';
import 'package:app_stayly/widgets/host/host_status_chip.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class AdminTransactionsScreen extends StatefulWidget {
  const AdminTransactionsScreen({super.key});

  @override
  State<AdminTransactionsScreen> createState() =>
      _AdminTransactionsScreenState();
}

class _AdminTransactionsScreenState extends State<AdminTransactionsScreen> {
  final TextEditingController _bookingSearchCtrl = TextEditingController();
  final TextEditingController _paymentSearchCtrl = TextEditingController();
  int _segmentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ensureSegmentLoaded(_segmentIndex);
    });
  }

  void _ensureSegmentLoaded(int index) {
    final provider = Provider.of<AdminTransactionsProvider?>(
      context,
      listen: false,
    );
    if (provider == null) return;
    if (index == 0 && !provider.hasLoadedBookings) {
      provider.loadBookings();
    } else if (index == 1 && !provider.hasLoadedPayments) {
      provider.loadPayments();
    }
  }

  @override
  void dispose() {
    _bookingSearchCtrl.dispose();
    _paymentSearchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AdminTransactionsProvider?>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const StaylyAppBar(
        title: 'Giao dịch & Đơn đặt',
        automaticallyImplyLeading: false,
      ),
      body: provider == null
          ? const StaylyLoadingView(
              message: 'Đang khởi tạo dữ liệu giao dịch...',
            )
          : provider.isUnauthorized
          ? StaylyUnauthorizedView(
              onAction: () => context.read<AuthProvider>().logout(),
            )
          : AdminResponsiveContainer(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.xs,
                    ),
                    child: StaylySegmentedTabs(
                      labels: const ['Đơn đặt', 'Thanh toán'],
                      selectedIndex: _segmentIndex,
                      onChanged: (next) {
                        if (_segmentIndex == next) return;
                        setState(() => _segmentIndex = next);
                        _ensureSegmentLoaded(next);
                      },
                    ),
                  ),
                  Expanded(
                    child: _segmentIndex == 0
                        ? _AdminBookingsTab(
                            provider: provider,
                            searchController: _bookingSearchCtrl,
                          )
                        : _AdminPaymentsTab(
                            provider: provider,
                            searchController: _paymentSearchCtrl,
                          ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _AdminBookingsTab extends StatelessWidget {
  const _AdminBookingsTab({
    required this.provider,
    required this.searchController,
  });

  final AdminTransactionsProvider provider;
  final TextEditingController searchController;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StaylySearchBar(
                controller: searchController,
                hintText: 'Tìm mã đơn, tên phòng, khách đặt...',
                onSubmitted: provider.setBookingSearch,
                onClear: () => provider.setBookingSearch(''),
              ),
              const SizedBox(height: AppSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    StaylyFilterChip(
                      label: 'Tất cả (${provider.bookingTotalItem})',
                      selected: provider.bookingStatusFilter == 'all',
                      onSelected: () => provider.setBookingStatusFilter('all'),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Chờ thanh toán',
                      selected: provider.bookingStatusFilter == 'pending',
                      onSelected: () =>
                          provider.setBookingStatusFilter('pending'),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Đã xác nhận',
                      selected: provider.bookingStatusFilter == 'confirmed',
                      onSelected: () =>
                          provider.setBookingStatusFilter('confirmed'),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Đang lưu trú',
                      selected: provider.bookingStatusFilter == 'checked_in',
                      onSelected: () =>
                          provider.setBookingStatusFilter('checked_in'),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Hoàn thành',
                      selected: provider.bookingStatusFilter == 'completed',
                      onSelected: () =>
                          provider.setBookingStatusFilter('completed'),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Hết hạn',
                      selected: provider.bookingStatusFilter == 'expired',
                      onSelected: () =>
                          provider.setBookingStatusFilter('expired'),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Đã hủy',
                      selected: provider.bookingStatusFilter == 'cancelled',
                      onSelected: () =>
                          provider.setBookingStatusFilter('cancelled'),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Không đến',
                      selected: provider.bookingStatusFilter == 'no_show',
                      onSelected: () =>
                          provider.setBookingStatusFilter('no_show'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: !provider.hasLoadedBookings && provider.isLoadingBookings
              ? const StaylyLoadingView(
                  message: 'Đang tải danh sách đơn đặt...',
                )
              : provider.bookingsError != null && !provider.hasLoadedBookings
              ? StaylyErrorView(
                  message: provider.bookingsError!,
                  onRetry: () => provider.loadBookings(forceRefresh: true),
                )
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => provider.loadBookings(forceRefresh: true),
                  child: provider.bookings.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 48),
                            StaylyEmptyView(
                              icon: Icons.event_busy_outlined,
                              title: 'Không tìm thấy đơn đặt phòng',
                              description:
                                  'Thử xóa bộ lọc trạng thái hoặc tìm kiếm với từ khóa khác.',
                              actionLabel: 'Tải lại',
                              onAction: () =>
                                  provider.loadBookings(forceRefresh: true),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.xs,
                            AppSpacing.md,
                            AppSpacing.lg,
                          ),
                          itemCount: provider.bookings.length + 1,
                          itemBuilder: (context, index) {
                            if (index == provider.bookings.length) {
                              return StaylyPagination(
                                page: provider.bookingPage,
                                totalPage: provider.bookingTotalPage,
                                isLoading: provider.isLoadingBookings,
                                onPageChanged: (page) => provider.loadBookings(
                                  page: page,
                                  forceRefresh: true,
                                ),
                              );
                            }
                            final booking = provider.bookings[index];
                            final roomTitle =
                                booking.room?.tenPhong.trim().isNotEmpty == true
                                ? booking.room!.tenPhong
                                : 'Phòng #${booking.roomId}';
                            final guestName =
                                booking.bookerName?.trim().isNotEmpty == true
                                ? booking.bookerName!
                                : (booking.guest?.name.trim().isNotEmpty == true
                                      ? booking.guest!.name
                                      : 'Khách #${booking.guestId}');
                            final refundSuffix = booking.refund != null
                                ? ' • Hoàn ${booking.refund!.tyLeHoan}% (${formatVnd(booking.refund!.soTienHoan)})'
                                : '';

                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: StaylyDataCard(
                                title: 'Đơn #${booking.id} • $roomTitle',
                                subtitle:
                                    '$guestName • ${formatViDate(booking.checkIn)} – ${formatViDate(booking.checkOut)}',
                                caption:
                                    '${booking.guestSummaryText} • ${formatVnd(booking.displayAmount)}$refundSuffix',
                                badge: HostStatusChip.booking(booking),
                                onTap: () => context.go(
                                  '/admin/transactions/booking/${booking.id}',
                                ),
                              ),
                            );
                          },
                        ),
                ),
        ),
      ],
    );
  }
}

class _AdminPaymentsTab extends StatelessWidget {
  const _AdminPaymentsTab({
    required this.provider,
    required this.searchController,
  });

  final AdminTransactionsProvider provider;
  final TextEditingController searchController;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StaylySearchBar(
                controller: searchController,
                hintText: 'Tìm mã đơn hàng, transId, khách hàng...',
                onSubmitted: provider.setPaymentSearch,
                onClear: () => provider.setPaymentSearch(''),
              ),
              const SizedBox(height: AppSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    StaylyFilterChip(
                      label: 'Tất cả (${provider.paymentTotalItem})',
                      selected: provider.paymentStatusFilter == 'all',
                      onSelected: () => provider.setPaymentStatusFilter('all'),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Đã thanh toán',
                      selected: provider.paymentStatusFilter == 'PAID',
                      onSelected: () => provider.setPaymentStatusFilter('PAID'),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Đang chờ',
                      selected: provider.paymentStatusFilter == 'PENDING',
                      onSelected: () =>
                          provider.setPaymentStatusFilter('PENDING'),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Thất bại',
                      selected: provider.paymentStatusFilter == 'FAILED',
                      onSelected: () =>
                          provider.setPaymentStatusFilter('FAILED'),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Đã hủy',
                      selected: provider.paymentStatusFilter == 'CANCELLED',
                      onSelected: () =>
                          provider.setPaymentStatusFilter('CANCELLED'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: !provider.hasLoadedPayments && provider.isLoadingPayments
              ? const StaylyLoadingView(
                  message: 'Đang tải danh sách giao dịch thanh toán...',
                )
              : provider.paymentsError != null && !provider.hasLoadedPayments
              ? StaylyErrorView(
                  message: provider.paymentsError!,
                  onRetry: () => provider.loadPayments(forceRefresh: true),
                )
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => provider.loadPayments(forceRefresh: true),
                  child: provider.payments.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 48),
                            StaylyEmptyView(
                              icon: Icons.receipt_long_outlined,
                              title: 'Chưa có giao dịch thanh toán',
                              description:
                                  'Không có giao dịch nào khớp với bộ lọc hiện tại.',
                              actionLabel: 'Tải lại',
                              onAction: () =>
                                  provider.loadPayments(forceRefresh: true),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.xs,
                            AppSpacing.md,
                            AppSpacing.lg,
                          ),
                          itemCount: provider.payments.length + 1,
                          itemBuilder: (context, index) {
                            if (index == provider.payments.length) {
                              return StaylyPagination(
                                page: provider.paymentPage,
                                totalPage: provider.paymentTotalPage,
                                isLoading: provider.isLoadingPayments,
                                onPageChanged: (page) => provider.loadPayments(
                                  page: page,
                                  forceRefresh: true,
                                ),
                              );
                            }
                            final item = provider.payments[index];
                            final payment = item.payment;
                            final timeSource =
                                payment.paidAt ?? payment.createdAt;
                            final timeText = timeSource != null
                                ? formatViDateTime(timeSource)
                                : '—';
                            final orderRef =
                                payment.orderId ?? '#${payment.id}';

                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: StaylyDataCard(
                                title:
                                    '${formatVnd(payment.soTien)} • ${payment.methodLabel}',
                                subtitle:
                                    '${item.roomName ?? 'Đơn #${payment.datPhongId}'} • ${item.userName ?? 'Khách #${payment.maNguoiDung}'}',
                                caption: item.isPaidButBookingCancelled
                                    ? 'Mã $orderRef • $timeText\nĐơn đã hủy • xem hoàn tiền trong chi tiết'
                                    : 'Mã $orderRef • $timeText',
                                badge: StaylyStatusBadge.fromPaymentStatus(
                                  payment.trangThai,
                                ),
                                onTap: payment.datPhongId > 0
                                    ? () => context.go(
                                        '/admin/transactions/booking/${payment.datPhongId}',
                                      )
                                    : null,
                              ),
                            );
                          },
                        ),
                ),
        ),
      ],
    );
  }
}
