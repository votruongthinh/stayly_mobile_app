import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_stayly/core/theme/app_theme.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/local_storage.dart';
import 'package:app_stayly/models/admin/admin_models.dart';
import 'package:app_stayly/models/host/host_request_model.dart';
import 'package:app_stayly/models/host/host_room_page.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/admin/admin_dashboard_provider.dart';
import 'package:app_stayly/providers/admin/admin_provider_helpers.dart';
import 'package:app_stayly/providers/admin/admin_reviews_provider.dart';
import 'package:app_stayly/providers/admin/admin_rooms_provider.dart';
import 'package:app_stayly/providers/admin/admin_transactions_provider.dart';
import 'package:app_stayly/providers/admin/admin_users_provider.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/providers/comment/comment_provider.dart';
import 'package:app_stayly/providers/favorite/favorite_provider.dart';
import 'package:app_stayly/providers/location/location_provider.dart';
import 'package:app_stayly/providers/notification/notification_provider.dart';
import 'package:app_stayly/providers/payment/payment_provider.dart';
import 'package:app_stayly/providers/profile/profile_provider.dart';
import 'package:app_stayly/providers/room/room_provider.dart';
import 'package:app_stayly/providers/vip/vip_provider.dart';
import 'package:app_stayly/providers/voucher/voucher_provider.dart';
import 'package:app_stayly/routes/app_router.dart';
import 'package:app_stayly/screens/admin/admin_profile_screen.dart';
import 'package:app_stayly/screens/admin/admin_reviews_screen.dart';
import 'package:app_stayly/screens/admin/admin_rooms_screen.dart';
import 'package:app_stayly/screens/admin/admin_screen.dart';
import 'package:app_stayly/screens/admin/admin_transactions_screen.dart';
import 'package:app_stayly/screens/admin/admin_users_screen.dart';
import 'package:app_stayly/screens/admin/admin_vouchers_screen.dart';
import 'package:app_stayly/services/comment/comment_service.dart';
import 'package:app_stayly/services/profile_service.dart';
import 'package:app_stayly/services/room_service.dart';
import 'package:app_stayly/services/vip_service.dart';
import 'package:app_stayly/widgets/common/stayly_confirm_dialog.dart';
import 'package:app_stayly/widgets/common/stayly_detail_section.dart';
import 'package:app_stayly/widgets/common/stayly_pagination.dart';
import 'package:app_stayly/widgets/common/stayly_stat_card.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/profile/profile_avatar_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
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

Map<String, dynamic> _adminUserJson({
  int id = 1,
  String name = 'Nguyễn Văn Quản Trị',
  int roleId = 1,
}) => {
  'id': id,
  'name': name,
  'email': roleId == 1 ? 'admin@stayly.vn' : 'user$id@stayly.vn',
  'phone': '0912345678',
  'gender': true,
  'birth_day': '1995-05-20T00:00:00.000Z',
  'avatar': null,
  'roleId': roleId,
  'createdAt': '2026-01-01T00:00:00.000Z',
};

Map<String, dynamic> _sampleAdminRoom({String trangThai = 'pending'}) => {
  'id': 18,
  'ten_phong': 'Villa Đà Lạt Đồi Thông',
  'khach': 4,
  'phong_ngu': 2,
  'giuong': 2,
  'phong_tam': 2,
  'mo_ta': 'Không gian yên tĩnh giữa rừng thông.',
  'gia_tien': 2400000,
  'wifi': true,
  'dieu_hoa': true,
  'bep': true,
  'do_xe': true,
  'vi_tri_Id': 1,
  'host_id': 3,
  'loai_hinh_id': 3,
  'trang_thai': trangThai,
  'ViTri': {
    'id': 1,
    'ten_vi_tri': 'Phường 3',
    'tinh_thanh': 'Đà Lạt',
    'quoc_gia': 'Việt Nam',
  },
  'LoaiHinhKinhDoanh': {'id': 3, 'ten_loai': 'Biệt thự'},
  'HinhAnhPhong': const [],
  'createdAt': '2026-11-10T00:00:00.000Z',
  'updatedAt': '2026-11-10T00:00:00.000Z',
};

Map<String, dynamic> _sampleAdminBooking() => {
  'id': 42,
  'ma_phong': 18,
  'ma_nguoi_dat': 12,
  'ngay_den': '2026-12-20T07:00:00.000Z',
  'ngay_di': '2026-12-22T05:00:00.000Z',
  'so_luong_khach': 2,
  'so_nguoi_lon': 2,
  'so_tre_em': 0,
  'so_thu_cung': 0,
  'gia_don_vi': 2400000,
  'tong_tien': 4800000,
  'trang_thai': 'pending',
  'createdAt': '2026-11-19T08:00:00.000Z',
  'Phong': _sampleAdminRoom(trangThai: 'approved'),
  'NguoiDung': {
    'id': 12,
    'name': 'Trần Minh Khách',
    'email': 'khach@stayly.vn',
    'phone': '0987654321',
  },
  'ThanhToan': [
    {
      'id': 88,
      'dat_phong_id': 42,
      'ma_nguoi_dung': 12,
      'so_tien': 4800000,
      'phuong_thuc': 'MOCK_WALLET',
      'order_id': 'MOCKPAY-42-TEST',
      'trans_id': 'TR-42-88',
      'trang_thai': 'PAID',
      'ghi_chu': 'Thanh toán thành công',
      'paid_at': '2026-11-19T08:05:00.000Z',
      'createdAt': '2026-11-19T08:00:00.000Z',
    },
  ],
};

