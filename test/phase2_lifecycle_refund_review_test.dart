import 'dart:async';
import 'dart:convert';

import 'package:app_stayly/core/theme/app_theme.dart';
import 'package:app_stayly/core/utils/local_storage.dart';
import 'package:app_stayly/models/auth/user_model.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/comment/comment_model.dart';
import 'package:app_stayly/models/host/host_booking_model.dart';
import 'package:app_stayly/providers/admin/admin_transactions_provider.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/providers/comment/comment_provider.dart';
import 'package:app_stayly/providers/host/host_booking_provider.dart';
import 'package:app_stayly/providers/host/host_room_provider.dart';
import 'package:app_stayly/providers/location/location_provider.dart';
import 'package:app_stayly/providers/payment/payment_provider.dart';
import 'package:app_stayly/screens/admin/admin_booking_detail_screen.dart';
import 'package:app_stayly/screens/admin/admin_transactions_screen.dart';
import 'package:app_stayly/screens/booking/booking_confirmation_screen.dart';
import 'package:app_stayly/screens/comment/write_review_screen.dart';
import 'package:app_stayly/screens/home/trips_screen.dart';
import 'package:app_stayly/screens/host/host_booking_detail_screen.dart';
import 'package:app_stayly/screens/host/host_room_form_screen.dart';
import 'package:app_stayly/widgets/host/host_status_chip.dart';
import 'package:app_stayly/widgets/trip/trip_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

