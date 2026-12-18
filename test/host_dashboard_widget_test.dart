import 'dart:async';
import 'dart:convert';

import 'package:app_stayly/core/utils/local_storage.dart';
import 'package:app_stayly/models/host/host_booking_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/host/host_booking_provider.dart';
import 'package:app_stayly/providers/host/host_dashboard_provider.dart';
import 'package:app_stayly/providers/host/host_review_provider.dart';
import 'package:app_stayly/providers/host/host_room_provider.dart';
import 'package:app_stayly/providers/location/location_provider.dart';
import 'package:app_stayly/providers/profile/profile_provider.dart';
import 'package:app_stayly/screens/host/host_booking_detail_screen.dart';
import 'package:app_stayly/screens/host/host_bookings_screen.dart';
import 'package:app_stayly/screens/host/host_profile_screen.dart';
import 'package:app_stayly/screens/host/host_revenue_screen.dart';
import 'package:app_stayly/screens/host/host_reviews_screen.dart';
import 'package:app_stayly/screens/host/host_room_detail_screen.dart';
import 'package:app_stayly/screens/host/host_room_form_screen.dart';
import 'package:app_stayly/screens/host/host_room_images_screen.dart';
import 'package:app_stayly/screens/host/host_rooms_screen.dart';
import 'package:app_stayly/screens/host/host_screen.dart';
import 'package:app_stayly/widgets/common/stayly_sticky_action_bar.dart';
import 'package:app_stayly/widgets/host/host_booking_calendar.dart';
import 'package:app_stayly/widgets/host/host_booking_card.dart';
import 'package:app_stayly/widgets/host/host_guest_avatar.dart';
import 'package:app_stayly/widgets/host/host_revenue_chart.dart';
import 'package:app_stayly/widgets/host/host_room_card.dart';
import 'package:app_stayly/widgets/host/host_status_chip.dart';
import 'package:app_stayly/widgets/profile/profile_avatar_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

