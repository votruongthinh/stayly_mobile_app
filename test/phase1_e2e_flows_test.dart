import 'dart:convert';

import 'package:app_stayly/core/utils/local_storage.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/host/host_booking_model.dart';
import 'package:app_stayly/models/payment/payment_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/providers/comment/comment_provider.dart';
import 'package:app_stayly/providers/favorite/favorite_provider.dart';
import 'package:app_stayly/providers/host/host_booking_provider.dart';
import 'package:app_stayly/providers/host/host_room_provider.dart';
import 'package:app_stayly/providers/location/location_provider.dart';
import 'package:app_stayly/providers/payment/payment_provider.dart';
import 'package:app_stayly/providers/profile/profile_provider.dart';
import 'package:app_stayly/providers/room/room_provider.dart';
import 'package:app_stayly/screens/booking/booking_confirmation_screen.dart';
import 'package:app_stayly/screens/booking/payment_screen.dart';
import 'package:app_stayly/screens/home/profile_screen.dart';
import 'package:app_stayly/screens/host/host_booking_detail_screen.dart';
import 'package:app_stayly/screens/host/host_room_form_screen.dart';
import 'package:app_stayly/screens/room/room_detail_screen.dart';
import 'package:app_stayly/widgets/host/host_pending_actions_section.dart';
import 'package:app_stayly/widgets/room/room_booking_section.dart';
import 'package:app_stayly/widgets/room/room_policy_section.dart';
import 'package:app_stayly/widgets/trip/trip_card.dart';
import 'package:app_stayly/widgets/trip/trip_detail_modal.dart';
import 'package:app_stayly/widgets/trip/trip_invoice_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

final _hostDetailNow = DateTime(2026, 12, 1, 9);