Future<http.Response> _handleAdminRequest(
  http.Request request, {
  bool returnForbidden = false,
}) async {
  final path = request.url.path;

  if (path.endsWith('/auth/refresh-token')) {
    return _okJson({
      'accessToken': 'admin-access',
      'refreshToken': 'admin-refresh',
      'user': _adminUserJson(),
    }, statusCode: 201);
  }

  if (path.endsWith('/users/me')) {
    return _okJson({'user': _adminUserJson()});
  }

  if (returnForbidden && path.contains('/bookings/admin')) {
    return http.Response(
      jsonEncode({'message': 'Bạn không có quyền truy cập khu vực quản trị.'}),
      403,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

  if (path.endsWith('/notifications/my-notifications')) {
    return _okJson({'items': const [], 'unreadCount': 2});
  }

  if (path.endsWith('/bookings/admin/analytics')) {
    return _okJson({
      'item': {
        'summary': {
          'totalRevenue': 36000000,
          'revenueToday': 4800000,
          'revenueThisWeek': 12000000,
          'revenueThisMonth': 36000000,
          'totalBookings': 15,
          'activeBookings': 6,
          'paidBookings': 10,
        },
        'revenueByDay': [
          {'key': '2026-11-18', 'label': 'T4', 'amount': 2400000},
          {'key': '2026-11-19', 'label': 'T5', 'amount': 4800000},
        ],
        'revenueByWeek': [
          {'key': '2026-11-16', 'label': 'Tuần 16/11', 'amount': 12000000},
        ],
        'revenueByMonth': [
          {'key': '2026-11-01', 'label': 'T11/26', 'amount': 36000000},
        ],
        'bookingsByBusinessType': const [],
        'bookingsByRoom': const [],
      },
    });
  }

  if (path.endsWith('/bookings/admin/42')) {
    return _okJson({'item': _sampleAdminBooking()});
  }

  if (path.endsWith('/bookings/admin')) {
    return _okJson({
      'totalItem': 1,
      'totalPage': 1,
      'page': 1,
      'pageSize': 10,
      'items': [_sampleAdminBooking()],
    });
  }

  if (path.endsWith('/payments/admin')) {
    return _okJson({
      'totalItem': 1,
      'totalPage': 1,
      'page': 1,
      'pageSize': 10,
      'items': [
        {
          'id': 88,
          'dat_phong_id': 42,
          'ma_nguoi_dung': 12,
          'so_tien': 4800000,
          'phuong_thuc': 'MOCK_WALLET',
          'order_id': 'MOCKPAY-42-TEST',
          'trans_id': 'TR-42-88',
          'trang_thai': 'PAID',
          'paid_at': '2026-11-19T08:05:00.000Z',
          'createdAt': '2026-11-19T08:00:00.000Z',
          'NguoiDung': {
            'id': 12,
            'name': 'Trần Minh Khách',
            'email': 'khach@stayly.vn',
          },
          'DatPhong': {
            'id': 42,
            'trang_thai': 'pending',
            'tong_tien': 4800000,
            'Phong': {'id': 18, 'ten_phong': 'Villa Đà Lạt Đồi Thông'},
          },
        },
      ],
    });
  }

  if (path.endsWith('/host/requests')) {
    return _okJson({
      'totalItem': 1,
      'totalPage': 1,
      'page': 1,
      'pageSize': 10,
      'items': [
        {
          'id': 7,
          'user_id': 20,
          'cccd': '079095001234',
          'so_dien_thoai': '0911223344',
          'ly_do_dang_ky': 'Có 2 căn hộ tại Đà Lạt',
          'trang_thai': 'pending',
          'createdAt': '2026-11-18T10:00:00.000Z',
          'NguoiDung': _adminUserJson(id: 20, name: 'Lê Chủ Nhà', roleId: 2),
        },
      ],
    });
  }

  if (path.endsWith('/users/search')) {
    return _okJson({
      'totalItem': 2,
      'totalPage': 1,
      'page': 1,
      'pageSize': 10,
      'items': [
        _adminUserJson(),
        _adminUserJson(id: 20, name: 'Lê Chủ Nhà', roleId: 3),
      ],
    });
  }

  if (path.endsWith('/room/admin/18')) {
    return _okJson({'item': _sampleAdminRoom(trangThai: 'pending')});
  }

  if (path.endsWith('/room/admin')) {
    return _okJson({
      'totalItem': 1,
      'totalPage': 1,
      'page': 1,
      'pageSize': 10,
      'items': [_sampleAdminRoom(trangThai: 'pending')],
    });
  }

  if (path.endsWith('/locations')) {
    return _okJson({
      'totalItem': 1,
      'totalPage': 1,
      'page': 1,
      'pageSize': 10,
      'items': [
        {
          'id': 1,
          'ten_vi_tri': 'Phường 3',
          'tinh_thanh': 'Đà Lạt',
          'quoc_gia': 'Việt Nam',
          'Phong': const [],
        },
      ],
    });
  }

  if (path.endsWith('/comments')) {
    return _okJson({
      'totalItem': 1,
      'totalPage': 1,
      'page': 1,
      'pageSize': 10,
      'averageRating': 4.5,
      'items': [
        {
          'id': 9,
          'ma_phong': 18,
          'ma_nguoi_binh_luan': 12,
          'ngay_binh_luan': '2026-11-18T09:00:00.000Z',
          'noi_dung': 'Phòng sạch đẹp, chủ nhà hỗ trợ tận tình.',
          'sao_binh_luan': 5,
          'NguoiDung': {'id': 12, 'name': 'Trần Minh Khách'},
          'Phong': {'id': 18, 'ten_phong': 'Villa Đà Lạt Đồi Thông'},
        },
      ],
    });
  }

  return _okJson({'items': const []});
}

Future<AuthProvider> _createSignedInAdminAuth(
  WidgetTester tester,
  MockClient client,
) async {
  FlutterSecureStorage.setMockInitialValues({
    accessTokenKey: 'old-admin-access',
    refreshTokenKey: 'old-admin-refresh',
    onboardingCompleteKey: 'true',
  });
  final auth = http.runWithClient(() => AuthProvider(), () => client);
  for (var i = 0; i < 60 && auth.isInitializing; i++) {
    await tester.pump(const Duration(milliseconds: 10));
  }
  return auth;
}

Future<void> _pumpSettled(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 25));
  }
}

