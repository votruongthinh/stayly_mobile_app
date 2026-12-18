import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/host/host_booking_provider.dart';
import 'package:app_stayly/providers/host/host_room_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_filter_chip.dart';
import 'package:app_stayly/widgets/common/stayly_pagination.dart';
import 'package:app_stayly/widgets/common/stayly_search_bar.dart';
import 'package:app_stayly/widgets/common/stayly_segmented_tabs.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/host/host_booking_calendar.dart';
import 'package:app_stayly/widgets/host/host_booking_card.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

enum _BookingViewMode { list, calendar }

class HostBookingsScreen extends StatefulWidget {
  const HostBookingsScreen({
    super.key,
    this.initialCalendarMode = false,
    this.initialRoomId,
    this.nowOverride,
  });

  final bool initialCalendarMode;
  final int? initialRoomId;

  /// "Hôm nay" của lịch; null = ngày thật (test truyền ngày cố định).
  final DateTime? nowOverride;

  @override
  State<HostBookingsScreen> createState() => _HostBookingsScreenState();
}

class _HostBookingsScreenState extends State<HostBookingsScreen> {
  final TextEditingController _searchController = TextEditingController();
  late _BookingViewMode _mode;
  String _statusFilter = 'all';
  int? _selectedRoomId;
  late DateTime _focusedMonth;
  late DateTimeRange _calendarRange;
  DateTime? _selectedCalendarDay;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialCalendarMode
        ? _BookingViewMode.calendar
        : _BookingViewMode.list;
    _selectedRoomId =
        (widget.initialRoomId != null && widget.initialRoomId! > 0)
        ? widget.initialRoomId
        : null;
    final now = widget.nowOverride ?? DateTime.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _calendarRange = DateTimeRange(
      start: _focusedMonth,
      end: DateTime(now.year, now.month + 1, 0),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_mode == _BookingViewMode.calendar) {
        _ensureHostRoomsLoaded();
        _loadCalendar();
      } else {
        _loadList(page: 1);
      }
    });
  }

  @override
  void didUpdateWidget(covariant HostBookingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextRoomId =
        (widget.initialRoomId != null && widget.initialRoomId! > 0)
        ? widget.initialRoomId
        : null;
    final switchedToCalendar =
        widget.initialCalendarMode && _mode != _BookingViewMode.calendar;
    final roomChanged =
        widget.initialRoomId != oldWidget.initialRoomId &&
        nextRoomId != _selectedRoomId;
    if (switchedToCalendar || roomChanged) {
      setState(() {
        if (widget.initialCalendarMode) {
          _mode = _BookingViewMode.calendar;
        }
        if (widget.initialRoomId != oldWidget.initialRoomId) {
          _selectedRoomId = nextRoomId;
          _selectedCalendarDay = null;
        }
      });
      if (_mode == _BookingViewMode.calendar) {
        _ensureHostRoomsLoaded();
        _loadCalendar(forceRefresh: true);
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _ensureHostRoomsLoaded() {
    final roomProvider = Provider.of<HostRoomProvider?>(context, listen: false);
    if (roomProvider != null &&
        roomProvider.rooms.isEmpty &&
        !roomProvider.isLoading) {
      roomProvider.fetchRooms(page: 1, pageSize: 50);
    }
  }

  String? get _backendStatusParam {
    if (_statusFilter == 'all') return null;
    return _statusFilter;
  }

  Future<void> _loadList({int page = 1}) async {
    final provider = Provider.of<HostBookingProvider?>(context, listen: false);
    if (provider == null) return;
    await provider.fetchBookings(
      page: page,
      pageSize: 15,
      search: _searchController.text,
      status: _backendStatusParam,
    );
  }

  Future<void> _loadCalendar({bool forceRefresh = false}) async {
    final provider = Provider.of<HostBookingProvider?>(context, listen: false);
    if (provider == null) return;
    await provider.fetchCalendar(
      from: _calendarRange.start,
      to: _calendarRange.end,
      roomId: _selectedRoomId,
      forceRefresh: forceRefresh,
    );
  }

  Future<void> _openBookingDetail(int bookingId) async {
    await context.push('/host/bookings/$bookingId');
    if (!mounted) return;
    if (_mode == _BookingViewMode.calendar) {
      await _loadCalendar(forceRefresh: true);
    } else {
      await _loadList(page: 1);
    }
  }

  Future<void> _pickCalendarRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime(DateTime.now().year + 5),
      initialDateRange: _calendarRange,
      helpText: 'Chọn khoảng ngày xem lịch',
      cancelText: 'Hủy',
      confirmText: 'Áp dụng',
      saveText: 'Áp dụng',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: HostColors.brand,
              onPrimary: Colors.white,
              primaryContainer: HostColors.brandTint,
              onPrimaryContainer: HostColors.brand,
              surface: HostColors.surface,
              onSurface: HostColors.inkPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() {
      _calendarRange = picked;
      _focusedMonth = DateTime(picked.start.year, picked.start.month, 1);
      _selectedCalendarDay = null;
    });
    await _loadCalendar();
  }

  Future<void> _changeFocusedMonth(int deltaMonths) async {
    final nextMonth = DateTime(
      _focusedMonth.year,
      _focusedMonth.month + deltaMonths,
      1,
    );
    setState(() {
      _focusedMonth = nextMonth;
      _calendarRange = DateTimeRange(
        start: nextMonth,
        end: DateTime(nextMonth.year, nextMonth.month + 1, 0),
      );
      _selectedCalendarDay = null;
    });
    await _loadCalendar();
  }

  Future<void> _jumpToCurrentMonth() async {
    final now = widget.nowOverride ?? DateTime.now();
    final currentMonth = DateTime(now.year, now.month, 1);
    setState(() {
      _focusedMonth = currentMonth;
      _calendarRange = DateTimeRange(
        start: currentMonth,
        end: DateTime(now.year, now.month + 1, 0),
      );
      _selectedCalendarDay = DateTime(now.year, now.month, now.day);
    });
    await _loadCalendar();
  }

  void _switchMode(_BookingViewMode mode) {
    if (_mode == mode) return;
    setState(() => _mode = mode);
    if (mode == _BookingViewMode.calendar) {
      _ensureHostRoomsLoaded();
      _loadCalendar();
    } else {
      _loadList(page: 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<HostBookingProvider?>(context);

    return Scaffold(
      backgroundColor: HostColors.canvas,
      appBar: const StaylyAppBar(
        title: 'Quản lý đặt phòng',
        automaticallyImplyLeading: false,
      ),
      body: provider == null
          ? const Center(
              child: Text(
                'Chức năng quản lý đặt phòng chưa được khởi tạo.',
                style: TextStyle(color: HostColors.inkSecondary),
              ),
            )
          : Column(
              children: [
                _buildHeaderControls(),
                Expanded(
                  child: _mode == _BookingViewMode.list
                      ? _buildListBody(provider)
                      : _buildCalendarBody(provider),
                ),
              ],
            ),
    );
  }

  Widget _buildHeaderControls() {
    const filters = [
      (key: 'all', label: 'Tất cả'),
      // pending gồm cả đơn chờ khách trả tiền lẫn đơn đã trả chờ chủ nhà xác nhận.
      (key: 'pending', label: 'Chờ xử lý'),
      (key: 'confirmed', label: 'Đã xác nhận'),
      (key: 'checked_in', label: 'Đang lưu trú'),
      (key: 'completed', label: 'Hoàn thành'),
      (key: 'expired', label: 'Hết hạn'),
      (key: 'cancelled', label: 'Đã hủy'),
      (key: 'no_show', label: 'Không đến'),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: HostColors.surface,
        border: Border(bottom: BorderSide(color: HostColors.border)),
      ),
      child: Column(
        children: [
          StaylySegmentedTabs(
            labels: const ['Danh sách', 'Lịch đặt phòng'],
            selectedIndex: _mode.index,
            onChanged: (i) => _switchMode(_BookingViewMode.values[i]),
          ),
          if (_mode == _BookingViewMode.list) ...[
            const SizedBox(height: 10),
            StaylySearchBar(
              controller: _searchController,
              hintText: 'Tìm theo tên khách hoặc tên phòng...',
              onSubmitted: (_) => _loadList(page: 1),
              onClear: () {
                _searchController.clear();
                _loadList(page: 1);
              },
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final item = filters[index];
                  return StaylyFilterChip(
                    label: item.label,
                    selected: _statusFilter == item.key,
                    onSelected: () {
                      if (_statusFilter == item.key) return;
                      setState(() => _statusFilter = item.key);
                      _loadList(page: 1);
                    },
                  );
                },
              ),
            ),
          ] else ...[
            const SizedBox(height: 10),
            _buildRoomFilterRow(),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  tooltip: 'Tháng trước',
                  onPressed: () => _changeFocusedMonth(-1),
                  icon: const Icon(
                    Icons.chevron_left_rounded,
                    color: HostColors.inkPrimary,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tháng ${_focusedMonth.month}, ${_focusedMonth.year}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: HostColors.inkPrimary,
                        ),
                      ),
                      Text(
                        '${formatViDate(_calendarRange.start)} – ${formatViDate(_calendarRange.end)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                          color: HostColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Tháng sau',
                  onPressed: () => _changeFocusedMonth(1),
                  icon: const Icon(
                    Icons.chevron_right_rounded,
                    color: HostColors.inkPrimary,
                  ),
                ),
                IconButton(
                  tooltip: 'Hôm nay',
                  onPressed: _jumpToCurrentMonth,
                  icon: const Icon(
                    Icons.today_rounded,
                    color: HostColors.brand,
                  ),
                ),
                IconButton(
                  tooltip: 'Chọn khoảng ngày',
                  onPressed: _pickCalendarRange,
                  icon: const Icon(
                    Icons.date_range_rounded,
                    color: HostColors.brand,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRoomFilterRow() {
    final roomProvider = Provider.of<HostRoomProvider?>(context);
    final rooms = roomProvider?.rooms ?? const <RoomModel>[];
    if (rooms.isEmpty && _selectedRoomId == null) {
      return const SizedBox.shrink();
    }

    final validSelection =
        _selectedRoomId == null || rooms.any((r) => r.id == _selectedRoomId);
    final dropdownValue = validSelection ? _selectedRoomId : null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: HostColors.canvas,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: HostColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.meeting_room_outlined,
            size: 16,
            color: HostColors.brand,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int?>(
                key: const ValueKey('host_calendar_room_filter'),
                value: dropdownValue,
                isExpanded: true,
                isDense: true,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: HostColors.inkPrimary,
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Tất cả phòng của bạn'),
                  ),
                  for (final room in rooms)
                    DropdownMenuItem<int?>(
                      value: room.id,
                      child: Text(
                        room.tenPhong,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (nextRoomId) {
                  setState(() {
                    _selectedRoomId = nextRoomId;
                    _selectedCalendarDay = null;
                  });
                  _loadCalendar(forceRefresh: true);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListBody(HostBookingProvider provider) {
    if (provider.isLoading && provider.bookings.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: HostColors.brand),
      );
    }

    if (provider.errorMessage != null && provider.bookings.isEmpty) {
      return StaylyErrorView(
        title: 'Không tải được đơn đặt phòng',
        message: provider.errorMessage!,
        onRetry: () => _loadList(page: provider.page),
      );
    }

    final items = provider.bookings;

    return RefreshIndicator(
      color: HostColors.brand,
      onRefresh: () => _loadList(page: provider.page),
      child: items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 32),
                StaylyEmptyView(
                  icon: Icons.event_busy_outlined,
                  title: 'Chưa có đơn đặt phòng phù hợp',
                  description: 'Thử đổi trạng thái hoặc từ khóa tìm kiếm.',
                ),
              ],
            )
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  HostBookingCard(
                    booking: items[i],
                    onTap: () => _openBookingDetail(items[i].id),
                  ),
                  if (i < items.length - 1) const SizedBox(height: 10),
                ],
                if (provider.totalPage > 1) ...[
                  const SizedBox(height: 16),
                  StaylyPagination(
                    page: provider.page,
                    totalPage: provider.totalPage,
                    isLoading: provider.isLoading,
                    onPageChanged: (page) => _loadList(page: page),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _buildCalendarBody(HostBookingProvider provider) {
    final calendarError =
        provider.calendarErrorMessage ?? provider.errorMessage;
    if (provider.isLoadingCalendar && provider.calendarBookings.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: HostColors.brand),
      );
    }

    if (calendarError != null && provider.calendarBookings.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 40,
                color: HostColors.danger,
              ),
              const SizedBox(height: 10),
              Text(
                calendarError,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => _loadCalendar(forceRefresh: true),
                style: FilledButton.styleFrom(
                  backgroundColor: HostColors.brand,
                ),
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    final calendarItems = provider.calendarBookings
        .where(HostBookingCalendar.isCalendarVisibleBooking)
        .toList(growable: false);
    final calendarTotalAmount = calendarItems.fold<double>(
      0,
      (sum, booking) => sum + booking.displayAmount,
    );
    final displayedItems = _selectedCalendarDay == null
        ? calendarItems
        : calendarItems
              .where(
                (booking) => HostBookingCalendar.bookingTouchesDay(
                  booking,
                  _selectedCalendarDay!,
                ),
              )
              .toList(growable: false);

    return RefreshIndicator(
      color: HostColors.brand,
      onRefresh: () => _loadCalendar(forceRefresh: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          if (provider.isLoadingCalendar)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: LinearProgressIndicator(
                minHeight: 2.5,
                color: HostColors.brand,
                backgroundColor: HostColors.brandTint,
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: HostColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: HostColors.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.event_note_rounded,
                  size: 18,
                  color: HostColors.brand,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${calendarItems.length} đơn trong khoảng lịch',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: HostColors.inkPrimary,
                    ),
                  ),
                ),
                if (calendarTotalAmount > 0)
                  Text(
                    formatVnd(calendarTotalAmount),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: HostColors.brand,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          HostBookingCalendar(
            focusedMonth: _focusedMonth,
            nowOverride: widget.nowOverride,
            bookings: calendarItems,
            selectedDay: _selectedCalendarDay,
            onSelectDay: (day) {
              final dayBookings = calendarItems
                  .where(
                    (booking) =>
                        HostBookingCalendar.bookingTouchesDay(booking, day),
                  )
                  .toList(growable: false);
              final isToggleOff =
                  _selectedCalendarDay != null &&
                  HostBookingCalendar.isSameDay(_selectedCalendarDay!, day);
              setState(() {
                _selectedCalendarDay = isToggleOff ? null : day;
              });
              if (!isToggleOff && dayBookings.isNotEmpty) {
                showHostDayBookingsSheet(
                  context,
                  day: day,
                  bookings: dayBookings,
                  onOpenBookingDetail: (booking) =>
                      _openBookingDetail(booking.id),
                );
              }
            },
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  _selectedCalendarDay != null
                      ? 'Lịch ngày ${formatViDate(_selectedCalendarDay!)} (${displayedItems.length} đơn)'
                      : 'Danh sách đơn trên lịch (${displayedItems.length})',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: HostColors.inkPrimary,
                  ),
                ),
              ),
              if (_selectedCalendarDay != null && displayedItems.isNotEmpty)
                TextButton(
                  onPressed: () => showHostDayBookingsSheet(
                    context,
                    day: _selectedCalendarDay!,
                    bookings: displayedItems,
                    onOpenBookingDetail: (booking) =>
                        _openBookingDetail(booking.id),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: HostColors.brand,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text(
                    'Xem nhanh',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (_selectedCalendarDay != null)
                TextButton(
                  onPressed: () => setState(() => _selectedCalendarDay = null),
                  style: TextButton.styleFrom(
                    foregroundColor: HostColors.brand,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text(
                    'Xem tất cả',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (displayedItems.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: HostColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: HostColors.border),
              ),
              child: Text(
                _selectedCalendarDay != null
                    ? 'Không có đơn đặt phòng nào trong ngày ${formatViDate(_selectedCalendarDay!)}.'
                    : 'Không có lịch đặt phòng trong khoảng ${formatViDate(_calendarRange.start)} – ${formatViDate(_calendarRange.end)}.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: HostColors.inkSecondary,
                ),
              ),
            )
          else
            for (var i = 0; i < displayedItems.length; i++) ...[
              HostBookingCard(
                booking: displayedItems[i],
                onTap: () => _openBookingDetail(displayedItems[i].id),
              ),
              if (i < displayedItems.length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}
