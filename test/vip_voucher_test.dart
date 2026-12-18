import 'dart:convert';

import 'package:app_stayly/core/theme/app_theme.dart';
import 'package:app_stayly/core/utils/local_storage.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/vip/vip_model.dart';
import 'package:app_stayly/models/voucher/voucher_model.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/providers/favorite/favorite_provider.dart';
import 'package:app_stayly/providers/vip/vip_provider.dart';
import 'package:app_stayly/providers/voucher/voucher_provider.dart';
import 'package:app_stayly/screens/admin/admin_promotions_screen.dart';
import 'package:app_stayly/screens/admin/admin_vip_screen.dart';
import 'package:app_stayly/screens/home/trips_screen.dart';
import 'package:app_stayly/screens/vip/vip_membership_screen.dart';
import 'package:app_stayly/screens/voucher/voucher_hub_screen.dart';
import 'package:app_stayly/services/vip_service.dart';
import 'package:app_stayly/widgets/trip/trip_detail_modal.dart';
import 'package:app_stayly/widgets/trip/trip_invoice_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

class _AdminVipFakeService extends VipService {
  final payloads = <Map<String, dynamic>>[];

  static const tier = VipTierModel(
    id: 1,
    maHang: 'SILVER',
    tenHang: 'Bạc',
    thuTuCap: 1,
    chiTieuToiThieu: 1000000,
    soDonToiThieu: 1,
    chiTieuDuyTri: 0,
    soDonDuyTri: 0,
    tyLeGiamGia: 5,
    trangThai: 'ACTIVE',
  );

  @override
  Future<List<VipTierModel>> getAdminTiers() async => [tier];

  @override
  Future<List<VipMemberModel>> getAdminMembers({
    String? search,
    int? hangVipId,
    String? trangThai,
  }) async => [];

  @override
  Future<VipTierModel> updateAdminTier(
    int id,
    Map<String, dynamic> payload,
  ) async {
    payloads.add(payload);
    return tier;
  }
}