http.Response _okJson(Object data, {int statusCode = 200}) {
  return http.Response(
    jsonEncode({'status': 'success', 'statusCode': statusCode, 'data': data}),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

Map<String, dynamic> _sampleRoom() => {
  'id': 9,
  'ten_phong': 'Căn hộ View Sông',
  'khach': 2,
  'phong_ngu': 1,
  'giuong': 1,
  'phong_tam': 1,
  'mo_ta': 'Gần trung tâm',
  'gia_tien': 1200000,
  'may_giat': true,
  'ban_la': false,
  'ti_vi': true,
  'dieu_hoa': true,
  'wifi': true,
  'bep': true,
  'do_xe': false,
  'ho_boi': false,
  'hinh_anh': null,
  'vi_tri_Id': 1,
  'host_id': 3,
  'loai_hinh_id': 1,
  'trang_thai': 'approved',
  'ViTri': {
    'id': 1,
    'ten_vi_tri': 'Quận 1',
    'tinh_thanh': 'TP.HCM',
    'quoc_gia': 'Việt Nam',
  },
  'LoaiHinhKinhDoanh': {'id': 1, 'ten_loai': 'Căn hộ'},
  'HinhAnhPhong': const [],
  'createdAt': '2026-01-01T00:00:00.000Z',
  'updatedAt': '2026-01-01T00:00:00.000Z',
};

Map<String, dynamic> _sampleBooking() => {
  'id': 24,
  'ma_phong': 9,
  'ma_nguoi_dat': 15,
  'ngay_den': '2026-12-10T07:00:00.000Z',
  'ngay_di': '2026-12-12T05:00:00.000Z',
  'so_luong_khach': 2,
  'trang_thai': 'pending',
  'createdAt': '2026-12-09T03:15:00.000Z',
  'Phong': _sampleRoom(),
  'NguoiDung': {
    'id': 15,
    'name': 'Nguyễn Văn A',
    'email': 'khach@example.com',
    'phone': '0912345678',
    'avatar': null,
  },
  'ThanhToan': const [],
};

Future<http.Response> _handleHostRequest(
  http.Request request, {
  bool failAnalytics = false,
}) async {
  final path = request.url.path;
  if (path.endsWith('/auth/refresh-token')) {
    return _okJson({
      'accessToken': 'new-access',
      'refreshToken': 'new-refresh',
      'user': {
        'id': 3,
        'name': 'Minh Host',
        'email': 'host@stayly.vn',
        'roleId': 3,
        'avatar': null,
      },
    }, statusCode: 201);
  }
  if (path.endsWith('/bookings/host/analytics')) {
    if (failAnalytics) {
      return http.Response(
        jsonEncode({'message': 'Không thể kết nối dữ liệu phân tích.'}),
        500,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    return _okJson({
      'item': {
        'summary': {
          'totalRevenue': 18500000,
          'revenueToday': 1200000,
          'revenueThisWeek': 4500000,
          'revenueThisMonth': 18500000,
          'totalBookings': 14,
          'activeBookings': 9,
          'paidBookings': 8,
        },
        'revenueByDay': [
          {'key': '2026-11-10', 'label': 'T2', 'amount': 500000},
          {'key': '2026-11-11', 'label': 'T3', 'amount': 1200000},
        ],
        'revenueByWeek': [
          {'key': '2026-11-02', 'label': 'Tuần 02/11', 'amount': 4500000},
        ],
        'revenueByMonth': [
          {'key': '2026-11-01', 'label': 'T11/26', 'amount': 18500000},
        ],
        'bookingsByBusinessType': [
          {'id': 1, 'label': 'Căn hộ', 'bookings': 9},
        ],
        'bookingsByRoom': [
          {
            'id': 9,
            'label': 'Căn hộ View Sông',
            'image': null,
            'bookings': 9,
            'revenue': 18500000,
          },
        ],
      },
    });
  }
  if (path.endsWith('/bookings/host/calendar')) {
    return _okJson({
      'items': [_sampleBooking()],
    });
  }
  if (path.endsWith('/bookings/host/24')) {
    return _okJson({'item': _sampleBooking()});
  }
  if (path.endsWith('/bookings/host') &&
      request.url.queryParameters['trang_thai'] == 'pending') {
    return _okJson({
      'totalItem': 3,
      'totalPage': 3,
      'page': 1,
      'pageSize': 1,
      'items': [_sampleBooking()],
    });
  }
  if (path.endsWith('/bookings/host')) {
    return _okJson({
      'totalItem': 1,
      'totalPage': 1,
      'page': 1,
      'pageSize': 5,
      'items': [_sampleBooking()],
    });
  }
  if (path.endsWith('/room/my-rooms')) {
    return _okJson({
      'totalItem': 7,
      'totalPage': 1,
      'page': 1,
      'pageSize': 20,
      'items': [_sampleRoom()],
    });
  }
  if (path.endsWith('/room/9/images')) {
    return _okJson({'totalItem': 0, 'items': const []});
  }
  if (path.endsWith('/room/9')) {
    return _okJson(_sampleRoom());
  }
  if (path.endsWith('/room')) {
    return _okJson({
      'items': [_sampleRoom()],
    });
  }
  if (path.contains('/locations')) {
    return _okJson({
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
  if (path.endsWith('/comments/host')) {
    return _okJson({
      'totalItem': 1,
      'totalPage': 1,
      'page': 1,
      'pageSize': 15,
      'averageRating': 4.8,
      'items': [
        {
          'id': 1,
          'ma_phong': 9,
          'ma_nguoi_binh_luan': 15,
          'ngay_binh_luan': '2026-11-01T00:00:00.000Z',
          'noi_dung': 'Phòng sạch đẹp, chủ nhà thân thiện.',
          'sao_binh_luan': 5,
          'NguoiDung': {'id': 15, 'name': 'Nguyễn Văn A', 'avatar': null},
          'Phong': {'id': 9, 'ten_phong': 'Căn hộ View Sông'},
        },
      ],
    });
  }
  if (path.endsWith('/users/me')) {
    return _okJson({
      'user': {
        'id': 3,
        'name': 'Minh Host',
        'email': 'host@stayly.vn',
        'roleId': 3,
        'phone': '0901234567',
        'avatar': null,
      },
    });
  }
  if (path.endsWith('/host/my-requests')) {
    return _okJson({
      'totalItem': 1,
      'totalPage': 1,
      'page': 1,
      'pageSize': 20,
      'items': [
        {
          'id': 5,
          'user_id': 3,
          'cccd': '079099000111',
          'so_dien_thoai': '0901234567',
          'trang_thai': 'approved',
          'ghi_chu_admin': 'Hợp lệ',
        },
      ],
    });
  }
  return http.Response('Not found: $path', 404);
}

Future<AuthProvider> _createSignedInHostAuth(
  WidgetTester tester,
  MockClient client,
) async {
  FlutterSecureStorage.setMockInitialValues({
    accessTokenKey: 'old-access',
    refreshTokenKey: 'old-refresh',
    onboardingCompleteKey: 'true',
  });
  final auth = http.runWithClient(() => AuthProvider(), () => client);
  for (var i = 0; i < 60 && auth.isInitializing; i++) {
    await tester.pump(const Duration(milliseconds: 10));
  }
  return auth;
}

Future<void> _pumpSettledFrames(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 25));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'HostScreen hiển thị đầy đủ 7 khu vực Tổng quan, biểu đồ và Booking gần đây',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final client = MockClient((req) => _handleHostRequest(req));
      final auth = await _createSignedInHostAuth(tester, client);
      final dashboard = HostDashboardProvider(
        now: () => DateTime(2026, 12, 1, 9),
      );

      await http.runWithClient(() async {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<HostDashboardProvider>.value(
                value: dashboard,
              ),
            ],
            child: const MaterialApp(home: HostScreen()),
          ),
        );
        await _pumpSettledFrames(tester);

        expect(find.text('Xin chào, Minh Host'), findsOneWidget);
        expect(find.text('Thứ 3, 01/12/2026'), findsOneWidget);
        expect(find.text('Chủ nhà đã xác minh'), findsNothing);
        expect(find.byTooltip('Đăng xuất'), findsNothing);

        expect(find.text('Cần làm hôm nay'), findsOneWidget);
        expect(find.text('Không có việc cần xử lý hôm nay.'), findsOneWidget);
        expect(find.text('3 đơn đang chờ khách thanh toán'), findsOneWidget);
        expect(dashboard.pendingBookingsCount, 0);
        expect(dashboard.awaitingPaymentCount, 3);

        expect(find.text('Doanh thu tháng này'), findsOneWidget);
        expect(find.text('Đơn đang hiệu lực'), findsOneWidget);
        expect(find.text('9'), findsOneWidget);
        expect(find.text('Phòng đang mở'), findsOneWidget);
        expect(find.text('1/7'), findsOneWidget);
        for (final removed in const [
          'Thống kê tổng quan',
          'Đơn chờ xử lý',
          'Tình trạng phòng',
          'Hiệu suất kinh doanh',
          'Lịch lưu trú hôm nay',
        ]) {
          expect(find.text(removed), findsNothing, reason: removed);
        }

        await tester.scrollUntilVisible(
          find.byType(HostRevenueChart),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('T3: 1.200.000 VNĐ'), findsOneWidget);
        await tester.ensureVisible(find.text('Tuần'));
        await tester.pump();
        await tester.tap(find.text('Tuần'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Tuần 02/11: 4.500.000 VNĐ'), findsOneWidget);
        await tester.ensureVisible(find.text('Tháng'));
        await tester.pump();
        await tester.tap(find.text('Tháng'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('T11/26: 18.500.000 VNĐ'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byType(HostBookingCard),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byType(HostBookingCard), findsOneWidget);
        expect(find.text('Nguyễn Văn A'), findsOneWidget);
        for (final action in const [
          'Lịch đặt phòng',
          'Đánh giá',
          'Thêm phòng',
        ]) {
          await tester.scrollUntilVisible(
            find.text(action),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text(action), findsOneWidget);
        }
      }, () => client);
    },
  );

  testWidgets(
    'HostScreen hiển thị trạng thái lỗi và nạp lại được khi bấm Thử lại',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var shouldFail = true;
      final client = MockClient(
        (req) => _handleHostRequest(req, failAnalytics: shouldFail),
      );
      final auth = await _createSignedInHostAuth(tester, client);
      final dashboard = HostDashboardProvider();

      await http.runWithClient(() async {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<HostDashboardProvider>.value(
                value: dashboard,
              ),
            ],
            child: const MaterialApp(home: HostScreen()),
          ),
        );
        await _pumpSettledFrames(tester);

        expect(
          find.text('Không thể kết nối dữ liệu phân tích.'),
          findsOneWidget,
        );
        expect(find.text('Thử lại'), findsOneWidget);

        shouldFail = false;
        await tester.ensureVisible(find.text('Thử lại'));
        await tester.pump();
        await tester.tap(find.text('Thử lại'));
        await _pumpSettledFrames(tester);

        expect(find.text('18.500.000 VNĐ'), findsWidgets);
        await tester.scrollUntilVisible(
          find.byType(HostBookingCard),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byType(HostBookingCard), findsOneWidget);
      }, () => client);
    },
  );

  testWidgets(
    'Toàn bộ 9 màn hình Host UI (GĐ 4–7) render sạch với đầy đủ Providers thật',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final client = MockClient((req) => _handleHostRequest(req));
      final auth = await _createSignedInHostAuth(tester, client);

      await http.runWithClient(() async {
        final dashboardProvider = HostDashboardProvider();
        final roomProvider = HostRoomProvider();
        final bookingProvider = HostBookingProvider();
        final reviewProvider = HostReviewProvider();
        final profileProvider = ProfileProvider();
        final locationProvider = LocationProvider();

        Widget wrap(Widget child) {
          return MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<HostDashboardProvider>.value(
                value: dashboardProvider,
              ),
              ChangeNotifierProvider<HostRoomProvider>.value(
                value: roomProvider,
              ),
              ChangeNotifierProvider<HostBookingProvider>.value(
                value: bookingProvider,
              ),
              ChangeNotifierProvider<HostReviewProvider>.value(
                value: reviewProvider,
              ),
              ChangeNotifierProvider<ProfileProvider>.value(
                value: profileProvider,
              ),
              ChangeNotifierProvider<LocationProvider>.value(
                value: locationProvider,
              ),
            ],
            child: MaterialApp(home: child),
          );
        }

        await tester.pumpWidget(wrap(const HostRoomsScreen()));
        await _pumpSettledFrames(tester);
        expect(find.byType(HostRoomCard), findsOneWidget);
        expect(find.text('Căn hộ View Sông'), findsOneWidget);
        expect(find.text('Tình trạng phòng'), findsOneWidget);

        await tester.pumpWidget(wrap(const HostRoomDetailScreen(roomId: 9)));
        await _pumpSettledFrames(tester);
        expect(find.text('Chi tiết phòng'), findsOneWidget);
        expect(find.text('Căn hộ View Sông'), findsOneWidget);

        await tester.pumpWidget(wrap(const HostRoomFormScreen()));
        await _pumpSettledFrames(tester);
        expect(find.text('Thêm phòng mới'), findsOneWidget);

        await tester.pumpWidget(wrap(const HostRoomImagesScreen(roomId: 9)));
        await _pumpSettledFrames(tester);
        expect(find.text('Quản lý hình ảnh'), findsOneWidget);

        await tester.pumpWidget(
          wrap(HostBookingsScreen(nowOverride: DateTime(2026, 12, 1, 9))),
        );
        await _pumpSettledFrames(tester);
        expect(find.byType(HostBookingCard), findsOneWidget);
        expect(find.byType(HostGuestAvatar), findsOneWidget);
        expect(find.text('N'), findsOneWidget);
        expect(find.text('2.400.000 VNĐ'), findsOneWidget);
        expect(find.text('Tạm tính'), findsOneWidget);
        await tester.tap(find.text('Lịch đặt phòng'));
        await _pumpSettledFrames(tester);
        expect(find.byType(HostBookingCalendar), findsOneWidget);
        expect(find.byType(HostBookingCard), findsOneWidget);
        expect(find.text('1 đơn trong khoảng lịch'), findsOneWidget);
        expect(find.text('2.400.000 VNĐ'), findsNWidgets(2));

        expect(find.text('Tháng 12, 2026'), findsOneWidget);
        expect(find.text('1,2M'), findsNWidgets(2));
        expect(find.byType(HostGuestAvatar), findsNWidgets(3));
        await tester.tap(find.byKey(const ValueKey('host_cal_2026-12-10')));
        await _pumpSettledFrames(tester);
        expect(find.text('Lịch ngày 10/12/2026 (1 đơn)'), findsOneWidget);
        expect(find.text('Mã #24'), findsOneWidget);
        await tester.tap(find.byTooltip('Đóng'));
        await _pumpSettledFrames(tester);

        await tester.pumpWidget(
          wrap(
            HostBookingDetailScreen(
              bookingId: 24,
              nowOverride: DateTime(2026, 12, 1, 9),
            ),
          ),
        );
        await _pumpSettledFrames(tester);
        expect(find.text('Chi tiết đặt phòng'), findsOneWidget);
        expect(find.textContaining('#24'), findsNothing);
        expect(find.byType(HostGuestAvatar), findsOneWidget);
        expect(find.text('Ngày giờ đặt đơn'), findsOneWidget);
        expect(find.text('2.400.000 VNĐ'), findsOneWidget);
        expect(find.text('Xác nhận'), findsNothing);
        expect(
          find.textContaining('Đơn đang chờ khách hoàn tất thanh toán'),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(StaylyStickyActionBar),
            matching: find.text('Hủy đơn đặt'),
          ),
          findsOneWidget,
        );

        await tester.pumpWidget(wrap(const HostRevenueScreen()));
        await _pumpSettledFrames(tester);
        expect(find.text('Quản lý doanh thu'), findsOneWidget);
        expect(find.text('Phòng nhiều đơn nhất'), findsOneWidget);
        expect(find.text('Doanh thu gộp'), findsOneWidget);

        await tester.pumpWidget(wrap(const HostReviewsScreen()));
        await _pumpSettledFrames(tester);
        expect(find.text('4.8'), findsOneWidget);
        expect(
          find.text('Phòng sạch đẹp, chủ nhà thân thiện.'),
          findsOneWidget,
        );

        await tester.pumpWidget(wrap(const HostProfileScreen()));
        await _pumpSettledFrames(tester);
        expect(find.byType(ProfileStickyHeader), findsOneWidget);
        expect(find.text('Tài khoản của tôi'), findsOneWidget);
        expect(find.text('Quản lý kinh doanh'), findsOneWidget);
        expect(find.text('Quản lý doanh thu'), findsOneWidget);
        expect(find.text('Trạng thái đăng ký Host'), findsOneWidget);
        expect(find.text('Hồ sơ đăng ký chủ nhà'), findsOneWidget);
        expect(find.textContaining('#5'), findsNothing);
      }, () => client);
    },
  );

  testWidgets(
    'HostScreen phân loại đúng Tình trạng phòng và Lịch nhận/trả phòng hôm nay',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day, 14, 0);
      final tomorrowNoon = todayStart.add(const Duration(days: 1));
      final yesterdayStart = todayStart.subtract(const Duration(days: 2));
      final todayNoon = DateTime(now.year, now.month, now.day, 11, 30);

      final client = MockClient((req) async {
        final path = req.url.path;
        if (path.endsWith('/room/my-rooms')) {
          return _okJson({
            'totalItem': 3,
            'totalPage': 1,
            'page': 1,
            'pageSize': 100,
            'items': [
              {..._sampleRoom(), 'id': 1, 'trang_thai': 'approved'},
              {..._sampleRoom(), 'id': 2, 'trang_thai': 'pending'},
              {..._sampleRoom(), 'id': 3, 'trang_thai': 'rejected'},
            ],
          });
        }
        if (path.endsWith('/bookings/host/calendar')) {
          return _okJson({
            'items': [
              {
                ..._sampleBooking(),
                'id': 31,
                'ngay_den': todayStart.toUtc().toIso8601String(),
                'ngay_di': tomorrowNoon.toUtc().toIso8601String(),
                'trang_thai': 'confirmed',
                'Phong': {..._sampleRoom(), 'ten_phong': 'Studio Biển'},
                'NguoiDung': {
                  'id': 20,
                  'name': 'Trần Thị B',
                  'email': 'b@example.com',
                },
              },
              {
                ..._sampleBooking(),
                'id': 32,
                'ngay_den': yesterdayStart.toUtc().toIso8601String(),
                'ngay_di': todayNoon.toUtc().toIso8601String(),
                'trang_thai': 'confirmed',
                'Phong': {..._sampleRoom(), 'ten_phong': 'Villa Đồi'},
                'NguoiDung': {
                  'id': 21,
                  'name': 'Lê Văn C',
                  'email': 'c@example.com',
                },
              },
            ],
          });
        }
        return _handleHostRequest(req);
      });

      final auth = await _createSignedInHostAuth(tester, client);
      final dashboard = HostDashboardProvider();

      await http.runWithClient(() async {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<HostDashboardProvider>.value(
                value: dashboard,
              ),
            ],
            child: const MaterialApp(home: HostScreen()),
          ),
        );
        await _pumpSettledFrames(tester);

        expect(dashboard.approvedRoomsCount, 1);
        expect(dashboard.pendingRoomsCount, 1);
        expect(dashboard.rejectedRoomsCount, 1);
        expect(dashboard.todayCheckIns.length, 1);
        expect(dashboard.todayCheckOuts.length, 1);

        expect(find.text('Nhận phòng · Trần Thị B'), findsOneWidget);
        expect(find.text('Trả phòng · Lê Văn C'), findsOneWidget);
        expect(find.textContaining('Studio Biển'), findsOneWidget);
        expect(find.textContaining('Villa Đồi'), findsOneWidget);
      }, () => client);
    },
  );

  Map<String, dynamic> paidPayment(int bookingId) => {
    'id': 70 + bookingId,
    'dat_phong_id': bookingId,
    'ma_nguoi_dung': 15,
    'so_tien': 2400000,
    'trang_thai': 'PAID',
  };

  group('Phase 2 – nghiệp vụ Tổng quan Host', () {
    test('Chỉ đơn pending ĐÃ thanh toán mới là "chờ xác nhận"', () async {
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/bookings/host') &&
            req.url.queryParameters['trang_thai'] == 'pending') {
          return _okJson({
            'totalItem': 2,
            'totalPage': 1,
            'page': 1,
            'pageSize': 100,
            'items': [
              {
                ..._sampleBooking(),
                'id': 41,
                'ThanhToan': [paidPayment(41)],
              },
              {..._sampleBooking(), 'id': 42},
            ],
          });
        }
        return _handleHostRequest(req);
      });
      final dashboard = HostDashboardProvider();
      await http.runWithClient(() => dashboard.load(), () => client);

      expect(dashboard.pendingBookingsCount, 1);
      expect(dashboard.awaitingPaymentCount, 1);
      expect(dashboard.pendingBookings.map((b) => b.id), [41]);
    });

    test('refreshIfLoaded chỉ tải lại khi dashboard đã từng tải', () async {
      var analyticsCalls = 0;
      final client = MockClient((req) {
        if (req.url.path.endsWith('/bookings/host/analytics')) {
          analyticsCalls++;
        }
        return _handleHostRequest(req);
      });
      final dashboard = HostDashboardProvider();
      await http.runWithClient(() async {
        dashboard.refreshIfLoaded();
        await Future<void>.delayed(Duration.zero);
        expect(analyticsCalls, 0);

        await dashboard.load();
        expect(analyticsCalls, 1);

        dashboard.refreshIfLoaded();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(analyticsCalls, 2);
      }, () => client);
    });

    test(
      'HostBookingProvider: đổi bộ lọc khi đang tải thì kết quả mới nhất thắng; xác nhận đơn báo onDataChanged',
      () async {
        final slow = Completer<void>();
        final client = MockClient((req) async {
          final status = req.url.queryParameters['trang_thai'];
          if (req.url.path.endsWith('/bookings/host') &&
              status == 'confirmed') {
            await slow.future;
            return _okJson({
              'totalItem': 1,
              'totalPage': 1,
              'page': 1,
              'pageSize': 15,
              'items': [
                {..._sampleBooking(), 'id': 51, 'trang_thai': 'confirmed'},
              ],
            });
          }
          if (req.url.path.endsWith('/bookings/host') && status == 'pending') {
            return _okJson({
              'totalItem': 1,
              'totalPage': 1,
              'page': 1,
              'pageSize': 15,
              'items': [
                {..._sampleBooking(), 'id': 52},
              ],
            });
          }
          if (req.url.path.contains('/bookings/host/confirm/')) {
            return _okJson({
              'item': {
                ..._sampleBooking(),
                'id': 52,
                'trang_thai': 'confirmed',
              },
            });
          }
          return _handleHostRequest(req);
        });
        var changed = 0;
        final provider = HostBookingProvider()..onDataChanged = () => changed++;
        await http.runWithClient(() async {
          final first = provider.fetchBookings(status: 'confirmed');
          await provider.fetchBookings(status: 'pending');
          slow.complete();
          await first;
          expect(provider.bookings.map((b) => b.id), [52]);
          expect(provider.isLoading, isFalse);

          expect(await provider.confirmBooking(52), isTrue);
          expect(changed, 1);
        }, () => client);
      },
    );

    test(
      'HostRoomProvider: đổi trạng thái lọc khi đang tải thì kết quả mới nhất thắng',
      () async {
        final slow = Completer<void>();
        final client = MockClient((req) async {
          if (req.url.path.endsWith('/room/my-rooms')) {
            final status = req.url.queryParameters['trang_thai'];
            if (status == 'approved') await slow.future;
            return _okJson({
              'totalItem': 1,
              'totalPage': 1,
              'page': 1,
              'pageSize': 10,
              'items': [
                {
                  ..._sampleRoom(),
                  'id': status == 'approved' ? 61 : 62,
                  'trang_thai': status,
                },
              ],
            });
          }
          return _handleHostRequest(req);
        });
        final provider = HostRoomProvider();
        await http.runWithClient(() async {
          final first = provider.fetchRooms(trangThai: 'approved');
          await provider.fetchRooms(trangThai: 'pending');
          slow.complete();
          await first;
          expect(provider.rooms.map((r) => r.id), [62]);
        }, () => client);
      },
    );

    testWidgets(
      'Đơn pending đã thanh toán hiện "Chờ xác nhận", thẻ không lặp chữ "Đã thanh toán"',
      (tester) async {
        final booking = HostBookingModel.fromJson({
          ..._sampleBooking(),
          'ThanhToan': [paidPayment(24)],
        });
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: HostBookingCard(booking: booking, onTap: () {}),
              ),
            ),
          ),
        );
        expect(HostStatusChip.booking(booking).label, 'Chờ xác nhận');
        expect(find.text('Chờ xác nhận'), findsOneWidget);
        expect(find.text('Đã thanh toán'), findsOneWidget);
      },
    );

    testWidgets('Tổng quan Host không tràn ở màn 320px', (tester) async {
      tester.view.physicalSize = const Size(960, 1920);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final client = MockClient((req) => _handleHostRequest(req));
      final auth = await _createSignedInHostAuth(tester, client);
      final dashboard = HostDashboardProvider();
      await http.runWithClient(() async {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<HostDashboardProvider>.value(
                value: dashboard,
              ),
            ],
            child: const MaterialApp(home: HostScreen()),
          ),
        );
        await _pumpSettledFrames(tester);
        expect(find.text('Cần làm hôm nay'), findsOneWidget);
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
        await _pumpSettledFrames(tester);
        expect(tester.takeException(), isNull);
      }, () => client);
    });
  });
}
