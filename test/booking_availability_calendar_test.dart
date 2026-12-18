import 'package:app_stayly/core/theme/app_theme.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/host/host_booking_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/providers/host/host_booking_provider.dart';
import 'package:app_stayly/screens/booking/booking_availability_calendar_screen.dart';
import 'package:app_stayly/services/booking_service.dart';
import 'package:app_stayly/widgets/host/host_booking_calendar.dart';
import 'package:app_stayly/widgets/host/host_guest_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeAvailabilityBookingService extends BookingService {
  _FakeAvailabilityBookingService({
    this.availabilityQueue = const [],
    this.hostCalendarItems = const [],
  });

  final List<RoomAvailabilityResult> availabilityQueue;
  final List<HostBookingModel> hostCalendarItems;
  int availabilityCalls = 0;
  int hostCalendarCalls = 0;
  int? lastHostCalendarRoomId;

  @override
  Future<RoomAvailabilityResult> getRoomAvailabilityDetail(
    int roomId, {
    int? loaiPhongId,
    DateTime? checkIn,
    DateTime? checkOut,
  }) async {
    availabilityCalls++;
    if (availabilityQueue.isEmpty) {
      return const RoomAvailabilityResult();
    }
    final idx = (availabilityCalls - 1).clamp(0, availabilityQueue.length - 1);
    return availabilityQueue[idx];
  }

  @override
  Future<List<HostBookingModel>> getHostBookingCalendar({
    required DateTime from,
    required DateTime to,
    int? roomId,
  }) async {
    hostCalendarCalls++;
    lastHostCalendarRoomId = roomId;
    if (roomId != null && roomId > 0) {
      return hostCalendarItems
          .where((b) => b.roomId == roomId)
          .toList(growable: false);
    }
    return hostCalendarItems;
  }
}

RoomModel _room({int id = 11, String name = 'Villa Đà Lạt'}) => RoomModel(
  id: id,
  tenPhong: name,
  phongNgu: 2,
  khach: 4,
  giuong: 2,
  phongTam: 2,
  moTa: 'Không gian yên tĩnh',
  giaTien: 1200000,
  mayGiat: true,
  banLa: false,
  tiVi: true,
  dieuHoa: true,
  wifi: true,
  bep: true,
  doXe: true,
  hoBoi: false,
  viTriId: 1,
  hostId: 3,
  loaiHinhId: 1,
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
  trangThai: 'approved',
);

HostBookingModel _hostBooking({
  required int id,
  required int roomId,
  required String roomName,
  required String guestName,
  String? guestAvatar,
  required DateTime checkIn,
  required DateTime checkOut,
  required String status,
  bool isPaid = false,
  DateTime? holdExpiresAt,
  double totalAmount = 2400000,
}) {
  return HostBookingModel.fromJson({
    'id': id,
    'ma_phong': roomId,
    'ma_nguoi_dat': 100 + id,
    'ngay_den': checkIn.toUtc().toIso8601String(),
    'ngay_di': checkOut.toUtc().toIso8601String(),
    'so_luong_khach': 2,
    'so_nguoi_lon': 2,
    'so_tre_em': 0,
    'so_thu_cung': 0,
    'tong_tien': totalAmount,
    'trang_thai': status,
    if (holdExpiresAt != null)
      'hold_expires_at': holdExpiresAt.toUtc().toIso8601String(),
    'Phong': {
      'id': roomId,
      'ten_phong': roomName,
      'gia_tien': 1200000,
      'vi_tri_Id': 1,
      'host_id': 3,
      'loai_hinh_id': 1,
      'createdAt': '2026-01-01T00:00:00.000Z',
      'updatedAt': '2026-01-01T00:00:00.000Z',
    },
    'NguoiDung': {
      'id': 100 + id,
      'name': guestName,
      'email': 'guest$id@stayly.vn',
      'phone': '090900000$id',
      'avatar': guestAvatar,
    },
    'ThanhToan': isPaid
        ? [
            {
              'id': 500 + id,
              'dat_phong_id': id,
              'ma_nguoi_dung': 100 + id,
              'so_tien': totalAmount,
              'phuong_thuc': 'MOCK_BANK',
              'trang_thai': 'PAID',
            },
          ]
        : const [],
  });
}