http.Response _jsonOk(Object data, {int statusCode = 200}) {
  return http.Response.bytes(
    utf8.encode(
      jsonEncode({'status': 'success', 'statusCode': statusCode, 'data': data}),
    ),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

void _seedTokens() {
  FlutterSecureStorage.setMockInitialValues({
    accessTokenKey: 'phase2-access-token',
    refreshTokenKey: 'phase2-refresh-token',
    onboardingCompleteKey: 'true',
  });
}

Map<String, dynamic> _bookingPayload({
  required int id,
  required String status,
  String checkIn = '2026-12-20T07:00:00.000Z',
  String checkOut = '2026-12-22T05:00:00.000Z',
  bool paid = true,
  bool hasReview = false,
  int? reviewId,
  Map<String, dynamic>? hoanTien,
  String? lyDoHuy,
  String? ngayHuy,
}) {
  return {
    'id': id,
    'ma_phong': 15,
    'ma_nguoi_dat': 2,
    'ngay_den': checkIn,
    'ngay_di': checkOut,
    'so_luong_khach': 3,
    'so_nguoi_lon': 2,
    'so_tre_em': 1,
    'so_thu_cung': 1,
    'do_tuoi_tre_em': [8],
    'gia_don_vi': 1000000,
    'tien_phong': 2000000,
    'phu_thu_tre_em': 200000,
    'phu_thu_thu_cung': 300000,
    'tong_tien': 2500000,
    'trang_thai': status,
    'ten_nguoi_dat': 'Nguyễn Thị Lan',
    'sdt_nguoi_dat': '0909123456',
    'email_nguoi_dat': 'lan@stayly.vn',
    'yeu_cau_dac_biet': 'Nhận phòng tầng cao',
    'has_review': hasReview,
    'review_id': reviewId,
    'HoanTien': ?hoanTien,
    'ly_do_huy': ?lyDoHuy,
    'ngay_huy': ?ngayHuy,
    'Phong': {
      'id': 15,
      'ten_phong': 'Villa Đồi Thông Đà Lạt',
      'gia_tien': 1000000,
      'phu_thu_tre_em': 100000,
      'phu_thu_thu_cung': 150000,
      'vi_tri_Id': 1,
      'host_id': 3,
      'loai_hinh_id': 2,
      'cho_phep_thu_cung': true,
      'so_thu_cung_toi_da': 2,
    },
    'NguoiDung': {
      'id': 2,
      'name': 'Nguyễn Thị Lan',
      'email': 'lan@stayly.vn',
      'phone': '0909123456',
    },
    'ThanhToan': paid
        ? [
            {
              'id': 500 + id,
              'dat_phong_id': id,
              'ma_nguoi_dung': 2,
              'so_tien': 2500000,
              'phuong_thuc': 'MOCK_BANK',
              'order_id': 'STAYLY-ORDER-$id',
              'trans_id': 'STAYLY-TX-$id',
              'trang_thai': 'PAID',
              'paid_at': '2026-11-20T08:00:00.000Z',
            },
          ]
        : const [],
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(_seedTokens);

  group('Phase 2 Models & Exact 7 Vietnamese Status Labels', () {
    test(
      'BookingModel, HostBookingModel, CommentModel, BookingRefundModel & RefundPreviewModel parse all Phase 2 fields without inferred isCompleted',
      () {
        final expectedLabels = <String, String>{
          'pending': 'Chờ thanh toán',
          'confirmed': 'Đã xác nhận',
          'checked_in': 'Đang lưu trú',
          'completed': 'Hoàn thành',
          'expired': 'Hết hạn',
          'cancelled': 'Đã hủy',
          'no_show': 'Không đến',
        };

        for (final entry in expectedLabels.entries) {
          final booking = BookingModel.fromJson(
            _bookingPayload(
              id: 1,
              status: entry.key,
              // Ngay ca khi ngay_di o qua khu, confirmed KHONG bao gio duoc tu suy dien thanh Hoan thanh!
              checkIn: '2025-01-01T07:00:00.000Z',
              checkOut: '2025-01-03T05:00:00.000Z',
            ),
          );
          expect(booking.displayStatusText, entry.value);
          expect(bookingStatusLabel(entry.key), entry.value);
          if (entry.key == 'confirmed') {
            expect(booking.isCompleted, isFalse);
            expect(booking.isConfirmed, isTrue);
          }
          if (entry.key == 'completed') {
            expect(booking.isCompleted, isTrue);
            expect(booking.canWriteReview, isTrue);
          }

          final hostBooking = HostBookingModel.fromJson(
            _bookingPayload(
              id: 2,
              status: entry.key,
              checkIn: '2025-01-01T07:00:00.000Z',
              checkOut: '2025-01-03T05:00:00.000Z',
            ),
          );
          expect(hostBooking.displayStatusText, entry.value);
        }

        final refundedBooking = BookingModel.fromJson(
          _bookingPayload(
            id: 30,
            status: 'cancelled',
            lyDoHuy: 'Đổi lịch công tác',
            ngayHuy: '2026-11-22T09:00:00.000Z',
            hoanTien: {
              'id': 9,
              'dat_phong_id': 30,
              'thanh_toan_id': 530,
              'so_tien_goc': 2500000,
              'ty_le_hoan': 50,
              'so_tien_hoan': 1250000,
              'trang_thai': 'COMPLETED',
              'ly_do': 'Hủy trước 5 ngày',
              'processed_at': '2026-11-22T09:00:05.000Z',
            },
          ),
        );
        expect(refundedBooking.tienPhong, 2000000);
        expect(refundedBooking.phuThuTreEm, 200000);
        expect(refundedBooking.phuThuThuCung, 300000);
        expect(refundedBooking.tenNguoiDat, 'Nguyễn Thị Lan');
        expect(refundedBooking.sdtNguoiDat, '0909123456');
        expect(refundedBooking.emailNguoiDat, 'lan@stayly.vn');
        expect(refundedBooking.yeuCauDacBiet, 'Nhận phòng tầng cao');
        expect(refundedBooking.lyDoHuy, 'Đổi lịch công tác');
        expect(refundedBooking.hoanTien, isNotNull);
        expect(refundedBooking.hoanTien!.tyLeHoan, 50);
        expect(refundedBooking.hoanTien!.soTienHoan, 1250000);
        expect(refundedBooking.hoanTien!.statusLabel, 'Đã hoàn tiền');

        final comment = CommentModel.fromJson({
          'id': 77,
          'ma_phong': 15,
          'dat_phong_id': 30,
          'ma_nguoi_binh_luan': 2,
          'ngay_binh_luan': '2026-11-22T10:00:00.000Z',
          'noi_dung': 'Rất sạch sẽ',
          'sao_binh_luan': 5,
        });
        expect(comment.datPhongId, 30);
        expect(comment.toJson()['dat_phong_id'], 30);

        final preview = RefundPreviewModel.fromJson({
          'booking_id': 30,
          'trang_thai': 'confirmed',
          'can_cancel': true,
          'requires_refund': true,
          'days_before_check_in': 5,
          'ty_le_hoan': 50,
          'so_tien_goc': 2500000,
          'so_tien_hoan': 1250000,
          'policy_note': 'Hủy từ 3 đến dưới 7 ngày: hoàn 50%',
        });
        expect(preview.tyLeHoan, 50);
        expect(preview.soTienHoan, 1250000);
        expect(preview.canCancel, isTrue);
      },
    );

    testWidgets(
      'HostStatusChip renders exact backend status label without inferring Hoan thanh from past confirmed dates',
      (tester) async {
        final pastConfirmed = HostBookingModel.fromJson(
          _bookingPayload(
            id: 101,
            status: 'confirmed',
            checkIn: '2025-01-01T07:00:00.000Z',
            checkOut: '2025-01-03T05:00:00.000Z',
          ),
        );
        final expired = HostBookingModel.fromJson(
          _bookingPayload(id: 102, status: 'expired', paid: false),
        );
        final checkedIn = HostBookingModel.fromJson(
          _bookingPayload(id: 103, status: 'checked_in'),
        );
        final noShow = HostBookingModel.fromJson(
          _bookingPayload(id: 104, status: 'no_show'),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  HostStatusChip.booking(pastConfirmed),
                  HostStatusChip.booking(expired),
                  HostStatusChip.booking(checkedIn),
                  HostStatusChip.booking(noShow),
                ],
              ),
            ),
          ),
        );

        expect(find.text('Đã xác nhận'), findsOneWidget);
        expect(find.text('Hoàn thành'), findsNothing);
        expect(find.text('Hết hạn'), findsOneWidget);
        expect(find.text('Đang lưu trú'), findsOneWidget);
        expect(find.text('Không đến'), findsOneWidget);
      },
    );
  });

  group(
    'Phase 2 Step 4: BookingConfirmationScreen validation, breakdown & policy',
    () {
      testWidgets(
        'validates required VN phone, email format, checkout > checkin, shows surcharge breakdown & 100/50/0% refund policy',
        (tester) async {
          var checkoutCalls = 0;
          final client = MockClient((req) async {
            if (req.url.path.endsWith('/payments/checkout')) {
              checkoutCalls += 1;
            }
            return _jsonOk({'message': 'unexpected'}, statusCode: 500);
          });

          final validDatesDraft = BookingDraft(
            roomId: 15,
            roomName: 'Villa Đồi Thông Đà Lạt',
            roomAddress: 'Đà Lạt, Lâm Đồng',
            hostName: 'Chủ nhà Minh',
            checkIn: DateTime(2026, 12, 20, 14, 0),
            checkOut: DateTime(2026, 12, 22, 12, 0),
            guestCount: 3,
            adultsCount: 2,
            childrenCount: 1,
            childrenAges: const [8],
            petsCount: 1,
            petsAllowed: true,
            maxPets: 2,
            nightlyPrice: 1000000,
            childSurchargePerNight: 100000,
            petSurchargePerNight: 150000,
            maxGuests: 6,
          );

          await http.runWithClient(() async {
            final paymentProvider = PaymentProvider();
            await tester.pumpWidget(
              ChangeNotifierProvider<PaymentProvider>.value(
                value: paymentProvider,
                child: MaterialApp(
                  theme: AppTheme.light,
                  home: BookingConfirmationScreen(draft: validDatesDraft),
                ),
              ),
            );
            await tester.pumpAndSettle();

            final nextButton = find.widgetWithText(FilledButton, 'Tiếp tục');

            await tester.tap(nextButton);
            await tester.pumpAndSettle();
            expect(
              find.text('Vui lòng nhập số điện thoại liên hệ'),
              findsOneWidget,
            );
            expect(checkoutCalls, 0);

            await tester.enterText(
              find.byKey(const ValueKey('booking_guest_phone_field')),
              '12345',
            );
            await tester.enterText(
              find.byKey(const ValueKey('booking_guest_email_field')),
              'khong-hop-le',
            );
            await tester.tap(nextButton);
            await tester.pumpAndSettle();
            expect(
              find.text('Số điện thoại không đúng định dạng Việt Nam'),
              findsOneWidget,
            );
            expect(find.text('Email không đúng định dạng'), findsOneWidget);
            expect(checkoutCalls, 0);

            await tester.enterText(
              find.byKey(const ValueKey('booking_guest_phone_field')),
              '0909123456',
            );
            await tester.enterText(
              find.byKey(const ValueKey('booking_guest_email_field')),
              'khach@stayly.vn',
            );
            for (var i = 0; i < 2; i++) {
              await tester.tap(nextButton);
              await tester.pumpAndSettle();
            }
            expect(find.text('Tiền phòng (2 đêm)'), findsOneWidget);
            expect(
              find.text('Phụ thu trẻ em 6–11 tuổi (1 trẻ)'),
              findsOneWidget,
            );
            expect(find.text('Phụ thu thú cưng (1 thú cưng)'), findsOneWidget);
            expect(find.text('2.500.000 VNĐ'), findsOneWidget);
            expect(find.text('Chính sách hủy & hoàn tiền'), findsOneWidget);
            expect(find.textContaining('hoàn 100%'), findsOneWidget);
            expect(find.textContaining('hoàn 50%'), findsOneWidget);
            expect(find.textContaining('hoàn 0%'), findsOneWidget);
            expect(checkoutCalls, 0);

            final sameDayDraft = BookingDraft(
              roomId: 15,
              roomName: 'Villa Đồi Thông Đà Lạt',
              checkIn: DateTime(2026, 12, 20, 14, 0),
              checkOut: DateTime(2026, 12, 20, 18, 0),
              guestCount: 2,
              nightlyPrice: 1000000,
              guestPhone: '0909123456',
            );
            await tester.pumpWidget(
              ChangeNotifierProvider<PaymentProvider>.value(
                value: paymentProvider,
                child: MaterialApp(
                  theme: AppTheme.light,
                  // Key riêng để dựng State mới (không tái dùng bước hiện tại của màn trước).
                  home: BookingConfirmationScreen(
                    key: const ValueKey('same_day_draft'),
                    draft: sameDayDraft,
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            for (var i = 0; i < 2; i++) {
              await tester.tap(find.widgetWithText(FilledButton, 'Tiếp tục'));
              await tester.pumpAndSettle();
            }
            expect(
              find.text(
                'Ngày trả phòng phải sau ngày nhận phòng ít nhất 1 đêm.',
              ),
              findsWidgets,
            );
            expect(checkoutCalls, 0);
          }, () => client);
        },
      );
    },
  );

  group('Phase 2 Host Lifecycle & Surcharge Form', () {
    testWidgets(
      'HostBookingDetailScreen shows Nhận phòng/Không đến for confirmed, locks while API runs, then shows Trả phòng for checked_in',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final checkInCompleter = Completer<http.Response>();
        var currentStatus = 'confirmed';
        var checkInCalls = 0;
        var checkOutCalls = 0;
        final activeCheckIn = DateTime.now()
            .subtract(const Duration(hours: 2))
            .toUtc()
            .toIso8601String();
        final activeCheckOut = DateTime.now()
            .add(const Duration(hours: 24))
            .toUtc()
            .toIso8601String();

        final client = MockClient((req) async {
          if (req.method == 'GET' &&
              req.url.path.endsWith('/bookings/host/55')) {
            return _jsonOk({
              'item': _bookingPayload(
                id: 55,
                status: currentStatus,
                checkIn: activeCheckIn,
                checkOut: activeCheckOut,
              ),
            });
          }
          if (req.method == 'PATCH' &&
              req.url.path.endsWith('/bookings/host/check-in/55')) {
            checkInCalls += 1;
            return checkInCompleter.future;
          }
          if (req.method == 'PATCH' &&
              req.url.path.endsWith('/bookings/host/check-out/55')) {
            checkOutCalls += 1;
            currentStatus = 'completed';
            return _jsonOk({
              'item': _bookingPayload(
                id: 55,
                status: 'completed',
                checkIn: activeCheckIn,
                checkOut: activeCheckOut,
              ),
            });
          }
          return http.Response('Not found', 404);
        });

        await http.runWithClient(() async {
          final hostProvider = HostBookingProvider();
          await tester.pumpWidget(
            ChangeNotifierProvider<HostBookingProvider>.value(
              value: hostProvider,
              child: const MaterialApp(
                home: HostBookingDetailScreen(bookingId: 55),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Đã xác nhận'), findsOneWidget);
          expect(
            find.widgetWithText(FilledButton, 'Nhận phòng'),
            findsOneWidget,
          );
          expect(
            find.widgetWithText(OutlinedButton, 'Không đến'),
            findsOneWidget,
          );
          expect(find.widgetWithText(FilledButton, 'Trả phòng'), findsNothing);

          final checkInFinder = find.widgetWithText(FilledButton, 'Nhận phòng');
          await tester.ensureVisible(checkInFinder);
          await tester.tap(checkInFinder);
          await tester.pumpAndSettle();
          expect(find.text('Xác nhận nhận phòng'), findsOneWidget);

          await tester.tap(find.text('Đã nhận phòng'));
          await tester.pump();
          expect(checkInCalls, 1);
          final checkInButton = tester.widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Nhận phòng'),
          );
          final noShowButton = tester.widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Không đến'),
          );
          expect(checkInButton.onPressed, isNull);
          expect(noShowButton.onPressed, isNull);

          currentStatus = 'checked_in';
          checkInCompleter.complete(
            _jsonOk({
              'item': _bookingPayload(
                id: 55,
                status: 'checked_in',
                checkIn: activeCheckIn,
                checkOut: activeCheckOut,
              ),
            }),
          );
          await tester.pumpAndSettle();

          expect(find.text('Đang lưu trú'), findsOneWidget);
          expect(
            find.widgetWithText(FilledButton, 'Trả phòng'),
            findsOneWidget,
          );
          expect(find.widgetWithText(FilledButton, 'Nhận phòng'), findsNothing);
          expect(
            find.widgetWithText(OutlinedButton, 'Không đến'),
            findsNothing,
          );

          final checkOutFinder = find.widgetWithText(FilledButton, 'Trả phòng');
          await tester.ensureVisible(checkOutFinder);
          await tester.tap(checkOutFinder);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Hoàn thành đơn'));
          await tester.pumpAndSettle();

          expect(checkOutCalls, 1);
          expect(find.text('Hoàn thành'), findsOneWidget);
          expect(find.widgetWithText(FilledButton, 'Nhận phòng'), findsNothing);
          expect(find.widgetWithText(FilledButton, 'Trả phòng'), findsNothing);
          expect(
            find.widgetWithText(OutlinedButton, 'Không đến'),
            findsNothing,
          );
        }, () => client);
      },
    );

    testWidgets(
      'HostBookingDetailScreen disables Nhận phòng before check-in date and switches to Xác nhận hoàn thành + Không đến after check-out when host forgot check-in',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final now = DateTime.now();
        final futureIn = now
            .add(const Duration(days: 5))
            .toUtc()
            .toIso8601String();
        final futureOut = now
            .add(const Duration(days: 7))
            .toUtc()
            .toIso8601String();
        final overdueIn = now
            .subtract(const Duration(hours: 50))
            .toUtc()
            .toIso8601String();
        final overdueOut = now
            .subtract(const Duration(hours: 2))
            .toUtc()
            .toIso8601String();

        var overdueCompleteCalls = 0;

        final client = MockClient((req) async {
          if (req.method == 'GET' &&
              req.url.path.endsWith('/bookings/host/56')) {
            return _jsonOk({
              'item': _bookingPayload(
                id: 56,
                status: 'confirmed',
                checkIn: futureIn,
                checkOut: futureOut,
              ),
            });
          }
          if (req.method == 'GET' &&
              req.url.path.endsWith('/bookings/host/57')) {
            return _jsonOk({
              'item': _bookingPayload(
                id: 57,
                status: 'confirmed',
                checkIn: overdueIn,
                checkOut: overdueOut,
              ),
            });
          }
          if (req.method == 'PATCH' &&
              req.url.path.endsWith('/bookings/host/check-out/57')) {
            overdueCompleteCalls += 1;
            return _jsonOk({
              'item': _bookingPayload(
                id: 57,
                status: 'completed',
                checkIn: overdueIn,
                checkOut: overdueOut,
              ),
            });
          }
          return http.Response('Not found', 404);
        });

        await http.runWithClient(() async {
          await tester.pumpWidget(
            ChangeNotifierProvider<HostBookingProvider>.value(
              value: HostBookingProvider(),
              child: const MaterialApp(
                home: HostBookingDetailScreen(
                  key: ValueKey('future_confirmed_56'),
                  bookingId: 56,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.textContaining('Chưa đến ngày nhận phòng'),
            findsOneWidget,
          );
          final disabledCheckIn = tester.widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Nhận phòng'),
          );
          final disabledNoShow = tester.widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Không đến'),
          );
          expect(disabledCheckIn.onPressed, isNull);
          expect(disabledNoShow.onPressed, isNull);

          await tester.pumpWidget(
            ChangeNotifierProvider<HostBookingProvider>.value(
              value: HostBookingProvider(),
              child: const MaterialApp(
                home: HostBookingDetailScreen(
                  key: ValueKey('overdue_confirmed_57'),
                  bookingId: 57,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.widgetWithText(FilledButton, 'Nhận phòng'), findsNothing);
          expect(
            find.textContaining(
              'Đơn đã quá giờ trả phòng nhưng chưa xác nhận nhận phòng',
            ),
            findsOneWidget,
          );
          final completeBtnFinder = find.widgetWithText(
            FilledButton,
            'Xác nhận hoàn thành',
          );
          expect(completeBtnFinder, findsOneWidget);
          expect(
            find.widgetWithText(OutlinedButton, 'Không đến'),
            findsOneWidget,
          );

          await tester.ensureVisible(completeBtnFinder);
          await tester.tap(completeBtnFinder);
          await tester.pumpAndSettle();
          expect(find.text('Xác nhận hoàn thành đơn'), findsOneWidget);

          await tester.tap(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.text('Xác nhận hoàn thành'),
            ),
          );
          await tester.pumpAndSettle();

          expect(overdueCompleteCalls, 1);
          expect(find.text('Hoàn thành'), findsOneWidget);
          expect(
            find.widgetWithText(FilledButton, 'Xác nhận hoàn thành'),
            findsNothing,
          );
        }, () => client);
      },
    );

    testWidgets(
      'HostRoomFormScreen exposes child & pet surcharge fields and validates >= 0',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final client = MockClient((req) async {
          if (req.url.path.endsWith('/locations')) {
            return _jsonOk({
              'items': [
                {
                  'id': 1,
                  'ten_vi_tri': 'Phường 3',
                  'tinh_thanh': 'Đà Lạt',
                  'quoc_gia': 'Việt Nam',
                },
              ],
            });
          }
          if (req.url.path.endsWith('/room/business-types')) {
            return _jsonOk({
              'items': [
                {'id': 1, 'ten_loai': 'Villa'},
              ],
            });
          }
          return http.Response('Not found', 404);
        });

        await http.runWithClient(() async {
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider(create: (_) => HostRoomProvider()),
                ChangeNotifierProvider(create: (_) => LocationProvider()),
              ],
              child: const MaterialApp(home: HostRoomFormScreen()),
            ),
          );
          await tester.pumpAndSettle();

          final childField = find.byKey(
            const ValueKey('host_room_child_surcharge_field'),
          );
          final petField = find.byKey(
            const ValueKey('host_room_pet_surcharge_field'),
          );
          expect(childField, findsOneWidget);
          expect(petField, findsOneWidget);

          await tester.enterText(childField, '-50000');
          await tester.scrollUntilVisible(
            find.text('Tạo phòng'),
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.ensureVisible(find.text('Tạo phòng'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Tạo phòng'));
          await tester.pumpAndSettle();

          await tester.scrollUntilVisible(
            childField,
            -250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(find.text('Phụ thu phải là số >= 0'), findsOneWidget);
        }, () => client);
      },
    );
  });

  group(
    'Phase 2 Guest Trips: 3 Status Tabs, Refund Preview, Expired Rebook & 1-1 Review',
    () {
      testWidgets(
        'TripsScreen groups 7 backend statuses into 3 tabs (Sắp tới, Hoàn tất, Đã hủy), enforces expired-hold rules, refund-preview cancel, and 1-1 review',
        (tester) async {
          tester.view.physicalSize = const Size(430, 960);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          var refundPreviewCalls = 0;
          Map<String, dynamic>? cancelBody;
          Map<String, dynamic>? createdCommentBody;

          final now = DateTime.now();
          // Nút hủy/sửa trên thẻ chuyến đi đọc đồng hồ thật, nên chuyến "Sắp tới" tính theo ngày chạy test.
          final futureIn = now
              .add(const Duration(days: 10))
              .toUtc()
              .toIso8601String();
          final futureOut = now
              .add(const Duration(days: 12))
              .toUtc()
              .toIso8601String();
          final activePending = {
            ..._bookingPayload(
              id: 205,
              status: 'pending',
              paid: false,
              checkIn: futureIn,
              checkOut: futureOut,
            ),
            'het_han_giu_cho': now
                .add(const Duration(minutes: 12))
                .toUtc()
                .toIso8601String(),
            'Phong': {
              'id': 15,
              'ten_phong': 'Studio Chờ Thanh Toán',
              'gia_tien': 1000000,
            },
          };
          final checkedInTrip = {
            ..._bookingPayload(
              id: 206,
              status: 'checked_in',
              paid: true,
              checkIn: futureIn,
              checkOut: futureOut,
            ),
            'Phong': {
              'id': 15,
              'ten_phong': 'Villa Đang Lưu Trú',
              'gia_tien': 1000000,
            },
          };
          final confirmedTrip = {
            ..._bookingPayload(
              id: 201,
              status: 'confirmed',
              paid: true,
              checkIn: now
                  .add(const Duration(days: 5))
                  .toUtc()
                  .toIso8601String(),
              checkOut: now
                  .add(const Duration(days: 7))
                  .toUtc()
                  .toIso8601String(),
            ),
            'Phong': {
              'id': 15,
              'ten_phong': 'Villa Biển Xác Nhận',
              'gia_tien': 1000000,
            },
          };
          final expiredTrip = {
            ..._bookingPayload(id: 202, status: 'expired', paid: false),
            'Phong': {
              'id': 15,
              'ten_phong': 'Phòng Hết Hạn',
              'gia_tien': 1000000,
            },
          };
          final expiredHoldPendingTrip = {
            ..._bookingPayload(id: 209, status: 'pending', paid: false),
            'het_han_giu_cho': now
                .subtract(const Duration(minutes: 5))
                .toUtc()
                .toIso8601String(),
            'is_hold_expired': true,
            'Phong': {
              'id': 15,
              'ten_phong': 'Phòng Quá Hạn Giữ Chỗ',
              'gia_tien': 1000000,
            },
          };
          final noShowTrip = {
            ..._bookingPayload(id: 208, status: 'no_show', paid: true),
            'Phong': {
              'id': 15,
              'ten_phong': 'Phòng Không Đến',
              'gia_tien': 1000000,
            },
          };

          final client = MockClient((req) async {
            if (req.method == 'GET' &&
                req.url.path.endsWith('/bookings/my-bookings')) {
              return _jsonOk({
                'items': [
                  confirmedTrip,
                  activePending,
                  checkedInTrip,
                  expiredTrip,
                  expiredHoldPendingTrip,
                  noShowTrip,
                  _bookingPayload(
                    id: 203,
                    status: 'completed',
                    paid: true,
                    hasReview: false,
                  ),
                  _bookingPayload(
                    id: 204,
                    status: 'completed',
                    paid: true,
                    hasReview: true,
                    reviewId: 900,
                  ),
                ],
              });
            }
            if (req.method == 'GET' &&
                req.url.path.endsWith('/bookings/201/refund-preview')) {
              refundPreviewCalls += 1;
              return _jsonOk({
                'item': {
                  'booking_id': 201,
                  'trang_thai': 'confirmed',
                  'can_cancel': true,
                  'requires_refund': true,
                  'days_before_check_in': 5,
                  'ty_le_hoan': 50,
                  'so_tien_goc': 2500000,
                  'so_tien_hoan': 1250000,
                  'policy_note': 'Hủy từ 3 đến dưới 7 ngày: hoàn 50%.',
                },
              });
            }
            if (req.method == 'DELETE' &&
                req.url.path.endsWith('/bookings/201')) {
              cancelBody = jsonDecode(req.body) as Map<String, dynamic>;
              return _jsonOk({
                'item': _bookingPayload(
                  id: 201,
                  status: 'cancelled',
                  paid: true,
                  lyDoHuy: cancelBody?['ly_do_huy']?.toString(),
                  hoanTien: {
                    'id': 33,
                    'dat_phong_id': 201,
                    'so_tien_goc': 2500000,
                    'ty_le_hoan': 50,
                    'so_tien_hoan': 1250000,
                    'trang_thai': 'COMPLETED',
                  },
                ),
              });
            }
            if (req.method == 'POST' && req.url.path.endsWith('/comments')) {
              createdCommentBody = jsonDecode(req.body) as Map<String, dynamic>;
              return _jsonOk({
                'newComment': {
                  'id': 901,
                  'ma_phong': 15,
                  'dat_phong_id': 203,
                  'ma_nguoi_binh_luan': 2,
                  'ngay_binh_luan': '2026-11-23T08:00:00.000Z',
                  'noi_dung': createdCommentBody!['noi_dung'],
                  'sao_binh_luan': createdCommentBody!['sao_binh_luan'],
                },
              }, statusCode: 201);
            }
            if (req.url.path.endsWith('/auth/refresh-token')) {
              return _jsonOk({
                'accessToken': 'u-access',
                'refreshToken': 'u-refresh',
                'user': {
                  'id': 2,
                  'name': 'Nguyễn Thị Lan',
                  'email': 'lan@stayly.vn',
                  'roleId': 2,
                },
              }, statusCode: 201);
            }
            return http.Response(
              'Not found: ${req.method} ${req.url.path}',
              404,
            );
          });

          await http.runWithClient(() async {
            final authProvider = AuthProvider();
            for (var i = 0; i < 60 && authProvider.isInitializing; i++) {
              await tester.pump(const Duration(milliseconds: 10));
            }
            expect(authProvider.user, isA<UserModel>());

            final bookingProvider = BookingProvider();
            final commentProvider = CommentProvider();
            final router = GoRouter(
              initialLocation: '/home/trips',
              routes: [
                GoRoute(
                  path: '/home/trips',
                  builder: (_, _) => const TripsScreen(),
                ),
                GoRoute(
                  path: '/home/room/:id',
                  builder: (_, state) => Scaffold(
                    body: Text('REBOOK_ROOM_${state.pathParameters['id']}'),
                  ),
                ),
                GoRoute(
                  path: '/home/room/:id/write-review',
                  builder: (_, state) {
                    final extra = state.extra as Map;
                    return WriteReviewScreen(
                      roomId: int.parse(state.pathParameters['id']!),
                      roomTitle: extra['roomTitle']?.toString(),
                      bookingId: extra['bookingId'] as int?,
                    );
                  },
                ),
              ],
            );

            await tester.pumpWidget(
              MultiProvider(
                providers: [
                  ChangeNotifierProvider<AuthProvider>.value(
                    value: authProvider,
                  ),
                  ChangeNotifierProvider<BookingProvider>.value(
                    value: bookingProvider,
                  ),
                  ChangeNotifierProvider<CommentProvider>.value(
                    value: commentProvider,
                  ),
                ],
                child: MaterialApp.router(
                  theme: AppTheme.light,
                  routerConfig: router,
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(find.byType(FilterChip), findsNothing);
            expect(
              find.byKey(const Key('trips_status_tab_upcoming')),
              findsOneWidget,
            );
            expect(
              find.byKey(const Key('trips_status_tab_completed')),
              findsOneWidget,
            );
            expect(
              find.byKey(const Key('trips_status_tab_cancelled')),
              findsOneWidget,
            );
            expect(find.text('Sắp tới'), findsOneWidget);
            expect(find.text('Hoàn tất'), findsOneWidget);
            expect(find.text('Đã hủy'), findsOneWidget);

            expect(bookingProvider.selectedFilter, 'upcoming');
            expect(
              bookingProvider.filteredMyBookings.map((b) => b.id).toList(),
              [205, 206, 201],
            );

            await tester.tap(
              find.byKey(const Key('trips_status_tab_cancelled')),
            );
            await tester.pumpAndSettle();
            expect(
              bookingProvider.filteredMyBookings.map((b) => b.id).toSet(),
              {202, 208, 209},
            );
            await tester.scrollUntilVisible(
              find.text('Phòng Hết Hạn'),
              300,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.pumpAndSettle();
            final expiredCard = find.ancestor(
              of: find.text('Phòng Hết Hạn'),
              matching: find.byType(TripCard),
            );
            expect(
              find.descendant(of: expiredCard, matching: find.text('Đặt lại')),
              findsOneWidget,
            );
            expect(
              find.descendant(of: expiredCard, matching: find.text('Chi tiết')),
              findsNothing,
            );
            expect(
              find.descendant(
                of: expiredCard,
                matching: find.text('Hủy đặt phòng'),
              ),
              findsNothing,
            );
            await tester.scrollUntilVisible(
              find.text('Phòng Quá Hạn Giữ Chỗ'),
              300,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.pumpAndSettle();
            final expiredHoldCard = find.ancestor(
              of: find.text('Phòng Quá Hạn Giữ Chỗ'),
              matching: find.byType(TripCard),
            );
            expect(
              find.descendant(
                of: expiredHoldCard,
                matching: find.text('Hủy đặt phòng'),
              ),
              findsNothing,
            );
            expect(
              find.descendant(
                of: expiredHoldCard,
                matching: find.text('Chỉnh sửa'),
              ),
              findsNothing,
            );

            await tester.tap(
              find.byKey(const Key('trips_status_tab_upcoming')),
            );
            await tester.pumpAndSettle();
            await tester.scrollUntilVisible(
              find.text('Villa Biển Xác Nhận'),
              300,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.pumpAndSettle();
            final confirmedCard = find.ancestor(
              of: find.text('Villa Biển Xác Nhận'),
              matching: find.byType(TripCard),
            );
            final confirmedCancelBtn = find.descendant(
              of: confirmedCard,
              matching: find.text('Hủy đặt phòng'),
            );
            await tester.ensureVisible(confirmedCancelBtn);
            await tester.tap(confirmedCancelBtn);
            await tester.pumpAndSettle();

            expect(refundPreviewCalls, 1);
            expect(find.text('Hủy đặt phòng & hoàn tiền'), findsOneWidget);
            expect(find.text('50%'), findsOneWidget);
            expect(find.text('1.250.000 VNĐ'), findsOneWidget);

            await tester.enterText(
              find.byKey(const ValueKey('cancel_booking_reason_field')),
              'Thay đổi lịch trình',
            );
            await tester.tap(find.text('Xác nhận hủy'));
            await tester.pumpAndSettle();

            expect(cancelBody, isNotNull);
            expect(cancelBody!['ly_do_huy'], 'Thay đổi lịch trình');
            expect(
              bookingProvider.filteredMyBookings.any((b) => b.id == 201),
              isFalse,
            );

            await tester.tap(
              find.byKey(const Key('trips_status_tab_completed')),
            );
            await tester.pumpAndSettle();
            expect(find.text('Viết đánh giá'), findsOneWidget);
            expect(find.text('Đã đánh giá'), findsOneWidget);

            await tester.ensureVisible(find.text('Viết đánh giá'));
            await tester.tap(find.text('Viết đánh giá'));
            await tester.pumpAndSettle();

            await tester.enterText(
              find.byType(TextField),
              'Phòng rất tuyệt vời, sạch sẽ!',
            );
            await tester.pump();
            await tester.tap(find.text('Đăng'));
            await tester.pumpAndSettle();

            expect(createdCommentBody, isNotNull);
            expect(createdCommentBody!['ma_phong'], 15);
            expect(createdCommentBody!['dat_phong_id'], 203);
          }, () => client);
        },
      );
    },
  );

  group('Phase 2 Admin Transactions & Read-Only Refund', () {
    testWidgets(
      'AdminTransactionsScreen & AdminBookingDetailScreen show new statuses & read-only refund without host lifecycle actions',
      (tester) async {
        final refundedBookingJson = _bookingPayload(
          id: 305,
          status: 'cancelled',
          paid: true,
          lyDoHuy: 'Khách hủy trước 5 ngày',
          ngayHuy: '2026-11-22T09:00:00.000Z',
          hoanTien: {
            'id': 41,
            'dat_phong_id': 305,
            'so_tien_goc': 2500000,
            'ty_le_hoan': 50,
            'so_tien_hoan': 1250000,
            'trang_thai': 'COMPLETED',
            'ly_do': 'Hoàn 50% theo chính sách',
            'processed_at': '2026-11-22T09:00:10.000Z',
          },
        );

        final client = MockClient((req) async {
          if (req.url.path.endsWith('/bookings/admin/305')) {
            return _jsonOk({'item': refundedBookingJson});
          }
          if (req.url.path.endsWith('/bookings/admin')) {
            return _jsonOk({
              'totalItem': 1,
              'totalPage': 1,
              'page': 1,
              'pageSize': 10,
              'items': [refundedBookingJson],
            });
          }
          return http.Response('Not found', 404);
        });

        await http.runWithClient(() async {
          final adminProvider = AdminTransactionsProvider();

          await tester.pumpWidget(
            ChangeNotifierProvider<AdminTransactionsProvider>.value(
              value: adminProvider,
              child: MaterialApp(
                theme: AppTheme.light,
                home: const AdminTransactionsScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Chờ thanh toán'), findsOneWidget);
          expect(find.text('Đang lưu trú'), findsOneWidget);
          expect(find.text('Hoàn thành'), findsOneWidget);
          expect(find.text('Hết hạn'), findsOneWidget);
          expect(find.text('Không đến'), findsOneWidget);
          expect(find.textContaining('Hoàn 50%'), findsOneWidget);

          await tester.pumpWidget(
            ChangeNotifierProvider<AdminTransactionsProvider>.value(
              value: adminProvider,
              child: MaterialApp(
                theme: AppTheme.light,
                home: const AdminBookingDetailScreen(bookingId: 305),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.scrollUntilVisible(
            find.text('Thông tin hoàn tiền (chỉ xem)'),
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          expect(find.text('Thông tin hoàn tiền (chỉ xem)'), findsOneWidget);
          expect(find.text('Đã hoàn tiền'), findsOneWidget);
          expect(find.text('50%'), findsOneWidget);
          expect(find.text('1.250.000 VNĐ'), findsOneWidget);
          expect(find.text('Xác nhận nhận phòng'), findsNothing);
          expect(find.text('Xác nhận trả phòng (Hoàn thành)'), findsNothing);
          expect(find.text('Đánh dấu khách không đến'), findsNothing);
        }, () => client);
      },
    );
  });
}
