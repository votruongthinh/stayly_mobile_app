import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/providers/comment/comment_provider.dart';
import 'package:app_stayly/providers/room/room_provider.dart';
import 'package:app_stayly/widgets/comment/room_comment_section.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/favorite/favorite_button.dart';
import 'package:app_stayly/widgets/room/room_amenities_section.dart';
import 'package:app_stayly/widgets/room/room_booking_bar.dart';
import 'package:app_stayly/widgets/room/room_booking_section.dart';
import 'package:app_stayly/widgets/room/room_image_gallery.dart';
import 'package:app_stayly/widgets/room/room_info_section.dart';
import 'package:app_stayly/widgets/room/room_policy_section.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class RoomDetailScreen extends StatefulWidget {
  const RoomDetailScreen({super.key, required this.roomId, this.initialRoom});

  final int roomId;
  final RoomModel? initialRoom;

  @override
  State<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends State<RoomDetailScreen> {
  final DateFormat _shortDateTimeFormat = DateFormat('dd/MM HH:mm');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _initializeDetailScreen();
    });
  }

  Future<void> _initializeDetailScreen({bool forceRefresh = false}) async {
    final roomProvider = Provider.of<RoomProvider?>(context, listen: false);
    final commentProvider = Provider.of<CommentProvider?>(
      context,
      listen: false,
    );
    final bookingProvider = Provider.of<BookingProvider?>(
      context,
      listen: false,
    );

    commentProvider?.fetchComments(widget.roomId, forceRefresh: forceRefresh);

    final seedRoom = widget.initialRoom ?? roomProvider?.selectedRoom;
    if (seedRoom != null && seedRoom.id == widget.roomId) {
      bookingProvider?.initForRoom(seedRoom, forceRefresh: true);
    }

    if (roomProvider != null) {
      await roomProvider.fetchRoomById(
        widget.roomId,
        initialRoom: widget.initialRoom,
        forceRefresh: forceRefresh,
      );
    }

    if (!mounted) return;
    final resolvedRoom =
        (roomProvider?.selectedRoom?.id == widget.roomId
            ? roomProvider?.selectedRoom
            : null) ??
        widget.initialRoom;
    if (resolvedRoom != null && resolvedRoom.id == widget.roomId) {
      bookingProvider?.initForRoom(
        resolvedRoom,
        forceRefresh: seedRoom == null ? true : forceRefresh,
      );
    } else if (widget.roomId > 0) {
      bookingProvider?.fetchRoomAvailability(widget.roomId, forceRefresh: true);
    }
  }

  void _handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  bool _isOpeningBooking = false;

  /// Chặn bấm đôi: đang tải lịch hoặc màn xác nhận đang mở thì bỏ qua các lần bấm sau.
  Future<void> _handleBookingPressed(
    BuildContext context,
    RoomModel room,
  ) async {
    if (_isOpeningBooking) return;
    _isOpeningBooking = true;
    try {
      await _openBookingFlow(context, room);
    } finally {
      _isOpeningBooking = false;
    }
  }

  Future<void> _openBookingFlow(BuildContext context, RoomModel room) async {
    final auth = context.read<AuthProvider>();
    final bookingProvider = context.read<BookingProvider>();
    final messenger = ScaffoldMessenger.of(context);

    if (!auth.isAuthenticated || auth.user == null) {
      messenger.showStaylySnackBar('Vui lòng đăng nhập để đặt phòng lưu trú.');
      return;
    }

    if (!auth.user!.isUser) {
      messenger.showStaylySnackBar(
        'Chỉ tài khoản khách lưu trú (USER) mới được phép đặt phòng.',
      );
      return;
    }

    if (bookingProvider.hasCurrentScheduleIssue) {
      final picked = await openRoomAvailabilityCalendar(
        context,
        room: room,
        bookingProvider: bookingProvider,
      );

      if (picked == null || !context.mounted) return;
      final rangeError = bookingProvider.setDateRange(picked.start, picked.end);
      if (rangeError != null) {
        messenger.showStaylySnackBar(
          rangeError,
          type: StaylySnackBarType.error,
        );
        return;
      }
    }

    // Lịch trong bộ nhớ có thể cũ tới 20 giây: lấy lịch mới để báo giữ chỗ/trùng ngay tại đây.
    await bookingProvider.fetchRoomAvailability(room.id, forceRefresh: true);
    if (!context.mounted) return;
    final draft = bookingProvider.buildDraftForRoom(room);
    if (draft == null) {
      final error =
          bookingProvider.errorMessage ??
          'Thông tin đặt phòng chưa hợp lệ. Vui lòng kiểm tra lại.';
      messenger.showStaylySnackBar(error, type: StaylySnackBarType.error);
      return;
    }

    if (!context.mounted) return;
    await context.push('/home/room/${room.id}/booking-confirm', extra: draft);
    if (!context.mounted) return;
    bookingProvider.fetchRoomAvailability(room.id, forceRefresh: true);
  }

  @override
  Widget build(BuildContext context) {
    final roomProvider = Provider.of<RoomProvider?>(context);
    final commentProvider = Provider.of<CommentProvider?>(
      context,
      listen: false,
    );
    final bookingProvider = Provider.of<BookingProvider?>(context);

    final selected = roomProvider?.selectedRoom;
    final room = (selected != null && selected.id == widget.roomId)
        ? selected
        : widget.initialRoom;
    final isLoading = roomProvider?.isLoadingDetail ?? false;
    final errorMessage = roomProvider?.detailErrorMessage;

    final isSameRoomBooking = bookingProvider?.currentRoomId == widget.roomId;
    final selectedRoomType = (room != null && room.isHotel && isSameRoomBooking)
        ? bookingProvider?.selectedRoomType
        : null;
    final roomQuantity = (selectedRoomType != null && isSameRoomBooking)
        ? (bookingProvider?.roomQuantity ?? 1)
        : 1;
    final totalNights = isSameRoomBooking
        ? (bookingProvider?.totalNights ?? 0)
        : 0;
    final totalPrice = (room != null && totalNights > 0)
        ? bookingProvider!.calculateEstimatedBreakdown(room).total
        : null;
    final hasRoomScheduleSelected =
        isSameRoomBooking &&
        bookingProvider?.checkIn != null &&
        bookingProvider?.checkOut != null;
    final hasScheduleError =
        hasRoomScheduleSelected &&
        (bookingProvider?.hasCurrentScheduleIssue ?? false);
    final roomTypePrefix = selectedRoomType != null
        ? '${selectedRoomType.tenLoaiPhong}${roomQuantity > 1 ? ' × $roomQuantity' : ''} · '
        : '';
    final dateSubtitle = (hasRoomScheduleSelected)
        ? '$roomTypePrefix${_shortDateTimeFormat.format(bookingProvider!.checkIn!)} - ${_shortDateTimeFormat.format(bookingProvider.checkOut!)} · ${formatGuestBreakdownSummary(totalGuests: bookingProvider.guestCount, adultsCount: bookingProvider.adultsCount, childrenCount: bookingProvider.childrenCount, childAges: bookingProvider.childrenAges.whereType<int>().toList(growable: false), petsCount: bookingProvider.petsCount)}'
        : (selectedRoomType != null
              ? '${selectedRoomType.tenLoaiPhong}${roomQuantity > 1 ? ' × $roomQuantity phòng' : ''}'
              : null);
    final effectiveBarPrice = (room != null)
        ? (isSameRoomBooking && bookingProvider != null
              ? bookingProvider.effectiveNightlyPrice(room)
              : room.giaTien)
        : 0.0;
    final formattedBarPrice = (room != null)
        ? formatRoomNightlyPriceLabel(
            room,
            effectiveBarPrice,
            selectedRoomType: selectedRoomType,
          )
        : '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StaylyAppBar(
        title: room?.tenPhong ?? 'Chi tiết phòng',
        leading: IconButton(
          tooltip: 'Quay lại',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => _handleBack(context),
        ),
        actions: [
          if (widget.roomId > 0)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: FavoriteButton(
                roomId: widget.roomId,
                room: room,
                size: 22,
                showBackground: false,
                inactiveIconColor: AppColors.textPrimary,
              ),
            ),
        ],
      ),
      body: _buildBody(
        room: room,
        isLoading: isLoading,
        errorMessage: errorMessage,
        roomProvider: roomProvider,
        commentProvider: commentProvider,
        bookingProvider: bookingProvider,
      ),
      bottomNavigationBar: room != null
          ? RoomBookingBar(
              formattedPrice: formattedBarPrice,
              totalNights: totalNights,
              formattedTotalPrice: totalPrice != null
                  ? formatVnd(totalPrice)
                  : null,
              dateRangeSubtitle: dateSubtitle,
              hasScheduleError: hasScheduleError,
              isDisabled: room.isHotel && !room.hasActiveRoomTypes,
              disabledLabel: 'Chưa mở bán',
              onBookPressed: () => _handleBookingPressed(context, room),
            )
          : null,
    );
  }

  Widget _buildBody({
    required RoomModel? room,
    required bool isLoading,
    required String? errorMessage,
    required RoomProvider? roomProvider,
    required CommentProvider? commentProvider,
    required BookingProvider? bookingProvider,
  }) {
    if (room == null && isLoading) {
      return const StaylyLoadingView(
        message: 'Đang tải thông tin chi tiết phòng...',
      );
    }

    if (room == null) {
      return StaylyErrorView(
        title: 'Không thể tải thông tin phòng',
        message: errorMessage ?? 'Không tìm thấy thông tin phòng lưu trú.',
        onRetry: () => _initializeDetailScreen(forceRefresh: true),
      );
    }

    final isLoadingHost = isLoading && room.id > 0 && (room.tenChuNha == null);

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        await Future.wait([
          if (roomProvider != null)
            roomProvider.fetchRoomById(
              widget.roomId,
              initialRoom: room,
              forceRefresh: true,
            ),
          if (commentProvider != null)
            commentProvider.fetchComments(widget.roomId, forceRefresh: true),
          if (bookingProvider != null && widget.roomId > 0)
            bookingProvider.fetchRoomAvailability(
              widget.roomId,
              forceRefresh: true,
            ),
        ]);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RoomImageGallery(
              images: room.danhSachHinhAnhTrinhBay,
              roomTitle: room.tenPhong,
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RoomInfoSection(room: room, isLoadingHost: isLoadingHost),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Divider(height: 1),
                  ),

                  Text(
                    room.isHotel ? 'Chọn hạng phòng' : 'Chọn ngày & khách',
                    style: AppTypography.heading3,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  RoomBookingSection(room: room),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Divider(height: 1),
                  ),

                  RoomAmenitiesSection(room: room),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Divider(height: 1),
                  ),

                  RoomLocationSection(room: room),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Divider(height: 1),
                  ),

                  RoomCommentSection(
                    roomId: widget.roomId,
                    roomTitle: room.tenPhong,
                  ),

                  if ((room.tenChuNha != null &&
                          room.tenChuNha!.trim().isNotEmpty) ||
                      isLoadingHost) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Divider(height: 1),
                    ),
                    RoomHostedBySection(
                      room: room,
                      isLoadingHost: isLoadingHost,
                    ),
                  ],

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Divider(height: 1),
                  ),
                  RoomPolicySection(room: room),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