http.Response _okUtf8(Object data, {int statusCode = 200}) {
  final bytes = utf8.encode(
    jsonEncode({'status': 'success', 'statusCode': statusCode, 'data': data}),
  );
  return http.Response.bytes(
    bytes,
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

RoomModel _makeRoom({
  int id = 10,
  String name = 'Villa Thú Cưng',
  bool choPhepThuCung = true,
  int soThuCungToiDa = 2,
}) {
  return RoomModel(
    id: id,
    tenPhong: name,
    khach: 4,
    phongNgu: 2,
    giuong: 2,
    phongTam: 1,
    moTa: 'Phòng thân thiện gia đình',
    giaTien: 1000000,
    wifi: true,
    dieuHoa: true,
    choPhepThuCung: choPhepThuCung,
    soThuCungToiDa: soThuCungToiDa,
    viTriId: 1,
    hostId: 3,
    loaiHinhId: 1,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
    trangThai: 'approved',
  );
}

BookingModel _makeUserBooking({
  int id = 41,
  String status = 'confirmed',
  DateTime? checkIn,
  DateTime? checkOut,
  DateTime? createdAt,
  int adults = 2,
  int children = 2,
  List<int> childAges = const [0, 12],
  int pets = 2,
  List<Map<String, dynamic>> payments = const [],
}) {
  final start = checkIn ?? DateTime(2026, 12, 20, 14, 0);
  final end = checkOut ?? DateTime(2026, 12, 22, 12, 0);
  return BookingModel.fromJson({
    'id': id,
    'ma_phong': 10,
    'ngay_den': start.toUtc().toIso8601String(),
    'ngay_di': end.toUtc().toIso8601String(),
    'so_luong_khach': adults + children,
    'so_nguoi_lon': adults,
    'so_tre_em': children,
    'so_thu_cung': pets,
    'do_tuoi_tre_em': childAges,
    'gia_don_vi': 1000000,
    'tong_tien': 2000000,
    'ma_nguoi_dat': 2,
    'trang_thai': status,
    'createdAt': (createdAt ?? DateTime.utc(2026, 11, 1, 10))
        .toUtc()
        .toIso8601String(),
    'Phong': {
      'id': 10,
      'ten_phong': 'Villa Thú Cưng Đà Lạt',
      'gia_tien': 1000000,
      'vi_tri_Id': 1,
      'host_id': 3,
      'loai_hinh_id': 2,
      'cho_phep_thu_cung': true,
      'so_thu_cung_toi_da': 2,
    },
    'ThanhToan': payments,
  });
}

HostBookingModel _makeHostBooking({
  int id = 50,
  String status = 'pending',
  DateTime? checkIn,
  DateTime? checkOut,
  int adults = 2,
  int children = 0,
  List<int> childAges = const [],
  int pets = 0,
  List<Map<String, dynamic>> payments = const [],
}) {
  final start = checkIn ?? DateTime(2026, 12, 20, 14, 0);
  final end = checkOut ?? DateTime(2026, 12, 22, 12, 0);
  return HostBookingModel.fromJson({
    'id': id,
    'ma_phong': 10,
    'ma_nguoi_dat': 2,
    'ngay_den': start.toUtc().toIso8601String(),
    'ngay_di': end.toUtc().toIso8601String(),
    'so_luong_khach': adults + children,
    'so_nguoi_lon': adults,
    'so_tre_em': children,
    'so_thu_cung': pets,
    'do_tuoi_tre_em': childAges,
    'gia_don_vi': 1000000,
    'tong_tien': 2000000,
    'trang_thai': status,
    'createdAt': '2026-11-10T09:00:00.000Z',
    'Phong': {
      'id': 10,
      'ten_phong': 'Villa Thú Cưng Đà Lạt',
      'gia_tien': 1000000,
      'vi_tri_Id': 1,
      'host_id': 3,
      'loai_hinh_id': 2,
      'cho_phep_thu_cung': true,
      'so_thu_cung_toi_da': 2,
    },
    'NguoiDung': {
      'id': 2,
      'name': 'Trần Minh Khách',
      'email': 'khach@stayly.vn',
      'phone': '0912345678',
      'avatar': null,
    },
    'ThanhToan': payments,
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      accessTokenKey: 'access-token',
      refreshTokenKey: 'refresh-token',
      onboardingCompleteKey: 'true',
    });
  });

  group('Phase 1 P0–P3 Regression & E2E Widget Flows', () {
    test(
      'RoomModel.enrichFrom preserves choPhepThuCung and soThuCungToiDa (P0-4)',
      () {
        final partialFavoriteRoom = RoomModel.fromJson({
          'id': 10,
          'ten_phong': 'Phòng Yêu Thích',
          'gia_tien': 800000,
          'vi_tri_Id': 1,
          'host_id': 3,
          'loai_hinh_id': 1,
        });
        final fullRoom = _makeRoom(
          id: 10,
          choPhepThuCung: true,
          soThuCungToiDa: 3,
        );

        final merged = partialFavoriteRoom.enrichFrom(fullRoom: fullRoom);
        expect(merged.choPhepThuCung, isTrue);
        expect(merged.soThuCungToiDa, 3);

        final selfPreserved = fullRoom.enrichFrom(fallbackTenViTri: 'Quận 1');
        expect(selfPreserved.choPhepThuCung, isTrue);
        expect(selfPreserved.soThuCungToiDa, 3);
      },
    );

    testWidgets(
      'HostRoomFormScreen wraps SwitchListTile.adaptive in Material and submits pet policy (P0-1 & P3-14)',
      (tester) async {
        String? capturedBody;
        final client = MockClient((req) async {
          if (req.url.path.endsWith('/locations')) {
            return _okUtf8({
              'items': [
                {
                  'id': 1,
                  'ten_vi_tri': 'Quận 1',
                  'tinh_thanh': 'TP.HCM',
                  'quoc_gia': 'Việt Nam',
                },
              ],
            });
          }
          if (req.url.path.endsWith('/room/business-types')) {
            return _okUtf8({
              'items': [
                {'id': 1, 'ten_loai': 'Villa'},
              ],
            });
          }
          if (req.url.path.endsWith('/room') && req.method == 'POST') {
            capturedBody = req.body;
            return _okUtf8({
              'id': 88,
              'ten_phong': 'Villa Pet Test',
              'khach': 2,
              'phong_ngu': 1,
              'giuong': 1,
              'phong_tam': 1,
              'mo_ta': 'Rộng rãi cho thú cưng',
              'gia_tien': 1500000,
              'cho_phep_thu_cung': true,
              'so_thu_cung_toi_da': 2,
              'vi_tri_Id': 1,
              'host_id': 3,
              'loai_hinh_id': 1,
              'trang_thai': 'approved',
              'createdAt': '2026-11-18T00:00:00.000Z',
              'updatedAt': '2026-11-18T00:00:00.000Z',
            }, statusCode: 201);
          }
          return http.Response('Not found: ${req.url.path}', 404);
        });

        await http.runWithClient(() async {
          final roomProvider = HostRoomProvider();
          final locationProvider = LocationProvider();
          final router = GoRouter(
            initialLocation: '/host/rooms/create',
            routes: [
              GoRoute(
                path: '/host/rooms/create',
                builder: (_, _) => const HostRoomFormScreen(),
              ),
              GoRoute(
                path: '/host/rooms/:id',
                builder: (_, state) => Scaffold(
                  body: Text('CREATED_ROOM_${state.pathParameters['id']}'),
                ),
              ),
            ],
          );

          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<HostRoomProvider>.value(
                  value: roomProvider,
                ),
                ChangeNotifierProvider<LocationProvider>.value(
                  value: locationProvider,
                ),
              ],
              child: MaterialApp.router(routerConfig: router),
            ),
          );
          await tester.pumpAndSettle();

          await tester.enterText(
            find.widgetWithText(TextFormField, 'Tên phòng *'),
            'Villa Pet Test',
          );
          await tester.enterText(
            find.widgetWithText(TextFormField, 'Giá mỗi đêm (VNĐ) *'),
            '1500000',
          );
          await tester.enterText(
            find.widgetWithText(TextFormField, 'Mô tả phòng *'),
            'Rộng rãi cho thú cưng',
          );

          final petSwitch = find.text('Cho phép mang theo thú cưng');
          await tester.scrollUntilVisible(
            petSwitch,
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(petSwitch);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final maxPetsField = find.widgetWithText(
            TextFormField,
            'Số thú cưng tối đa *',
          );
          await tester.scrollUntilVisible(
            maxPetsField,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          expect(maxPetsField, findsOneWidget);
          await tester.enterText(maxPetsField, '2');

          final createButton = find.text('Tạo phòng');
          await tester.scrollUntilVisible(
            createButton,
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.tap(createButton);
          await tester.pumpAndSettle();

          expect(capturedBody, isNotNull);
          expect(capturedBody, contains('name="cho_phep_thu_cung"'));
          expect(capturedBody, contains('true'));
          expect(capturedBody, contains('name="so_thu_cung_toi_da"'));
          expect(find.text('CREATED_ROOM_88'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }, () => client);
      },
    );

    testWidgets(
      'HostBookingDetailScreen and TripCard enforce pending + future checkOut cancellation rules (P0-2)',
      (tester) async {
        final pastPendingHost = _makeHostBooking(
          id: 61,
          status: 'pending',
          checkIn: DateTime(2025, 1, 1, 14, 0),
          checkOut: DateTime(2025, 1, 3, 12, 0),
        );
        final legacyConfirmedHost = _makeHostBooking(
          id: 62,
          status: 'confirmed',
          checkIn: DateTime(2026, 12, 20, 14, 0),
          checkOut: DateTime(2026, 12, 22, 12, 0),
          payments: const [],
        );

        final client = MockClient((req) async {
          if (req.url.path.endsWith('/bookings/host/61')) {
            return _okUtf8({
              'item': {
                'id': 61,
                'ma_phong': 10,
                'ma_nguoi_dat': 2,
                'ngay_den': '2025-01-01T07:00:00.000Z',
                'ngay_di': '2025-01-03T05:00:00.000Z',
                'so_luong_khach': 2,
                'trang_thai': 'pending',
                'Phong': {
                  'id': 10,
                  'ten_phong': 'Villa',
                  'gia_tien': 1000000,
                  'vi_tri_Id': 1,
                  'host_id': 3,
                  'loai_hinh_id': 1,
                },
                'NguoiDung': {'id': 2, 'name': 'An', 'email': 'a@stayly.vn'},
                'ThanhToan': const [],
              },
            });
          }
          if (req.url.path.endsWith('/bookings/host/62')) {
            return _okUtf8({
              'item': {
                'id': 62,
                'ma_phong': 10,
                'ma_nguoi_dat': 2,
                'ngay_den': '2026-12-20T07:00:00.000Z',
                'ngay_di': '2026-12-22T05:00:00.000Z',
                'so_luong_khach': 2,
                'trang_thai': 'confirmed',
                'Phong': {
                  'id': 10,
                  'ten_phong': 'Villa',
                  'gia_tien': 1000000,
                  'vi_tri_Id': 1,
                  'host_id': 3,
                  'loai_hinh_id': 1,
                },
                'NguoiDung': {'id': 2, 'name': 'An', 'email': 'a@stayly.vn'},
                'ThanhToan': const [],
              },
            });
          }
          return http.Response('Not found', 404);
        });

        await http.runWithClient(() async {
          final hostProvider = HostBookingProvider();
          expect(pastPendingHost.isPending, isTrue);
          await tester.pumpWidget(
            ChangeNotifierProvider<HostBookingProvider>.value(
              value: hostProvider,
              child: const MaterialApp(
                home: HostBookingDetailScreen(bookingId: 61),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Hủy đơn đặt'), findsNothing);
          expect(find.text('Xác nhận'), findsNothing);

          expect(legacyConfirmedHost.isPending, isFalse);
          await tester.pumpWidget(
            ChangeNotifierProvider<HostBookingProvider>.value(
              value: HostBookingProvider(),
              child: MaterialApp(
                home: HostBookingDetailScreen(
                  bookingId: 62,
                  nowOverride: _hostDetailNow,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Hủy đơn đặt'), findsOneWidget);
          expect(find.text('Xác nhận'), findsNothing);
        }, () => client);

        final pastPendingTrip = _makeUserBooking(
          id: 71,
          status: 'pending',
          checkIn: DateTime(2025, 1, 1, 14, 0),
          checkOut: DateTime(2025, 1, 3, 12, 0),
        );
        // TripCard/BookingModel.canCancel đọc đồng hồ thật nên đơn "tương lai" tính theo ngày chạy test.
        final tripNow = DateTime.now();
        final futurePendingTrip = _makeUserBooking(
          id: 72,
          status: 'pending',
          checkIn: DateTime(tripNow.year, tripNow.month, tripNow.day + 10, 14),
          checkOut: DateTime(tripNow.year, tripNow.month, tripNow.day + 12, 12),
          createdAt: tripNow,
        );

        final bookingProvider = BookingProvider();
        await tester.pumpWidget(
          ChangeNotifierProvider<BookingProvider>.value(
            value: bookingProvider,
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      TripCard(booking: pastPendingTrip),
                      TripCard(booking: futurePendingTrip),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Hủy đặt phòng'), findsOneWidget);
      },
    );

    testWidgets(
      'Thẻ Cần làm hôm nay hiển thị tuổi trẻ em & thú cưng an toàn (P2-11)',
      (tester) async {
        final now = DateTime.now();
        final todayIn = DateTime(now.year, now.month, now.day, 14, 0);
        final tomorrowOut = todayIn.add(const Duration(days: 1));

        final familyBooking = _makeHostBooking(
          id: 81,
          status: 'pending',
          checkIn: todayIn,
          checkOut: tomorrowOut,
          adults: 2,
          children: 2,
          childAges: const [0, 7],
          pets: 1,
        );
        final legacyCheckOut = _makeHostBooking(
          id: 82,
          status: 'confirmed',
          checkIn: todayIn.subtract(const Duration(days: 2)),
          checkOut: DateTime(now.year, now.month, now.day, 11, 30),
          adults: 2,
          children: 0,
          pets: 0,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    HostPendingActionsSection(
                      pendingCount: 1,
                      pendingBookings: [familyBooking],
                      checkIns: [familyBooking],
                      checkOuts: [legacyCheckOut],
                      onViewAllTap: () {},
                      onBookingTap: (_) {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining(
            '2 người lớn, 2 trẻ em (<1 tuổi, 7 tuổi), 1 thú cưng',
          ),
          findsNWidgets(2),
        );
        expect(find.text('Trả phòng · Trần Minh Khách'), findsOneWidget);
        expect(find.textContaining('• 2 khách'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'TripInvoiceModal shows legacy confirmed status clearly and modals render without overflow at 320px (P2-12)',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final legacyConfirmed = _makeUserBooking(
          id: 19,
          status: 'confirmed',
          adults: 2,
          children: 2,
          childAges: const [0, 12],
          pets: 2,
          payments: const [],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: TripInvoiceModal(booking: legacyConfirmed)),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Đã xác nhận (chưa có dữ liệu thanh toán)'),
          findsOneWidget,
        );
        expect(find.text('Chưa ghi nhận giao dịch trực tuyến'), findsOneWidget);
        expect(find.text('Đang chờ thanh toán'), findsNothing);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: TripDetailModal(booking: legacyConfirmed)),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('2 người lớn, 2 trẻ em (<1 tuổi, 12 tuổi), 2 thú cưng'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        final draft = BookingDraft(
          roomId: 10,
          roomName: 'Villa Thú Cưng Đà Lạt',
          roomAddress: 'Phường 3, Đà Lạt, Lâm Đồng',
          hostName: 'Minh Host',
          checkIn: DateTime(2026, 12, 20, 14, 0),
          checkOut: DateTime(2026, 12, 22, 12, 0),
          guestCount: 4,
          adultsCount: 2,
          childrenCount: 2,
          childrenAges: const [0, 12],
          petsCount: 2,
          petsAllowed: true,
          maxPets: 2,
          nightlyPrice: 1000000,
          maxGuests: 4,
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<PaymentProvider>(
            create: (_) => PaymentProvider(),
            child: MaterialApp(home: BookingConfirmationScreen(draft: draft)),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('booking_guest_phone_field')),
          '0909123456',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Tiếp tục'));
        await tester.pumpAndSettle();
        expect(
          find.text('2 người lớn, 2 trẻ em (<1 tuổi, 12 tuổi), 2 thú cưng'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'E2E Pet & Child Ages Flow: filter -> RoomPolicy & RoomBookingSection -> BookingConfirmation -> checkout & confirm (P3-14)',
      (tester) async {
        final petRoom = _makeRoom(
          id: 10,
          name: 'Villa Cho Thú Cưng',
          choPhepThuCung: true,
          soThuCungToiDa: 2,
        );
        final noPetRoom = _makeRoom(
          id: 11,
          name: 'Studio Không Thú Cưng',
          choPhepThuCung: false,
          soThuCungToiDa: 0,
        );

        expect(petRoom.choPhepThuCung, isTrue);
        expect(noPetRoom.choPhepThuCung, isFalse);

        Map<String, dynamic>? checkoutPayload;
        final client = MockClient((req) async {
          if (req.url.path.endsWith('/payments/checkout') &&
              req.method == 'POST') {
            checkoutPayload = jsonDecode(req.body) as Map<String, dynamic>;
            return _okUtf8({
              'message': 'OK',
              'item': {
                'booking': {
                  'id': 90,
                  'ten_phong': petRoom.tenPhong,
                  'ngay_den': checkoutPayload!['ngay_den'],
                  'ngay_di': checkoutPayload!['ngay_di'],
                  'so_luong_khach': 3,
                  'so_nguoi_lon': 2,
                  'so_tre_em': 1,
                  'so_thu_cung': 1,
                  'do_tuoi_tre_em': [0],
                  'gia_don_vi': 1000000,
                  'tong_tien': 2000000,
                  'trang_thai': 'pending',
                },
                'payment': {
                  'id': 500,
                  'dat_phong_id': 90,
                  'ma_nguoi_dung': 2,
                  'so_tien': '2000000',
                  'phuong_thuc': 'MOCK_WALLET',
                  'order_id': 'MOCK_90_ORDER',
                  'trang_thai': 'PENDING',
                  'expired_at': DateTime.now()
                      .add(const Duration(minutes: 15))
                      .toUtc()
                      .toIso8601String(),
                },
              },
            }, statusCode: 201);
          }
          if (req.url.path.endsWith('/payments/bookings/90/confirm') &&
              req.method == 'POST') {
            return _okUtf8({
              'message': 'Thanh toán thành công',
              'item': {
                'booking': {
                  'id': 90,
                  'ten_phong': petRoom.tenPhong,
                  'ngay_den': '2026-12-20T07:00:00.000Z',
                  'ngay_di': '2026-12-22T05:00:00.000Z',
                  'so_luong_khach': 3,
                  'so_nguoi_lon': 2,
                  'so_tre_em': 1,
                  'so_thu_cung': 1,
                  'do_tuoi_tre_em': [0],
                  'gia_don_vi': 1000000,
                  'tong_tien': 2000000,
                  'trang_thai': 'confirmed',
                },
                'payment': {
                  'id': 500,
                  'dat_phong_id': 90,
                  'ma_nguoi_dung': 2,
                  'so_tien': '2000000',
                  'phuong_thuc': 'MOCK_WALLET',
                  'order_id': 'MOCK_90_ORDER',
                  'trans_id': 'MOCK_TX_90',
                  'trang_thai': 'PAID',
                  'paid_at': DateTime.now().toUtc().toIso8601String(),
                },
              },
            });
          }
          if (req.url.path.endsWith('/bookings/my-bookings')) {
            return _okUtf8({'items': const []});
          }
          return http.Response('Not found: ${req.url.path}', 404);
        });

        await http.runWithClient(() async {
          final bookingProvider = BookingProvider();
          final paymentProvider = PaymentProvider();
          await bookingProvider.initForRoom(petRoom);
          final checkIn = DateTime.now().add(const Duration(days: 10));
          final checkOut = checkIn.add(const Duration(days: 2));
          bookingProvider.setDateRange(
            DateTime(checkIn.year, checkIn.month, checkIn.day),
            DateTime(checkOut.year, checkOut.month, checkOut.day),
          );

          final router = GoRouter(
            initialLocation: '/room-booking',
            routes: [
              GoRoute(
                path: '/room-booking',
                builder: (context, _) => Scaffold(
                  body: SingleChildScrollView(
                    child: Column(
                      children: [
                        RoomPolicySection(room: petRoom),
                        RoomBookingSection(room: petRoom),
                        FilledButton(
                          onPressed: () {
                            final draft = bookingProvider.buildDraftForRoom(
                              petRoom,
                            );
                            if (draft != null) {
                              context.push('/confirm', extra: draft);
                            }
                          },
                          child: const Text('Đặt phòng'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              GoRoute(
                path: '/confirm',
                builder: (_, state) => BookingConfirmationScreen(
                  draft: state.extra! as BookingDraft,
                ),
              ),
              GoRoute(
                path: '/home/bookings/:bookingId/payment',
                builder: (_, state) => PaymentScreen(
                  bookingId: int.parse(state.pathParameters['bookingId']!),
                  initialSession: (state.extra as PaymentRouteArgs?)?.session,
                  draft: (state.extra as PaymentRouteArgs?)?.draft,
                ),
              ),
            ],
          );

          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<BookingProvider>.value(
                  value: bookingProvider,
                ),
                ChangeNotifierProvider<PaymentProvider>.value(
                  value: paymentProvider,
                ),
              ],
              child: MaterialApp.router(routerConfig: router),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text(
              'Cho phép mang theo tối đa 2 thú cưng (không tính vào giới hạn khách người)',
            ),
            findsOneWidget,
          );

          await tester.ensureVisible(find.byTooltip('Tăng số người lớn'));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Tăng số người lớn'));
          await tester.tap(find.byTooltip('Tăng số trẻ em'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.byTooltip('Tăng số thú cưng'));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Tăng số thú cưng'));
          await tester.pumpAndSettle();

          await tester.ensureVisible(
            find.byKey(const ValueKey('child_age_dropdown_0')),
          );
          await tester.tap(find.byKey(const ValueKey('child_age_dropdown_0')));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Dưới 1 tuổi').last);
          await tester.pumpAndSettle();

          await tester.ensureVisible(find.text('Đặt phòng'));
          await tester.tap(find.text('Đặt phòng'));
          await tester.pumpAndSettle();

          expect(find.text('Xác nhận đặt phòng'), findsOneWidget);
          final phoneField = find.byKey(
            const ValueKey('booking_guest_phone_field'),
          );
          await tester.ensureVisible(phoneField);
          await tester.enterText(phoneField, '0909123456');
          await tester.pump();
          for (var i = 0; i < 2; i++) {
            await tester.tap(find.widgetWithText(FilledButton, 'Tiếp tục'));
            await tester.pumpAndSettle();
          }
          await tester.ensureVisible(find.text('Tiếp tục thanh toán'));
          await tester.tap(find.text('Tiếp tục thanh toán'));
          await tester.pumpAndSettle();

          expect(checkoutPayload, isNotNull);
          expect(checkoutPayload!['so_nguoi_lon'], 2);
          expect(checkoutPayload!['so_tre_em'], 1);
          expect(checkoutPayload!['do_tuoi_tre_em'], [0]);
          expect(checkoutPayload!['so_thu_cung'], 1);
          expect(checkoutPayload!['sdt_nguoi_dat'], '0909123456');

          expect(find.text('Xác nhận thanh toán'), findsOneWidget);
          await tester.ensureVisible(find.text('Xác nhận thanh toán'));
          await tester.tap(find.text('Xác nhận thanh toán'));
          await tester.pumpAndSettle();

          expect(paymentProvider.currentSession?.isPaid, isTrue);
          expect(tester.takeException(), isNull);
        }, () => client);
      },
    );

    testWidgets(
      'E2E Host Re-apply Flow after Revoke: ProfileScreen shows revoked card -> reapplies via POST /api/host -> pending (P3-14)',
      (tester) async {
        var hostRequests = <Map<String, dynamic>>[
          {
            'id': 40,
            'user_id': 2,
            'cccd': '079099001234',
            'so_dien_thoai': '0912345678',
            'ly_do_dang_ky': 'Lần đầu',
            'trang_thai': 'revoked',
            'ghi_chu_admin': 'Thu hồi tạm thời',
            'createdAt': '2026-11-01T10:00:00.000Z',
          },
        ];

        final client = MockClient((req) async {
          if (req.url.path.endsWith('/auth/refresh-token')) {
            return _okUtf8({
              'accessToken': 'new-access',
              'refreshToken': 'new-refresh',
              'user': {
                'id': 2,
                'name': 'Nguyễn Văn An',
                'email': 'an@stayly.vn',
                'roleId': 2,
                'avatar': null,
              },
            }, statusCode: 201);
          }
          if (req.url.path.endsWith('/users/me')) {
            return _okUtf8({
              'user': {
                'id': 2,
                'name': 'Nguyễn Văn An',
                'email': 'an@stayly.vn',
                'phone': '0912345678',
                'roleId': 2,
                'avatar': null,
              },
            });
          }
          if (req.url.path.endsWith('/host/my-requests') &&
              req.method == 'GET') {
            return _okUtf8({
              'items': hostRequests,
              'totalItem': hostRequests.length,
              'totalPage': 1,
              'page': 1,
              'pageSize': 20,
            });
          }
          if (req.url.path.endsWith('/host') && req.method == 'POST') {
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            final created = {
              'id': 41,
              'user_id': 2,
              'cccd': body['cccd'],
              'so_dien_thoai': body['so_dien_thoai'],
              'ly_do_dang_ky': body['ly_do_dang_ky'],
              'trang_thai': 'pending',
              'createdAt': '2026-11-18T10:00:00.000Z',
            };
            hostRequests = [created, ...hostRequests];
            return _okUtf8({'item': created}, statusCode: 201);
          }
          return http.Response('Not found: ${req.url.path}', 404);
        });

        await http.runWithClient(() async {
          final auth = AuthProvider();
          for (var i = 0; i < 100 && auth.isInitializing; i++) {
            await tester.pump(const Duration(milliseconds: 10));
          }
          final profile = ProfileProvider();
          profile.syncAuthSession(auth);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<AuthProvider>.value(value: auth),
                ChangeNotifierProvider<ProfileProvider>.value(value: profile),
              ],
              child: const MaterialApp(home: ProfileScreen()),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Đã thu hồi quyền Host'), findsOneWidget);
          expect(find.text('Ghi chú: Thu hồi tạm thời'), findsOneWidget);

          await tester.ensureVisible(find.text('Đăng ký lại làm Chủ nhà'));
          await tester.tap(find.text('Đăng ký lại làm Chủ nhà'));
          await tester.pumpAndSettle();

          await tester.enterText(
            find.widgetWithText(TextFormField, 'Số CCCD / CMND *'),
            '079099001234',
          );
          await tester.enterText(
            find.widgetWithText(
              TextFormField,
              'Lý do đăng ký / Mô tả chỗ nghỉ *',
            ),
            'Đăng ký lại sau khi cập nhật thông tin phòng',
          );
          await tester.ensureVisible(find.text('Gửi yêu cầu đăng ký'));
          await tester.tap(find.text('Gửi yêu cầu đăng ký'));
          await tester.pumpAndSettle();

          expect(find.text('Đang chờ duyệt Chủ nhà'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }, () => client);
      },
    );

    testWidgets(
      'HostBookingDetailScreen enforces Instant Book confirm gate: shows Xác nhận only for pending+PAID (TASK 01)',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final client = MockClient((req) async {
          if (req.url.path.endsWith('/bookings/host/70')) {
            return _okUtf8({
              'item': {
                'id': 70,
                'ma_phong': 10,
                'ma_nguoi_dat': 2,
                'ngay_den': '2026-12-20T07:00:00.000Z',
                'ngay_di': '2026-12-22T05:00:00.000Z',
                'so_luong_khach': 2,
                'trang_thai': 'pending',
                'Phong': {
                  'id': 10,
                  'ten_phong': 'Villa',
                  'gia_tien': 1000000,
                  'vi_tri_Id': 1,
                  'host_id': 3,
                  'loai_hinh_id': 1,
                },
                'NguoiDung': {'id': 2, 'name': 'An', 'email': 'a@stayly.vn'},
                'ThanhToan': const [],
              },
            });
          }
          if (req.url.path.endsWith('/bookings/host/71')) {
            return _okUtf8({
              'item': {
                'id': 71,
                'ma_phong': 10,
                'ma_nguoi_dat': 2,
                'ngay_den': '2026-12-20T07:00:00.000Z',
                'ngay_di': '2026-12-22T05:00:00.000Z',
                'so_luong_khach': 2,
                'trang_thai': 'pending',
                'Phong': {
                  'id': 10,
                  'ten_phong': 'Villa',
                  'gia_tien': 1000000,
                  'vi_tri_Id': 1,
                  'host_id': 3,
                  'loai_hinh_id': 1,
                },
                'NguoiDung': {'id': 2, 'name': 'An', 'email': 'a@stayly.vn'},
                'ThanhToan': [
                  {
                    'id': 9,
                    'dat_phong_id': 71,
                    'ma_nguoi_dung': 2,
                    'so_tien': '2000000',
                    'phuong_thuc': 'MOCK_BANK',
                    'trang_thai': 'PAID',
                  },
                ],
              },
            });
          }
          return http.Response('Not found', 404);
        });

        await http.runWithClient(() async {
          await tester.pumpWidget(
            ChangeNotifierProvider<HostBookingProvider>.value(
              value: HostBookingProvider(),
              child: MaterialApp(
                home: HostBookingDetailScreen(
                  key: const ValueKey(70),
                  bookingId: 70,
                  nowOverride: _hostDetailNow,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Xác nhận'), findsNothing);
          expect(find.text('Hủy đơn đặt'), findsOneWidget);
          expect(
            find.textContaining('Đơn đang chờ khách hoàn tất thanh toán'),
            findsOneWidget,
          );

          await tester.pumpWidget(
            ChangeNotifierProvider<HostBookingProvider>.value(
              value: HostBookingProvider(),
              child: MaterialApp(
                home: HostBookingDetailScreen(
                  key: const ValueKey(71),
                  bookingId: 71,
                  nowOverride: _hostDetailNow,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Xác nhận'), findsOneWidget);
          expect(find.text('Hủy đơn đặt'), findsOneWidget);
          expect(find.textContaining('Đã thanh toán'), findsWidgets);
        }, () => client);
      },
    );

    testWidgets(
      'HostBookingDetailScreen cancels confirmed PAID booking only with a reason and sends ly_do_huy',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        Map<String, dynamic> booking(String status) => {
          'id': 72,
          'ma_phong': 10,
          'ma_nguoi_dat': 2,
          'ngay_den': '2026-12-20T07:00:00.000Z',
          'ngay_di': '2026-12-22T05:00:00.000Z',
          'so_luong_khach': 2,
          'trang_thai': status,
          'Phong': {
            'id': 10,
            'ten_phong': 'Villa',
            'gia_tien': 1000000,
            'vi_tri_Id': 1,
            'host_id': 3,
            'loai_hinh_id': 1,
          },
          'NguoiDung': {'id': 2, 'name': 'An', 'email': 'a@stayly.vn'},
          'ThanhToan': [
            {
              'id': 9,
              'dat_phong_id': 72,
              'ma_nguoi_dung': 2,
              'so_tien': '2000000',
              'phuong_thuc': 'MOCK_BANK',
              'trang_thai': 'PAID',
            },
          ],
        };
        final cancelBodies = <String>[];
        final client = MockClient((req) async {
          if (req.method == 'PATCH' &&
              req.url.path.endsWith('/bookings/host/cancel/72')) {
            cancelBodies.add(req.body);
            return _okUtf8({'item': booking('cancelled')});
          }
          if (req.url.path.endsWith('/bookings/host/72')) {
            return _okUtf8({'item': booking('confirmed')});
          }
          return http.Response('Not found', 404);
        });

        await http.runWithClient(() async {
          await tester.pumpWidget(
            ChangeNotifierProvider<HostBookingProvider>.value(
              value: HostBookingProvider(),
              child: MaterialApp(
                home: HostBookingDetailScreen(
                  bookingId: 72,
                  nowOverride: _hostDetailNow,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final cancelButton = find.text('Hủy đơn đặt');
          await tester.ensureVisible(cancelButton);
          await tester.tap(cancelButton);
          await tester.pumpAndSettle();
          expect(find.textContaining('hoàn 100%'), findsOneWidget);

          final dialogConfirm = find
              .descendant(
                of: find.byType(Dialog),
                matching: find.text('Hủy đơn đặt'),
              )
              .last;
          await tester.tap(dialogConfirm);
          await tester.pumpAndSettle();
          expect(cancelBodies, isEmpty);
          expect(find.text('Vui lòng nhập Lý do hủy'), findsOneWidget);

          await tester.enterText(
            find.descendant(
              of: find.byType(Dialog),
              matching: find.byType(TextFormField),
            ),
            'Phòng hỏng điều hòa',
          );
          await tester.tap(dialogConfirm);
          await tester.pumpAndSettle();

          expect(cancelBodies, [
            jsonEncode({'ly_do_huy': 'Phòng hỏng điều hòa'}),
          ]);
          expect(find.text('Đã hủy đơn đặt phòng thành công.'), findsOneWidget);
        }, () => client);
      },
    );

    testWidgets(
      'RoomDetailScreen deep-link without initialRoom runs initForRoom after fetchRoomById (TASK 04)',
      (tester) async {
        final client = MockClient((req) async {
          if (req.url.path.endsWith('/room/10/availability')) {
            return _okUtf8({'unavailableRanges': const []});
          }
          if (req.url.path.endsWith('/room/10')) {
            return _okUtf8({
              'item': {
                'id': 10,
                'ten_phong': 'Villa DeepLink Thú Cưng',
                'khach': 4,
                'phong_ngu': 2,
                'giuong': 2,
                'phong_tam': 1,
                'mo_ta': 'Deep link room',
                'gia_tien': 1200000,
                'cho_phep_thu_cung': true,
                'so_thu_cung_toi_da': 3,
                'vi_tri_Id': 1,
                'host_id': 3,
                'loai_hinh_id': 1,
                'trang_thai': 'approved',
                'createdAt': '2026-01-01T00:00:00.000Z',
                'updatedAt': '2026-01-01T00:00:00.000Z',
              },
            });
          }
          if (req.url.path.contains('/comment')) {
            return _okUtf8({'items': const []});
          }
          return http.Response('Not found', 404);
        });

        await http.runWithClient(() async {
          final roomProvider = RoomProvider();
          final commentProvider = CommentProvider();
          final bookingProvider = BookingProvider();
          final authProvider = AuthProvider();
          final favoriteProvider = FavoriteProvider();

          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
                ChangeNotifierProvider<RoomProvider>.value(value: roomProvider),
                ChangeNotifierProvider<CommentProvider>.value(
                  value: commentProvider,
                ),
                ChangeNotifierProvider<BookingProvider>.value(
                  value: bookingProvider,
                ),
                ChangeNotifierProvider<FavoriteProvider>.value(
                  value: favoriteProvider,
                ),
              ],
              child: const MaterialApp(home: RoomDetailScreen(roomId: 10)),
            ),
          );
          await tester.pumpAndSettle();

          expect(bookingProvider.currentRoomId, 10);
          expect(
            find.textContaining('Cho phép mang theo tối đa 3 thú cưng'),
            findsOneWidget,
          );
          expect(find.textContaining('Tối đa 3 thú cưng'), findsOneWidget);
        }, () => client);
      },
    );
  });
}