Widget _wrapWithAdminProviders({
  required AuthProvider auth,
  required Widget child,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
      ChangeNotifierProvider(create: (_) => ProfileProvider()),
      ChangeNotifierProvider(create: (_) => NotificationProvider()),
      ChangeNotifierProvider(create: (_) => AdminDashboardProvider()),
      ChangeNotifierProvider(create: (_) => AdminUsersProvider()),
      ChangeNotifierProvider(create: (_) => AdminRoomsProvider()),
      ChangeNotifierProvider(create: (_) => AdminTransactionsProvider()),
      ChangeNotifierProvider(create: (_) => AdminReviewsProvider()),
    ],
    child: MaterialApp(theme: AppTheme.light, home: child),
  );
}

// Service giả: request đầu tiên treo cho tới khi [gate] mở, để bấm lần 2 xảy ra lúc đang gửi.
class _GatedRoomService extends RoomService {
  _GatedRoomService(this.gate);
  final Completer<void> gate;
  int calls = 0;

  @override
  Future<String> approveRoomByAdmin(int roomId) async {
    calls++;
    await gate.future;
    return 'ok';
  }
}

class _GatedProfileService extends ProfileService {
  _GatedProfileService(this.gate);
  final Completer<void> gate;
  int deleteCalls = 0;
  int approveCalls = 0;

  @override
  Future<void> deleteAdminUser(int userId) async {
    deleteCalls++;
    await gate.future;
  }

  @override
  Future<HostRequestModel> approveHostRequest(int id) async {
    approveCalls++;
    await gate.future;
    throw StateError('không dùng tới');
  }
}

class _GatedCommentService extends CommentService {
  _GatedCommentService(this.gate);
  final Completer<void> gate;
  int calls = 0;

  @override
  Future<void> deleteComment(int commentId) async {
    calls++;
    await gate.future;
  }
}

// Mỗi lần gọi treo riêng theo bộ lọc, để test tự chọn response nào về trước.
class _OrderedAdminRoomService extends RoomService {
  final pending = <String, Completer<HostRoomPage>>{};

  @override
  Future<HostRoomPage> getAdminRooms({
    int page = 1,
    int pageSize = 10,
    String? tenPhong,
    String? trangThai,
    int? viTriId,
    int? loaiHinhId,
  }) {
    final completer = Completer<HostRoomPage>();
    pending[trangThai ?? 'all'] = completer;
    return completer.future;
  }
}

HostRoomPage _adminRoomPage(int id) => HostRoomPage(
  items: [
    RoomModel(
      id: id,
      tenPhong: 'Phòng $id',
      giaTien: 0,
      viTriId: 1,
      hostId: 1,
      loaiHinhId: 1,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    ),
  ],
  totalItem: 1,
  totalPage: 1,
  page: 1,
  pageSize: 10,
);