void main() {
  group('P0-3 – AdminVipScreen kiểm tra số nhập khi sửa hạng', () {
    Future<_AdminVipFakeService> openEditDialog(WidgetTester tester) async {
      final service = _AdminVipFakeService();
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => VipProvider(vipService: service),
          child: const MaterialApp(home: AdminVipScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Chỉnh sửa hạng'));
      await tester.pumpAndSettle();
      return service;
    }

    Finder field(String label) => find.widgetWithText(TextFormField, label);

    testWidgets('nhập "abc" hoặc % > 100 → không gửi, hiện lỗi', (
      tester,
    ) async {
      final service = await openEditDialog(tester);

      await tester.enterText(field('Chi tiêu đạt hạng (VND)'), 'abc');
      await tester.enterText(field('% giảm giá VIP'), '150');
      await tester.tap(find.text('Lưu thay đổi'));
      await tester.pumpAndSettle();

      expect(service.payloads, isEmpty);
      expect(find.text('Lưu thay đổi'), findsOneWidget);
      expect(find.text('Nhập số không âm.'), findsOneWidget);
      expect(find.text('Nhập từ 0 đến 100.'), findsOneWidget);
    });

    testWidgets('nhập hợp lệ → gửi đúng số đã nhập', (tester) async {
      final service = await openEditDialog(tester);

      await tester.enterText(field('Chi tiêu đạt hạng (VND)'), '2000000');
      await tester.enterText(field('% giảm giá VIP'), '7.5');
      await tester.tap(find.text('Lưu thay đổi'));
      await tester.pumpAndSettle();

      expect(service.payloads, hasLength(1));
      expect(service.payloads.single['chi_tieu_toi_thieu'], 2000000);
      expect(service.payloads.single['ty_le_giam_gia'], 7.5);
      expect(service.payloads.single['giam_toi_da_moi_don'], isNull);
    });
  });

  group('VIP & Voucher Models Parsing', () {
    test(
      'parses 5 VIP tiers (Đồng -> Diamond) and progress overview cleanly',
      () {
        final overview = MyVipOverviewModel.fromJson({
          'member': {
            'id': 1,
            'ma_nguoi_dung': 10,
            'hang_vip_id': 3,
            'tong_chi_tieu_xet_hang': 18000000,
            'tong_chi_tieu_tich_luy': 25000000,
            'tong_don_hoan_thanh': 5,
            'ngay_dat_hang': '2026-11-23T00:00:00.000Z',
            'ngay_het_han': '2027-11-23T00:00:00.000Z',
            'trang_thai': 'ACTIVE',
            'HangVip': {
              'id': 3,
              'ma_hang': 'GOLD',
              'ten_hang': 'Vàng',
              'thu_tu_cap': 3,
              'chi_tieu_toi_thieu': 15000000,
              'so_don_toi_thieu': 4,
              'chi_tieu_duy_tri': 10000000,
              'so_don_duy_tri': 3,
              'ty_le_giam_gia': 5,
              'giam_toi_da_moi_don': 500000,
              'mau_huy_hieu': '#D4AF37',
              'trang_thai': 'ACTIVE',
              'quyen_loi_list': ['Giảm 5%', 'Voucher Vàng+'],
            },
          },
          'next_tier': {
            'id': 4,
            'ma_hang': 'PLATINUM',
            'ten_hang': 'Platinum',
            'thu_tu_cap': 4,
            'chi_tieu_toi_thieu': 35000000,
            'so_don_toi_thieu': 8,
            'chi_tieu_duy_tri': 25000000,
            'so_don_duy_tri': 5,
            'ty_le_giam_gia': 8,
            'giam_toi_da_moi_don': 1000000,
            'trang_thai': 'ACTIVE',
          },
          'progress': {
            'current_spend': 18000000,
            'target_spend': 35000000,
            'missing_spend': 17000000,
            'spend_percent': 51,
            'current_orders': 5,
            'target_orders': 8,
            'missing_orders': 3,
            'orders_percent': 63,
          },
        });

        expect(overview.member?.hangVip?.tenHang, 'Vàng');
        expect(overview.nextTier?.tenHang, 'Platinum');
        expect(overview.progress?.spendPercent, 51);
        expect(overview.member?.hangVip?.quyenLoiList, hasLength(2));
      },
    );

    test('parses DiscountPreviewModel and BookingModel discount snapshots', () {
      final preview = DiscountPreviewModel.fromJson({
        'so_dem': 2,
        'gia_don_vi': 1000000,
        'tien_phong': 2000000,
        'phu_thu_tre_em': 0,
        'phu_thu_thu_cung': 0,
        'tam_tinh': 2000000,
        'hang_vip_id': 3,
        'ten_hang_vip_snapshot': 'Vàng',
        'ty_le_giam_vip': 5,
        'tien_giam_vip': 100000,
        'voucher_id': 1,
        'ma_voucher_snapshot': 'STAYLY10',
        'tien_giam_voucher': 190000,
        'tong_giam_gia': 290000,
        'tong_tien': 1710000,
        'applied_mode': 'COMBINED',
        'voucher_applied': true,
      });

      expect(preview.tamTinh, 2000000);
      expect(preview.tienGiamVip, 100000);
      expect(preview.tienGiamVoucher, 190000);
      expect(preview.tongGiamGia, 290000);
      expect(preview.tongTien, 1710000);
      expect(preview.voucherApplied, isTrue);

      final booking = BookingModel.fromJson({
        'id': 42,
        'ma_phong': 5,
        'ma_nguoi_dat': 10,
        'ngay_den': '2026-12-01T14:00:00+07:00',
        'ngay_di': '2026-12-03T12:00:00+07:00',
        'so_luong_khach': 2,
        'trang_thai': 'confirmed',
        'tam_tinh': 2000000,
        'ten_hang_vip_snapshot': 'Vàng',
        'ty_le_giam_vip': 5,
        'tien_giam_vip': 100000,
        'ma_voucher_snapshot': 'STAYLY10',
        'tien_giam_voucher': 190000,
        'tong_giam_gia': 290000,
        'tong_tien': 1710000,
      });

      expect(booking.tamTinh, 2000000);
      expect(booking.tenHangVipSnapshot, 'Vàng');
      expect(booking.tienGiamVip, 100000);
      expect(booking.maVoucherSnapshot, 'STAYLY10');
      expect(booking.tienGiamVoucher, 190000);
      expect(booking.tongGiamGia, 290000);
      expect(booking.tongTien, 1710000);
    });

    test(
      'BookingDraft includes voucher_code and voucher_khach_hang_id in toJson',
      () {
        final draft = BookingDraft(
          roomId: 5,
          roomName: 'Villa Đà Lạt',
          checkIn: DateTime.utc(2026, 12, 1, 7),
          checkOut: DateTime.utc(2026, 12, 3, 5),
          guestCount: 2,
          nightlyPrice: 1000000,
          voucherCode: 'stayly10',
          voucherKhachHangId: 9,
        );

        final json = draft.toJson();
        expect(json['voucher_code'], 'STAYLY10');
        expect(json['voucher_khach_hang_id'], 9);
      },
    );
  });

  group('Merged UI Screens (Trips/Saved, Voucher/VIP & Admin Promotions)', () {
    testWidgets(
      'TripsScreen switches between Chuyến đi and Phòng đã lưu without overflow',
      (tester) async {
        FlutterSecureStorage.setMockInitialValues({
          accessTokenKey: 'test-access-token',
          refreshTokenKey: 'test-refresh-token',
        });
        final client = MockClient(
          (_) async => http.Response(
            jsonEncode({'status': 'success', 'statusCode': 200, 'data': []}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        );

        await http.runWithClient(() async {
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider(create: (_) => BookingProvider()),
                ChangeNotifierProvider(create: (_) => FavoriteProvider()),
              ],
              child: MaterialApp(
                theme: AppTheme.light,
                home: const TripsScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Chuyến đi của tôi'), findsOneWidget);
          expect(find.text('Chuyến đi'), findsOneWidget);
          expect(find.text('Phòng đã lưu'), findsOneWidget);
          expect(find.text('Sắp tới'), findsOneWidget);
          expect(find.text('Hoàn tất'), findsOneWidget);
          expect(find.text('Đã hủy'), findsOneWidget);

          await tester.tap(find.text('Hoàn tất'));
          await tester.pumpAndSettle();
          expect(find.text('Chưa có chuyến đi hoàn tất'), findsOneWidget);

          await tester.tap(find.text('Phòng đã lưu'));
          await tester.pumpAndSettle();
          expect(find.byTooltip('Chia sẻ danh sách'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }, () => client);
      },
    );

    testWidgets(
      'TripDetailModal and TripInvoiceModal display VIP and Voucher discount lines accurately',
      (tester) async {
        final discountedBooking = BookingModel.fromJson({
          'id': 77,
          'ma_phong': 5,
          'ma_nguoi_dat': 10,
          'ngay_den': '2026-12-01T07:00:00.000Z',
          'ngay_di': '2026-12-03T05:00:00.000Z',
          'so_luong_khach': 2,
          'trang_thai': 'confirmed',
          'gia_don_vi': 1000000,
          'tien_phong': 2000000,
          'tam_tinh': 2000000,
          'ten_hang_vip_snapshot': 'Vàng',
          'ty_le_giam_vip': 5,
          'tien_giam_vip': 100000,
          'ma_voucher_snapshot': 'STAYLY10',
          'tien_giam_voucher': 190000,
          'tong_giam_gia': 290000,
          'tong_tien': 1710000,
          'Phong': {'id': 5, 'ten_phong': 'Villa Đà Lạt', 'gia_tien': 1000000},
          'ThanhToan': [
            {
              'id': 8,
              'dat_phong_id': 77,
              'so_tien': 1710000,
              'phuong_thuc': 'MOCK_BANK',
              'trang_thai': 'PAID',
            },
          ],
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(body: TripDetailModal(booking: discountedBooking)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Giảm hạng VIP (Vàng)'), findsOneWidget);
        expect(find.text('-100.000 VNĐ'), findsOneWidget);
        expect(find.text('Voucher (STAYLY10)'), findsOneWidget);
        expect(find.text('-190.000 VNĐ'), findsOneWidget);
        expect(find.text('1.710.000 VNĐ'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(body: TripInvoiceModal(booking: discountedBooking)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Giảm hạng VIP (Vàng)'), findsOneWidget);
        expect(find.text('-100.000 VNĐ'), findsOneWidget);
        expect(find.text('Voucher (STAYLY10)'), findsOneWidget);
        expect(find.text('-190.000 VNĐ'), findsOneWidget);
        expect(find.text('1.710.000 VNĐ'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'VoucherHubScreen merges Săn mã, Ví & Hạng VIP and AdminPromotionsScreen merges VIP & Voucher',
      (tester) async {
        FlutterSecureStorage.setMockInitialValues({
          accessTokenKey: 'test-access-token',
          refreshTokenKey: 'test-refresh-token',
        });
        final client = MockClient((req) async {
          if (req.url.path.endsWith('/vip/me')) {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'statusCode': 200,
                'data': {
                  'item': {
                    'member': null,
                    'next_tier': null,
                    'progress': null,
                    'all_tiers': [],
                    'recent_history': [],
                  },
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response(
            jsonEncode({
              'status': 'success',
              'statusCode': 200,
              'data': {'items': []},
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        });

        await http.runWithClient(() async {
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider(create: (_) => VoucherProvider()),
                ChangeNotifierProvider(create: (_) => VipProvider()),
              ],
              child: MaterialApp(
                theme: AppTheme.light,
                home: const VoucherHubScreen(embeddedInShell: true),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Voucher & Ưu đãi'), findsOneWidget);
          expect(find.text('Hạng VIP'), findsOneWidget);

          await tester.tap(find.text('Hạng VIP'));
          await tester.pumpAndSettle();
          expect(find.text('Stayly VIP là gì?'), findsOneWidget);
          expect(find.text('Tìm ưu đãi'), findsNothing);

          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider(create: (_) => VoucherProvider()),
                ChangeNotifierProvider(create: (_) => VipProvider()),
              ],
              child: MaterialApp(
                theme: AppTheme.light,
                home: const AdminPromotionsScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Ưu đãi & Hạng VIP'), findsOneWidget);
          expect(find.text('Hạng VIP (5 cấp)'), findsOneWidget);
          expect(find.text('Quản lý Voucher'), findsOneWidget);

          await tester.tap(find.text('Quản lý Voucher'));
          await tester.pumpAndSettle();
          expect(find.text('Tạo Voucher'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }, () => client);
      },
    );

    testWidgets(
      'VipMembershipScreen renders overlapping card, 5-tier stepper, interactive benefits matrix and accordion',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        FlutterSecureStorage.setMockInitialValues({
          accessTokenKey: 'test-access-token',
          refreshTokenKey: 'test-refresh-token',
        });

        final tiersJson = [
          {
            'id': 1,
            'ma_hang': 'BRONZE',
            'ten_hang': 'Đồng',
            'thu_tu_cap': 1,
            'chi_tieu_toi_thieu': 0,
            'so_don_toi_thieu': 0,
            'chi_tieu_duy_tri': 0,
            'so_don_duy_tri': 0,
            'ty_le_giam_gia': 0,
            'thoi_han_thang': 12,
            'trang_thai': 'ACTIVE',
            'quyen_loi_list': ['Tích lũy điểm tự động sau mỗi chuyến đi'],
          },
          {
            'id': 2,
            'ma_hang': 'SILVER',
            'ten_hang': 'Bạc',
            'thu_tu_cap': 2,
            'chi_tieu_toi_thieu': 5000000,
            'so_don_toi_thieu': 2,
            'chi_tieu_duy_tri': 3000000,
            'so_don_duy_tri': 1,
            'ty_le_giam_gia': 3,
            'giam_toi_da_moi_don': 250000,
            'thoi_han_thang': 12,
            'trang_thai': 'ACTIVE',
            'quyen_loi_list': ['Voucher chào mừng hạng Bạc'],
          },
          {
            'id': 3,
            'ma_hang': 'GOLD',
            'ten_hang': 'Vàng',
            'thu_tu_cap': 3,
            'chi_tieu_toi_thieu': 15000000,
            'so_don_toi_thieu': 4,
            'chi_tieu_duy_tri': 10000000,
            'so_don_duy_tri': 3,
            'ty_le_giam_gia': 5,
            'giam_toi_da_moi_don': 500000,
            'thoi_han_thang': 12,
            'trang_thai': 'ACTIVE',
            'quyen_loi_list': ['Ưu tiên hỗ trợ đặt phòng 24/7'],
          },
          {
            'id': 4,
            'ma_hang': 'PLATINUM',
            'ten_hang': 'Platinum',
            'thu_tu_cap': 4,
            'chi_tieu_toi_thieu': 35000000,
            'so_don_toi_thieu': 8,
            'chi_tieu_duy_tri': 25000000,
            'so_don_duy_tri': 5,
            'ty_le_giam_gia': 8,
            'giam_toi_da_moi_don': 1000000,
            'thoi_han_thang': 12,
            'trang_thai': 'ACTIVE',
            'quyen_loi_list': ['Voucher độc quyền Platinum'],
          },
          {
            'id': 5,
            'ma_hang': 'DIAMOND',
            'ten_hang': 'Diamond',
            'thu_tu_cap': 5,
            'chi_tieu_toi_thieu': 70000000,
            'so_don_toi_thieu': 15,
            'chi_tieu_duy_tri': 50000000,
            'so_don_duy_tri': 10,
            'ty_le_giam_gia': 12,
            'giam_toi_da_moi_don': 2000000,
            'thoi_han_thang': 12,
            'trang_thai': 'ACTIVE',
            'quyen_loi_list': ['Đặc quyền cao nhất Diamond'],
          },
        ];

        final client = MockClient((req) async {
          if (req.url.path.endsWith('/vip/me')) {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'statusCode': 200,
                'data': {
                  'item': {
                    'member': {
                      'id': 1,
                      'ma_nguoi_dung': 10,
                      'hang_vip_id': 2,
                      'tong_chi_tieu_xet_hang': 6500000,
                      'tong_chi_tieu_tich_luy': 6500000,
                      'tong_don_hoan_thanh': 2,
                      'ngay_dat_hang': '2026-11-23T00:00:00.000Z',
                      'ngay_het_han': '2027-11-23T00:00:00.000Z',
                      'trang_thai': 'ACTIVE',
                      'NguoiDung': {'name': 'Trường Thịnh'},
                      'HangVip': tiersJson[1],
                    },
                    'next_tier': tiersJson[2],
                    'progress': {
                      'current_spend': 6500000,
                      'target_spend': 15000000,
                      'missing_spend': 8500000,
                      'spend_percent': 43,
                      'current_orders': 2,
                      'target_orders': 4,
                      'missing_orders': 2,
                      'orders_percent': 50,
                    },
                    'all_tiers': tiersJson,
                    'recent_history': [],
                  },
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response(
            jsonEncode({'status': 'success', 'statusCode': 200, 'data': {}}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        });

        await http.runWithClient(() async {
          await tester.pumpWidget(
            MultiProvider(
              providers: [ChangeNotifierProvider(create: (_) => VipProvider())],
              child: MaterialApp(
                theme: AppTheme.light,
                home: const VipMembershipScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Chào Trường Thịnh'), findsOneWidget);
          expect(find.text('Hạng của quý khách'), findsOneWidget);
          expect(find.text('Chi tiêu xét hạng'), findsOneWidget);
          expect(find.text('2/4 đơn đặt chỗ đã hoàn thành'), findsOneWidget);
          expect(find.text('Stayly VIP Đồng'), findsWidgets);
          expect(find.text('Stayly VIP Diamond'), findsWidgets);
          expect(find.text('Tìm ưu đãi'), findsOneWidget);

          expect(find.text('Voucher chào mừng hạng Bạc'), findsOneWidget);
          final diamondTab = find.byKey(const Key('vip_matrix_tab_DIAMOND'));
          await tester.ensureVisible(diamondTab);
          await tester.tap(diamondTab);
          await tester.pumpAndSettle();
          expect(find.text('Đặc quyền cao nhất Diamond'), findsOneWidget);

          final accordion = find.text('Lưu ý về Chương trình Stayly VIP');
          await tester.ensureVisible(accordion);
          await tester.tap(accordion);
          await tester.pumpAndSettle();
          expect(
            find.textContaining('Voucher chào mừng thăng hạng'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        }, () => client);
      },
    );
  });
}