void main() {
  final fixedNow = DateTime(2026, 11, 20, 9, 0);

  void configurePhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('Booking Availability Calendar — 12 kịch bản bắt buộc', () {
    testWidgets(
      '1. Phòng hoàn toàn trống cho phép chọn ngày nhận/trả mượt mà',
      (tester) async {
        configurePhoneViewport(tester);
        DateTimeRange? confirmed;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () async {
                      confirmed = await openBookingAvailabilityCalendar(
                        context,
                        roomTitle: 'Villa Đà Lạt',
                        nowOverride: fixedNow,
                      );
                    },
                    child: const Text('Mở lịch'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Mở lịch'));
        await tester.pumpAndSettle();

        expect(find.text('Còn trống'), findsOneWidget);
        expect(find.text('Trống'), findsWidgets);

        await tester.tap(find.byKey(const ValueKey('booking_cal_2026-11-24')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('booking_cal_2026-11-27')));
        await tester.pumpAndSettle();

        expect(find.text('Xác nhận (3 đêm)'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('booking_cal_confirm_btn')));
        await tester.pumpAndSettle();

        expect(confirmed, isNotNull);
        expect(confirmed!.start, DateTime(2026, 11, 24));
        expect(confirmed!.end, DateTime(2026, 11, 27));
      },
    );

    testWidgets(
      '2 & 11. Phòng có 1 booking xác nhận (BOOKED): hiện Đã đặt, chạm vào báo lý do và tuyệt đối không lộ PII',
      (tester) async {
        configurePhoneViewport(tester);

        final booked = BookingUnavailableRange.fromJson({
          'ngay_den': DateTime(2026, 11, 28, 14, 0).toUtc().toIso8601String(),
          'ngay_di': DateTime(2026, 11, 30, 12, 0).toUtc().toIso8601String(),
          'loai_chan': 'BOOKED',
          'hold_expires_at': null,
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: BookingAvailabilityCalendarScreen(
              roomTitle: 'Villa Đà Lạt',
              unavailableRanges: [booked],
              nowOverride: fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final day28 = find.byKey(const ValueKey('booking_cal_2026-11-28'));
        final day29 = find.byKey(const ValueKey('booking_cal_2026-11-29'));
        final day30 = find.byKey(const ValueKey('booking_cal_2026-11-30'));
        expect(
          find.descendant(of: day28, matching: find.text('Đã đặt')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: day29, matching: find.text('Đã đặt')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: day30, matching: find.text('Trống')),
          findsOneWidget,
        );

        await tester.tap(day29);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('booking_cal_notice_banner')),
          findsOneWidget,
        );
        expect(
          find.textContaining('29/11/2026 đã có khách đặt'),
          findsOneWidget,
        );
        expect(find.textContaining('30/11/2026'), findsOneWidget);
        expect(find.byType(HostGuestAvatar), findsNothing);
        expect(find.textContaining('@'), findsNothing);
        expect(find.textContaining('Mã #'), findsNothing);
      },
    );

    testWidgets(
      '3, 4 & 5. Nhiều booking liên tiếp, chờ thanh toán (HOLD) có thời hạn giữ chỗ và tự giải phóng khi hết hạn',
      (tester) async {
        configurePhoneViewport(tester);

        final holdExpiry = DateTime(2026, 11, 20, 9, 15);
        final confirmedRange = BookingUnavailableRange.fromJson({
          'ngay_den': DateTime(2026, 11, 24, 14, 0).toUtc().toIso8601String(),
          'ngay_di': DateTime(2026, 11, 26, 12, 0).toUtc().toIso8601String(),
          'loai_chan': 'BOOKED',
        });
        final holdRange = BookingUnavailableRange.fromJson({
          'ngay_den': DateTime(2026, 11, 26, 14, 0).toUtc().toIso8601String(),
          'ngay_di': DateTime(2026, 11, 28, 12, 0).toUtc().toIso8601String(),
          'loai_chan': 'HOLD',
          'hold_expires_at': holdExpiry.toUtc().toIso8601String(),
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: BookingAvailabilityCalendarScreen(
              roomTitle: 'Studio Biển',
              unavailableRanges: [confirmedRange, holdRange],
              nowOverride: fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byKey(const ValueKey('booking_cal_2026-11-24')),
            matching: find.text('Đã đặt'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('booking_cal_2026-11-26')),
            matching: find.text('Giữ chỗ'),
          ),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('booking_cal_2026-11-26')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('đang được giữ phòng tạm thời'),
          findsOneWidget,
        );
        expect(find.textContaining('09:15'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: BookingAvailabilityCalendarScreen(
              roomTitle: 'Studio Biển',
              unavailableRanges: [confirmedRange, holdRange],
              nowOverride: DateTime(2026, 11, 20, 9, 20),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byKey(const ValueKey('booking_cal_2026-11-26')),
            matching: find.text('Trống'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('booking_cal_2026-11-27')),
            matching: find.text('Trống'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '8 & 9. Giao ca check-out/check-in cùng ngày hợp lệ; chọn khoảng xuyên booking bị chặn kèm gợi ý rõ ràng',
      (tester) async {
        configurePhoneViewport(tester);

        final booked = BookingUnavailableRange(
          checkIn: DateTime(2026, 11, 25, 14, 0),
          checkOut: DateTime(2026, 11, 27, 12, 0),
          blockType: BookingAvailabilityBlockType.booked,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: BookingAvailabilityCalendarScreen(
              roomTitle: 'Villa Đà Lạt',
              unavailableRanges: [booked],
              nowOverride: fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('booking_cal_2026-11-23')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('booking_cal_2026-11-28')));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Khoảng ngày đã chọn bị trùng lịch'),
          findsOneWidget,
        );
        expect(find.textContaining('25/11/2026'), findsWidgets);
        final confirmBtn = tester.widget<FilledButton>(
          find.byKey(const ValueKey('booking_cal_confirm_btn')),
        );
        expect(confirmBtn.onPressed, isNull);

        final day25 = find.byKey(const ValueKey('booking_cal_2026-11-25'));
        await tester.ensureVisible(day25);
        await tester.pumpAndSettle();
        await tester.tap(day25);
        await tester.pumpAndSettle();

        expect(find.text('Xác nhận (2 đêm)'), findsOneWidget);
        final confirmEnabled = tester.widget<FilledButton>(
          find.byKey(const ValueKey('booking_cal_confirm_btn')),
        );
        expect(confirmEnabled.onPressed, isNotNull);
      },
    );

    testWidgets(
      '6, 7, 8 & 10. Lịch Chủ nhà: bỏ qua cancelled/expired, tách rõ 2 booking giao ca, hiện Avatar +N và Bottom Sheet chi tiết',
      (tester) async {
        configurePhoneViewport(tester);

        final bookingA = _hostBooking(
          id: 101,
          roomId: 11,
          roomName: 'Villa Đà Lạt',
          guestName: 'Nguyễn Minh An',
          checkIn: DateTime(2026, 11, 24, 14, 0),
          checkOut: DateTime(2026, 11, 26, 12, 0),
          status: 'confirmed',
          isPaid: true,
        );
        final bookingB = _hostBooking(
          id: 102,
          roomId: 11,
          roomName: 'Villa Đà Lạt',
          guestName: 'Trần Thu Hà',
          checkIn: DateTime(2026, 11, 26, 14, 0),
          checkOut: DateTime(2026, 11, 28, 12, 0),
          status: 'pending',
          isPaid: false,
          holdExpiresAt: DateTime(2026, 11, 20, 9, 15),
        );
        final cancelledBooking = _hostBooking(
          id: 103,
          roomId: 11,
          roomName: 'Villa Đà Lạt',
          guestName: 'Khách Đã Hủy',
          checkIn: DateTime(2026, 11, 22, 14, 0),
          checkOut: DateTime(2026, 11, 23, 12, 0),
          status: 'cancelled',
        );
        final expiredBooking = _hostBooking(
          id: 104,
          roomId: 11,
          roomName: 'Villa Đà Lạt',
          guestName: 'Khách Hết Hạn',
          checkIn: DateTime(2026, 11, 29, 14, 0),
          checkOut: DateTime(2026, 11, 30, 12, 0),
          status: 'expired',
        );

        final allBookings = [
          bookingA,
          bookingB,
          cancelledBooking,
          expiredBooking,
        ];

        expect(
          HostBookingCalendar.isCalendarVisibleBooking(
            cancelledBooking,
            now: fixedNow,
          ),
          isFalse,
        );
        expect(
          HostBookingCalendar.isCalendarVisibleBooking(
            expiredBooking,
            now: fixedNow,
          ),
          isFalse,
        );

        int? inspectedBookingId;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Builder(
              builder: (context) => Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: HostBookingCalendar(
                    focusedMonth: DateTime(2026, 11, 1),
                    bookings: allBookings,
                    selectedDay: null,
                    nowOverride: fixedNow,
                    onSelectDay: (day) {
                      final dayBookings = allBookings
                          .where(
                            (b) => HostBookingCalendar.bookingTouchesDay(
                              b,
                              day,
                              now: fixedNow,
                            ),
                          )
                          .toList(growable: false);
                      showHostDayBookingsSheet(
                        context,
                        day: day,
                        bookings: dayBookings,
                        onOpenBookingDetail: (b) => inspectedBookingId = b.id,
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byKey(const ValueKey('host_cal_2026-11-22')),
            matching: find.byType(HostGuestAvatar),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('host_cal_2026-11-29')),
            matching: find.byType(HostGuestAvatar),
          ),
          findsNothing,
        );

        expect(
          find.descendant(
            of: find.byKey(const ValueKey('host_cal_2026-11-24')),
            matching: find.byType(HostGuestAvatar),
          ),
          findsOneWidget,
        );
        final day26 = find.byKey(const ValueKey('host_cal_2026-11-26'));
        expect(
          find.descendant(of: day26, matching: find.byType(HostGuestAvatar)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: day26, matching: find.text('+1')),
          findsOneWidget,
        );

        await tester.tap(day26);
        await tester.pumpAndSettle();

        expect(find.text('Lịch ngày 26/11/2026'), findsOneWidget);
        expect(find.text('Nguyễn Minh An'), findsOneWidget);
        expect(find.text('Trần Thu Hà'), findsOneWidget);
        expect(find.text('Mã #101'), findsOneWidget);
        expect(find.text('Mã #102'), findsOneWidget);
        expect(find.text('Đã xác nhận'), findsOneWidget);
        expect(find.text('Đã thanh toán'), findsOneWidget);
        expect(find.text('Chưa thanh toán'), findsOneWidget);

        await tester.tap(find.text('Xem chi tiết đơn đặt phòng').first);
        await tester.pumpAndSettle();
        expect(inspectedBookingId, 101);
      },
    );

    testWidgets(
      '12. Dữ liệu lịch tự cập nhật sau khi booking & thanh toán thành công, và HostBookingProvider lọc + cache theo phòng',
      (tester) async {
        configurePhoneViewport(tester);

        final fakeService = _FakeAvailabilityBookingService(
          availabilityQueue: [
            const RoomAvailabilityResult(unavailableRanges: []),
            RoomAvailabilityResult(
              unavailableRanges: [
                BookingUnavailableRange(
                  checkIn: DateTime(2026, 11, 24, 14, 0),
                  checkOut: DateTime(2026, 11, 26, 12, 0),
                  blockType: BookingAvailabilityBlockType.booked,
                ),
              ],
            ),
          ],
          hostCalendarItems: [
            _hostBooking(
              id: 201,
              roomId: 11,
              roomName: 'Villa Đà Lạt',
              guestName: 'Khách Phòng 11',
              checkIn: DateTime(2026, 11, 24, 14, 0),
              checkOut: DateTime(2026, 11, 26, 12, 0),
              status: 'confirmed',
              isPaid: true,
            ),
            _hostBooking(
              id: 202,
              roomId: 22,
              roomName: 'Studio Biển',
              guestName: 'Khách Phòng 22',
              checkIn: DateTime(2026, 11, 25, 14, 0),
              checkOut: DateTime(2026, 11, 27, 12, 0),
              status: 'confirmed',
              isPaid: true,
            ),
          ],
        );

        final bookingProvider = BookingProvider(bookingService: fakeService);
        await bookingProvider.initForRoom(_room(id: 11), forceRefresh: true);
        expect(bookingProvider.activeUnavailableRanges(fixedNow), isEmpty);

        await tester.pumpWidget(
          ChangeNotifierProvider<BookingProvider>.value(
            value: bookingProvider,
            child: MaterialApp(
              theme: AppTheme.light,
              home: BookingAvailabilityCalendarScreen(
                roomTitle: 'Villa Đà Lạt',
                listenToBookingProvider: true,
                nowOverride: fixedNow,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byKey(const ValueKey('booking_cal_2026-11-24')),
            matching: find.text('Trống'),
          ),
          findsOneWidget,
        );

        bookingProvider.markDatesAsBooked(
          DateTime(2026, 11, 24, 14, 0),
          DateTime(2026, 11, 26, 12, 0),
          clearSelection: true,
          blockType: BookingAvailabilityBlockType.holding,
          holdExpiresAt: DateTime(2026, 11, 20, 9, 15),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('booking_cal_2026-11-24')),
            matching: find.text('Giữ chỗ'),
          ),
          findsOneWidget,
        );

        await bookingProvider.fetchRoomAvailability(11, forceRefresh: true);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('booking_cal_2026-11-24')),
            matching: find.text('Đã đặt'),
          ),
          findsOneWidget,
        );

        final hostProvider = HostBookingProvider(bookingService: fakeService);
        await hostProvider.fetchCalendar(
          from: DateTime(2026, 11, 1),
          to: DateTime(2026, 11, 30),
          roomId: 11,
        );
        expect(fakeService.lastHostCalendarRoomId, 11);
        expect(hostProvider.calendarBookings, hasLength(1));
        expect(hostProvider.calendarBookings.first.roomId, 11);
        expect(fakeService.hostCalendarCalls, 1);

        await hostProvider.fetchCalendar(
          from: DateTime(2026, 11, 1),
          to: DateTime(2026, 11, 30),
          roomId: 11,
        );
        expect(fakeService.hostCalendarCalls, 1);

        await hostProvider.fetchCalendar(
          from: DateTime(2026, 11, 1),
          to: DateTime(2026, 11, 30),
          roomId: 11,
          forceRefresh: true,
        );
        expect(fakeService.hostCalendarCalls, 2);
      },
    );

    testWidgets(
      '13. Khách sạn nhiều phòng (5 phòng): 1 phòng đang giữ tạm thì khóa ngày với người khác (Giữ chỗ), tự về Trống khi hết hạn giữ chỗ',
      (tester) async {
        configurePhoneViewport(tester);

        final holdExpiry = DateTime(2026, 11, 20, 9, 15);
        final segment = RoomTypeOccupancySegment.fromJson({
          'ngay_den': DateTime(2026, 11, 24, 14, 0).toUtc().toIso8601String(),
          'ngay_di': DateTime(2026, 11, 26, 12, 0).toUtc().toIso8601String(),
          'booked_rooms': 0,
          'holding_rooms': 1,
          'occupied_rooms': 1,
          'remaining_rooms': 0,
          'hold_expires_at': holdExpiry.toUtc().toIso8601String(),
        });
        final holdRange = BookingUnavailableRange.fromJson({
          'ngay_den': DateTime(2026, 11, 24, 14, 0).toUtc().toIso8601String(),
          'ngay_di': DateTime(2026, 11, 26, 12, 0).toUtc().toIso8601String(),
          'loai_chan': 'HOLD',
          'hold_expires_at': holdExpiry.toUtc().toIso8601String(),
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: BookingAvailabilityCalendarScreen(
              roomTitle: 'Hyatt Centric',
              roomTypeName: 'Phòng Tiêu chuẩn (Standard)',
              totalRooms: 5,
              unavailableRanges: [holdRange],
              occupancySegments: [segment],
              nowOverride: fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Hạng phòng: Phòng Tiêu chuẩn (Standard) · Tổng 5 phòng'),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('booking_cal_2026-11-24')),
            matching: find.text('Giữ chỗ'),
          ),
          findsOneWidget,
        );
        expect(find.text('Còn 4/5'), findsNothing);

        await tester.tap(find.byKey(const ValueKey('booking_cal_2026-11-24')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('đang được giữ phòng tạm thời'),
          findsOneWidget,
        );
        expect(find.textContaining('09:15'), findsOneWidget);
        expect(find.textContaining('Bạn vẫn có thể chọn'), findsNothing);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: BookingAvailabilityCalendarScreen(
              key: const ValueKey('expired_hotel_calendar'),
              roomTitle: 'Hyatt Centric',
              roomTypeName: 'Phòng Tiêu chuẩn (Standard)',
              totalRooms: 5,
              unavailableRanges: [holdRange],
              occupancySegments: [segment],
              nowOverride: DateTime(2026, 11, 20, 9, 20),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('booking_cal_2026-11-24')),
            matching: find.text('Trống'),
          ),
          findsOneWidget,
        );
      },
    );
  });

  test(
    'P1-4 – hủy/sửa đơn của phòng đang mở thì tải lại lịch, không xóa trắng đêm đã đặt',
    () async {
      final otherGuestRange = BookingUnavailableRange(
        checkIn: DateTime(2027, 1, 10, 14),
        checkOut: DateTime(2027, 1, 12, 12),
      );
      final service = _CancelUpdateBookingService(
        availabilityQueue: [
          RoomAvailabilityResult(unavailableRanges: [otherGuestRange]),
        ],
      );
      final provider = BookingProvider(bookingService: service);
      await provider.initForRoom(_room(id: 11), forceRefresh: true);
      expect(provider.unavailableRanges, hasLength(1));

      await provider.cancelBookingWithResult(1);
      await Future<void>.delayed(Duration.zero);
      expect(service.availabilityCalls, 2);
      expect(provider.unavailableRanges, hasLength(1));

      await provider.updateBooking(1, petsCount: 0);
      await Future<void>.delayed(Duration.zero);
      expect(service.availabilityCalls, 3);
      expect(provider.unavailableRanges, hasLength(1));
    },
  );
}

class _CancelUpdateBookingService extends _FakeAvailabilityBookingService {
  _CancelUpdateBookingService({super.availabilityQueue});

  static final _booking = BookingModel.fromJson({
    'id': 1,
    'ma_phong': 11,
    'trang_thai': 'cancelled',
  });

  @override
  Future<BookingModel> cancelBooking(int bookingId, {String? reason}) async =>
      _booking;

  @override
  Future<BookingModel> updateBooking(
    int bookingId, {
    int? roomTypeId,
    int? roomQuantity,
    DateTime? checkIn,
    DateTime? checkOut,
    int? adultsCount,
    int? childrenCount,
    List<int>? childAges,
    int? petsCount,
  }) async => _booking;
}