void main() {
  test(
    'P3-2 – đổi bộ lọc nhanh: kết quả của bộ lọc cũ về sau không ghi đè',
    () async {
      final service = _OrderedAdminRoomService();
      final provider = AdminRoomsProvider(roomService: service);

      unawaited(provider.setRoomStatusFilter('pending'));
      unawaited(provider.setRoomStatusFilter('approved'));

      service.pending['approved']!.complete(_adminRoomPage(2));
      await Future<void>.delayed(Duration.zero);
      service.pending['pending']!.complete(_adminRoomPage(1));
      await Future<void>.delayed(Duration.zero);

      expect(provider.roomStatusFilter, 'approved');
      expect(provider.rooms.map((r) => r.id), [2]);
      expect(provider.isLoadingRooms, isFalse);
    },
  );

  test(
    'P3-2 – request cũ về trước không tắt loading của request mới',
    () async {
      final service = _OrderedAdminRoomService();
      final provider = AdminRoomsProvider(roomService: service);

      unawaited(provider.setRoomStatusFilter('pending'));
      unawaited(provider.setRoomStatusFilter('approved'));

      service.pending['pending']!.complete(_adminRoomPage(1));
      await Future<void>.delayed(Duration.zero);

      expect(provider.isLoadingRooms, isTrue);
      expect(provider.rooms, isEmpty);
    },
  );

  group('P0-4 – admin chặn bấm hai lần khi đang gửi', () {
    test('duyệt phòng / xóa người dùng / duyệt Chủ nhà / xóa đánh giá: '
        'chỉ gọi service 1 lần', () async {
      final gate = Completer<void>();
      final rooms = _GatedRoomService(gate);
      final profiles = _GatedProfileService(gate);
      final comments = _GatedCommentService(gate);
      final roomsProvider = AdminRoomsProvider(roomService: rooms);
      final usersProvider = AdminUsersProvider(profileService: profiles);
      final requestsProvider = AdminUsersProvider(profileService: profiles);
      final reviewsProvider = AdminReviewsProvider(commentService: comments);

      for (var i = 0; i < 2; i++) {
        unawaited(roomsProvider.approveRoom(1));
        unawaited(usersProvider.deleteUser(1));
        unawaited(requestsProvider.approveHostRequest(1));
        unawaited(reviewsProvider.deleteComment(1));
      }
      await Future<void>.delayed(Duration.zero);

      expect(rooms.calls, 1);
      expect(profiles.deleteCalls, 1);
      expect(profiles.approveCalls, 1);
      expect(comments.calls, 1);
    });
  });

  TestWidgetsFlutterBinding.ensureInitialized();

  test('AdminPaymentItem chỉ đánh dấu giao dịch PAID của đơn đã hủy', () {
    AdminPaymentItem item(String paymentStatus, String bookingStatus) =>
        AdminPaymentItem.fromJson({
          'id': 1,
          'dat_phong_id': 2,
          'ma_nguoi_dung': 3,
          'so_tien': 1000000,
          'phuong_thuc': 'MOCK_CARD',
          'trang_thai': paymentStatus,
          'DatPhong': {'id': 2, 'trang_thai': bookingStatus},
        });

    expect(item('PAID', 'cancelled').isPaidButBookingCancelled, isTrue);
    expect(item('PAID', 'confirmed').isPaidButBookingCancelled, isFalse);
    expect(item('CANCELLED', 'cancelled').isPaidButBookingCancelled, isFalse);
  });

  test(
    'Global Design System & Google Sans typography invariants hold across lib/',
    () {
      expect(AppTypography.fontFamily, GoogleFonts.googleSans().fontFamily);
      expect(AppTypography.fontFamily, startsWith('GoogleSans'));

      final theme = AppTheme.light;
      final checkedStyles = <TextStyle?>[
        theme.textTheme.displayLarge,
        theme.textTheme.headlineMedium,
        theme.textTheme.titleLarge,
        theme.textTheme.titleMedium,
        theme.textTheme.bodyMedium,
        theme.textTheme.bodySmall,
        theme.textTheme.labelLarge,
        theme.textTheme.labelSmall,
        AppTypography.display,
        AppTypography.heading1,
        AppTypography.heading3,
        AppTypography.body,
        AppTypography.button,
        AppTypography.statistic,
      ];
      for (final style in checkedStyles) {
        expect(style, isNotNull);
        expect(
          style!.fontFamily,
          GoogleFonts.googleSans(fontWeight: style.fontWeight).fontFamily,
        );
        expect(style.fontFamilyFallback, contains('GoogleSans'));
      }

      final libDir = Directory('lib').existsSync()
          ? Directory('lib')
          : Directory('app_stayly/lib');
      expect(libDir.existsSync(), isTrue);

      final w800Files = <String>[];
      final legacyFontFiles = <String>[];
      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is File && entity.path.endsWith('.dart')) {
          final content = entity.readAsStringSync();
          if (content.contains('FontWeight.w800')) w800Files.add(entity.path);
          if (content.contains('BeVietnamPro')) {
            legacyFontFiles.add(entity.path);
          }
        }
      }

      expect(w800Files, isEmpty, reason: 'Không được dùng FontWeight.w800');
      expect(
        legacyFontFiles,
        isEmpty,
        reason: 'Không được còn tham chiếu BeVietnamPro',
      );
    },
  );

  testWidgets(
    'Common Design System widgets handle copy, confirm dialog, Vietnamese & 403',
    (tester) async {
      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map?)?['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      StaylyConfirmResult? dialogResult;
      var unauthorizedTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => SingleChildScrollView(
                child: Column(
                  children: [
                    const StaylyStatCard(
                      label: 'Tổng doanh thu hệ thống',
                      value: '36M',
                      icon: Icons.payments_outlined,
                      subtitle: 'Tiếng Việt: Ắ, Ặ, Ệ, Ồ, Ứ, Đ, đ',
                    ),
                    const StaylyDetailSection(
                      title: 'Chi tiết mã giao dịch',
                      children: [
                        StaylyDetailRow(
                          label: 'Mã đơn hàng',
                          value: 'MOCKPAY-42',
                          copyable: true,
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: () async {
                        dialogResult = await StaylyConfirmDialog.show(
                          context,
                          title: 'Thu hồi quyền',
                          message: 'Nhập lý do thu hồi',
                          showReasonField: true,
                          requireReason: true,
                        );
                      },
                      child: const Text('Mở xác nhận'),
                    ),
                    StaylyUnauthorizedView(
                      onAction: () => unauthorizedTapped = true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.copy_rounded));
      await tester.pump();
      expect(copiedText, 'MOCKPAY-42');
      expect(find.text('Đã sao chép: MOCKPAY-42'), findsOneWidget);

      await tester.tap(find.text('Mở xác nhận'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xác nhận'));
      await tester.pumpAndSettle();
      expect(find.text('Vui lòng nhập Lý do'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'Vi phạm chính sách');
      await tester.tap(find.text('Xác nhận'));
      await tester.pumpAndSettle();
      expect(dialogResult?.confirmed, isTrue);
      expect(dialogResult?.reason, 'Vi phạm chính sách');

      await tester.ensureVisible(find.text('Đăng nhập lại'));
      await tester.tap(find.text('Đăng nhập lại'));
      await tester.pump();
      expect(unauthorizedTapped, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AdminScreen renders Dashboard KPI, queue alert & chart without overflow on phone/tablet',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final client = MockClient((req) => _handleAdminRequest(req));
      final auth = await _createSignedInAdminAuth(tester, client);

      await http.runWithClient(() async {
        await tester.pumpWidget(
          _wrapWithAdminProviders(auth: auth, child: const AdminScreen()),
        );
        await _pumpSettled(tester);

        expect(find.text('Stayly Quản trị'), findsOneWidget);
        expect(find.text('Cần xử lý ngay'), findsOneWidget);
        expect(find.text('1 hồ sơ Chủ nhà chờ duyệt'), findsOneWidget);
        expect(find.text('1 phòng mới chờ duyệt'), findsOneWidget);
        expect(find.text('36M'), findsOneWidget);
        expect(find.text('Biểu đồ doanh thu'), findsOneWidget);
        await tester.drag(find.byType(ListView), const Offset(0, -450));
        await tester.pump();
        expect(find.textContaining('Đơn #42'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }, () => client);
    },
  );

  testWidgets(
    'Avatar trên AppBar mở Hồ sơ Quản trị: bố cục chung, sheet ảnh đại diện, xác nhận đăng xuất',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final client = MockClient((req) => _handleAdminRequest(req));
      final auth = await _createSignedInAdminAuth(tester, client);

      await http.runWithClient(() async {
        final router = GoRouter(
          initialLocation: '/admin',
          routes: [
            GoRoute(
              path: '/admin',
              builder: (_, _) => const AdminScreen(),
              routes: [
                GoRoute(
                  path: 'profile',
                  builder: (_, _) => const AdminProfileScreen(),
                ),
              ],
            ),
          ],
        );
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider(create: (_) => ProfileProvider()),
              ChangeNotifierProvider(create: (_) => NotificationProvider()),
              ChangeNotifierProvider(create: (_) => AdminDashboardProvider()),
            ],
            child: MaterialApp.router(
              theme: AppTheme.light,
              routerConfig: router,
            ),
          ),
        );
        await _pumpSettled(tester);

        await tester.tap(find.byTooltip('Tài khoản quản trị'));
        await _pumpSettled(tester);

        expect(find.byType(AdminProfileScreen), findsOneWidget);
        expect(find.text('Chào mừng, Nguyễn Văn Quản Trị'), findsOneWidget);
        expect(find.text('admin@stayly.vn'), findsOneWidget);
        expect(find.text('Quản trị viên'), findsOneWidget);
        expect(find.text('Tài khoản của tôi'), findsOneWidget);
        expect(find.text('Thông báo quản trị'), findsOneWidget);
        expect(find.text('Quản lý tài khoản'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byType(AirbnbProfileAvatar));
        await _pumpSettled(tester);
        expect(find.text('Ảnh đại diện'), findsOneWidget);
        expect(find.text('Bạn chưa có ảnh đại diện'), findsOneWidget);
        await tester.tap(find.text('Hủy'));
        await _pumpSettled(tester);

        await tester.tap(find.byKey(const Key('admin_profile_logout_item')));
        await _pumpSettled(tester);
        expect(
          find.text('Bạn có chắc chắn muốn đăng xuất khỏi phiên quản trị?'),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(TextButton, 'Đóng'));
        await _pumpSettled(tester);
        expect(auth.isAuthenticated, isTrue);

        await tester.tap(find.byTooltip('Quay lại'));
        await _pumpSettled(tester);
        expect(find.byType(AdminProfileScreen), findsNothing);
        expect(find.text('Stayly Quản trị'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }, () => client);
    },
  );

  testWidgets(
    'AdminScreen displays StaylyUnauthorizedView when backend rejects with 403',
    (tester) async {
      final client = MockClient(
        (req) => _handleAdminRequest(req, returnForbidden: true),
      );
      final auth = await _createSignedInAdminAuth(tester, client);

      await http.runWithClient(() async {
        await tester.pumpWidget(
          _wrapWithAdminProviders(auth: auth, child: const AdminScreen()),
        );
        await _pumpSettled(tester);

        expect(find.text('Không có quyền truy cập'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }, () => client);
    },
  );

  testWidgets(
    'Admin tabs Users, Rooms, Transactions & Reviews switch segments without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final client = MockClient((req) => _handleAdminRequest(req));
      final auth = await _createSignedInAdminAuth(tester, client);

      await http.runWithClient(() async {
        await tester.pumpWidget(
          _wrapWithAdminProviders(auth: auth, child: const AdminUsersScreen()),
        );
        await _pumpSettled(tester);
        expect(find.text('Nguyễn Văn Quản Trị'), findsOneWidget);
        await tester.tap(find.text('Hồ sơ Chủ nhà'));
        await _pumpSettled(tester);
        expect(find.text('Lê Chủ Nhà'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          _wrapWithAdminProviders(auth: auth, child: const AdminRoomsScreen()),
        );
        await _pumpSettled(tester);
        expect(find.text('Villa Đà Lạt Đồi Thông'), findsOneWidget);
        await tester.tap(find.text('Địa điểm'));
        await _pumpSettled(tester);
        expect(find.text('Phường 3, Đà Lạt'), findsOneWidget);
        await tester.tap(find.text('Đánh giá'));
        await _pumpSettled(tester);
        expect(
          find.text('Phòng sạch đẹp, chủ nhà hỗ trợ tận tình.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          _wrapWithAdminProviders(
            auth: auth,
            child: const AdminTransactionsScreen(),
          ),
        );
        await _pumpSettled(tester);
        expect(find.textContaining('Đơn #42'), findsOneWidget);
        await tester.tap(find.text('Thanh toán'));
        await _pumpSettled(tester);
        expect(find.text('Đã thanh toán'), findsNWidgets(2));
        expect(find.textContaining('MOCKPAY-42-TEST'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          _wrapWithAdminProviders(
            auth: auth,
            child: const AdminReviewsScreen(),
          ),
        );
        await _pumpSettled(tester);
        expect(find.textContaining('4.5 ★'), findsOneWidget);
        expect(
          find.text('Phòng sạch đẹp, chủ nhà hỗ trợ tận tình.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }, () => client);
    },
  );

  testWidgets(
    'Địa điểm: hiện tọa độ trung tâm và form gửi vĩ độ/kinh độ (kiểm tra khoảng giá trị)',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Map<String, dynamic>? createdBody;
      final client = MockClient((req) async {
        if (req.method == 'POST' && req.url.path.endsWith('/locations')) {
          createdBody = jsonDecode(req.body) as Map<String, dynamic>;
          return _okJson({'id': 2, ...createdBody!});
        }
        return _handleAdminRequest(req);
      });
      final auth = await _createSignedInAdminAuth(tester, client);

      await http.runWithClient(() async {
        await tester.pumpWidget(
          _wrapWithAdminProviders(auth: auth, child: const AdminRoomsScreen()),
        );
        await _pumpSettled(tester);
        await tester.tap(find.text('Địa điểm'));
        await _pumpSettled(tester);
        expect(find.textContaining('Chưa có tọa độ'), findsOneWidget);

        await tester.tap(find.text('Thêm'));
        await _pumpSettled(tester);
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Tên khu vực / quận'),
          'Bà Nà Hills',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Tỉnh / Thành phố'),
          'Đà Nẵng',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Vĩ độ (latitude)'),
          '95',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Kinh độ (longitude)'),
          '107,9883',
        );
        await tester.tap(find.text('Tạo địa điểm'));
        await _pumpSettled(tester);
        expect(find.text('Vĩ độ phải từ -90 đến 90'), findsOneWidget);
        expect(createdBody, isNull);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Vĩ độ (latitude)'),
          '15.9952',
        );
        await tester.tap(find.text('Tạo địa điểm'));
        await _pumpSettled(tester);
        expect(createdBody?['vi_do_trung_tam'], 15.9952);
        expect(createdBody?['kinh_do_trung_tam'], 107.9883);
        expect(tester.takeException(), isNull);
      }, () => client);
    },
  );

  testWidgets(
    'StaylyPagination (mobile): cuộn tới cuối tự tải trang kế đúng 1 lần; lỗi thì "Thử lại"; hết thì báo đã hiển thị tất cả',
    (tester) async {
      final requested = <int>[];
      Future<void> pumpFooter({
        required int page,
        required int totalPage,
        bool isLoading = false,
      }) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                const SizedBox(height: 100, child: Text('Mục 1')),
                StaylyPagination(
                  page: page,
                  totalPage: totalPage,
                  isLoading: isLoading,
                  onPageChanged: requested.add,
                ),
              ],
            ),
          ),
        ),
      );

      await pumpFooter(page: 1, totalPage: 3);
      await tester.pump();
      expect(requested, [2]);
      expect(find.text('Trang trước'), findsNothing);

      await pumpFooter(page: 1, totalPage: 3, isLoading: true);
      await tester.pump();
      expect(requested, [2]);

      await pumpFooter(page: 1, totalPage: 3);
      await tester.pump();
      expect(requested, [2]);
      await tester.tap(find.text('Thử lại'));
      await tester.pump();
      expect(requested, [2, 2]);

      await pumpFooter(page: 2, totalPage: 3);
      await tester.pump();
      expect(requested, [2, 2, 3]);

      await pumpFooter(page: 3, totalPage: 3);
      await tester.pump();
      expect(find.text('Đã hiển thị tất cả'), findsOneWidget);
      expect(requested, [2, 2, 3]);
    },
  );

  testWidgets(
    'Địa điểm (mobile): cuộn tới cuối nối thêm trang 2 vào danh sách thay vì thay thế',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Map<String, dynamic> locationPage(int page) => {
        'totalItem': 2,
        'totalPage': 2,
        'page': page,
        'pageSize': 1,
        'items': [
          {
            'id': page,
            'ten_vi_tri': page == 1 ? 'Phường 3' : 'Bãi Sau',
            'tinh_thanh': page == 1 ? 'Đà Lạt' : 'Vũng Tàu',
            'quoc_gia': 'Việt Nam',
            'Phong': const [],
          },
        ],
      };
      final client = MockClient((req) async {
        if (req.method == 'GET' && req.url.path.endsWith('/locations')) {
          final page = int.tryParse(req.url.queryParameters['page'] ?? '') ?? 1;
          return _okJson(locationPage(page));
        }
        return _handleAdminRequest(req);
      });
      final auth = await _createSignedInAdminAuth(tester, client);

      await http.runWithClient(() async {
        await tester.pumpWidget(
          _wrapWithAdminProviders(auth: auth, child: const AdminRoomsScreen()),
        );
        await _pumpSettled(tester);
        await tester.tap(find.text('Địa điểm'));
        await _pumpSettled(tester);

        expect(find.text('Phường 3, Đà Lạt'), findsOneWidget);
        expect(find.text('Bãi Sau, Vũng Tàu'), findsOneWidget);
        expect(find.text('Đã hiển thị tất cả'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }, () => client);
    },
  );

  testWidgets(
    'AdminBottomNavShell switches between NavigationBar and Tablet NavigationRail',
    (tester) async {
      final client = MockClient((req) => _handleAdminRequest(req));
      final auth = await _createSignedInAdminAuth(tester, client);

      await http.runWithClient(() async {
        tester.view.physicalSize = const Size(960, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final appRouter = AppRouter(auth);
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider(create: (_) => ProfileProvider()),
              ChangeNotifierProvider(create: (_) => RoomProvider()),
              ChangeNotifierProvider(create: (_) => CommentProvider()),
              ChangeNotifierProvider(create: (_) => LocationProvider()),
              ChangeNotifierProvider(create: (_) => BookingProvider()),
              ChangeNotifierProvider(create: (_) => PaymentProvider()),
              ChangeNotifierProvider(create: (_) => NotificationProvider()),
              ChangeNotifierProvider(create: (_) => FavoriteProvider()),
              ChangeNotifierProvider(create: (_) => AdminDashboardProvider()),
              ChangeNotifierProvider(create: (_) => AdminUsersProvider()),
              ChangeNotifierProvider(create: (_) => AdminRoomsProvider()),
              ChangeNotifierProvider(
                create: (_) => AdminTransactionsProvider(),
              ),
              ChangeNotifierProvider(create: (_) => AdminReviewsProvider()),
              ChangeNotifierProvider(create: (_) => VipProvider()),
              ChangeNotifierProvider(create: (_) => VoucherProvider()),
            ],
            child: MaterialApp.router(
              theme: AppTheme.light,
              routerConfig: appRouter.router,
            ),
          ),
        );
        await _pumpSettled(tester);

        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.byKey(const ValueKey('stayly_bottom_nav')), findsNothing);
        expect(find.text('Stayly Quản trị'), findsOneWidget);

        await tester.tap(find.text('Ưu đãi'));
        await _pumpSettled(tester);
        expect(find.text('Ưu đãi & Hạng VIP'), findsOneWidget);
        expect(find.text('Hạng VIP (5 cấp)'), findsOneWidget);
        expect(find.text('Quản lý Voucher'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }, () => client);
    },
  );

  testWidgets(
    'Phase 3: Dashboard Admin ở 320px có hàng chờ duyệt, Quản lý khác và không còn nút Đăng xuất trên AppBar',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final client = MockClient((req) => _handleAdminRequest(req));
      final auth = await _createSignedInAdminAuth(tester, client);

      await http.runWithClient(() async {
        await tester.pumpWidget(
          _wrapWithAdminProviders(auth: auth, child: const AdminScreen()),
        );
        await _pumpSettled(tester);

        expect(find.byTooltip('Đăng xuất'), findsNothing);
        expect(find.byTooltip('Tài khoản quản trị'), findsOneWidget);
        expect(find.text('1 hồ sơ Chủ nhà chờ duyệt'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Hạng VIP'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Quản lý khác'), findsOneWidget);
        for (final label in const [
          'Địa điểm',
          'Đánh giá',
          'Voucher',
          'Hạng VIP',
        ]) {
          expect(find.text(label), findsOneWidget, reason: label);
        }
        expect(tester.takeException(), isNull);
      }, () => client);
    },
  );

  testWidgets(
    'Phase 3: Form tạo voucher chặn số sai thay vì âm thầm dùng giá trị mặc định',
    (tester) async {
      Map<String, dynamic>? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    result = await Navigator.of(ctx).push<Map<String, dynamic>>(
                      MaterialPageRoute(
                        builder: (_) => const AdminVoucherFormPage(),
                      ),
                    );
                  },
                  child: const Text('MỞ FORM'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('MỞ FORM'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('voucher_form_submit')));
      await tester.pumpAndSettle();
      expect(find.text('Nhập mã voucher'), findsOneWidget);
      expect(find.text('Nhập tên chương trình'), findsOneWidget);
      expect(result, isNull);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Mã voucher *'),
        'sale10',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Tên chương trình *'),
        'Giảm mùa hè',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Phần trăm giảm (1–100) *'),
        '150',
      );
      await tester.tap(find.byKey(const ValueKey('voucher_form_submit')));
      await tester.pumpAndSettle();
      expect(find.text('Phần trăm giảm phải từ 1 đến 100'), findsOneWidget);
      expect(result, isNull);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Phần trăm giảm (1–100) *'),
        '20',
      );
      await tester.tap(find.byKey(const ValueKey('voucher_form_submit')));
      await tester.pumpAndSettle();
      expect(result, isNotNull);
      expect(result!['ma_voucher'], 'SALE10');
      expect(result!['gia_tri_giam'], 20.0);
      expect(result!['so_luong_phat_hanh'], 100);
      expect(result!['gioi_han_moi_khach'], 1);
      expect(result!['hang_vip_toi_thieu_id'], isNull);
      expect(tester.takeException(), isNull);
    },
  );

  test('P1-1 – parseAdminProviderError đọc mọi lỗi kế thừa ApiException', () {
    final parsed = parseAdminProviderError(
      const VipException('Hết phiên', statusCode: 401),
    );
    expect(parsed.message, 'Hết phiên');
    expect(parsed.unauthorized, isTrue);

    final notApi = parseAdminProviderError(StateError('x'), fallback: 'Lỗi');
    expect(notApi.message, 'Lỗi');
    expect(notApi.unauthorized, isFalse);
  });

  testWidgets('StaylyConfirmDialog dùng confirmColor cho nút xác nhận', (
    tester,
  ) async {
    const green = Color(0xFF008A5B);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => StaylyConfirmDialog.show(
              context,
              title: 'Xác nhận nhận phòng',
              message: 'Khách đã đến?',
              confirmLabel: 'Đã nhận phòng',
              confirmColor: green,
            ),
            child: const Text('Mở'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở'));
    await tester.pumpAndSettle();

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Đã nhận phòng'),
    );
    expect(button.style?.backgroundColor?.resolve({}), green);
  });
}
