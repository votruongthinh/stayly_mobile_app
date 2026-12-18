import 'dart:async';
import 'dart:convert';

import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/utils/local_storage.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/payment/payment_model.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/providers/payment/payment_provider.dart';
import 'package:app_stayly/routes/app_router.dart';
import 'package:app_stayly/screens/booking/booking_confirmation_screen.dart';
import 'package:app_stayly/screens/booking/payment_screen.dart';
import 'package:app_stayly/services/booking_service.dart';
import 'package:app_stayly/services/payment_service.dart';
import 'package:app_stayly/widgets/booking/booking_step_indicator.dart';
import 'package:app_stayly/widgets/common/stayly_status_badge.dart';
import 'package:app_stayly/widgets/payment/mock_payment_card.dart';
import 'package:app_stayly/widgets/payment/payment_receipt_view.dart';
import 'package:app_stayly/widgets/trip/trip_card.dart';
import 'package:app_stayly/widgets/trip/trip_invoice_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

http.Response _utf8JsonResponse(Object body, int statusCode) {
  final bytes = utf8.encode(jsonEncode(body));
  return http.Response.bytes(
    bytes,
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

void _seedAccessToken() {
  FlutterSecureStorage.setMockInitialValues({
    accessTokenKey: 'test-access-token',
    refreshTokenKey: 'test-refresh-token',
    onboardingCompleteKey: 'true',
  });
}

Map<String, dynamic> _mockSessionPayload({
  int bookingId = 12,
  int paymentId = 5,
  String phuongThuc = 'MOCK_WALLET',
  String trangThai = 'PENDING',
  String bookingStatus = 'pending',
  String orderId = 'MOCK_12_1700000000000',
  String? transId,
  String? ghiChu,
  String? paidAt,
  bool includePayment = true,
}) {
  return {
    'status': 'success',
    'statusCode': 200,
    'data': {
      'message': switch (trangThai) {
        'PAID' => 'Thanh toán thành công! Đơn đặt phòng đã được xác nhận.',
        'FAILED' => 'Đã ghi nhận trạng thái thanh toán thất bại.',
        'CANCELLED' => 'Đã hủy phiên thanh toán.',
        _ => 'Khởi tạo phiên thanh toán thành công',
      },
      'item': {
        'booking': {
          'id': bookingId,
          'ngay_den': '2026-12-10T00:00:00.000Z',
          'ngay_di': '2026-12-12T00:00:00.000Z',
          'ten_phong': 'Studio Trung Tâm Q1',
          'so_luong_khach': 2,
          'trang_thai': bookingStatus,
          'tong_tien': 1500000,
        },
        'payment': includePayment
            ? {
                'id': paymentId,
                'dat_phong_id': bookingId,
                'ma_nguoi_dung': 2,
                'so_tien': '1500000',
                'phuong_thuc': phuongThuc,
                'order_id': orderId,
                'trans_id': transId,
                'trang_thai': trangThai,
                'ghi_chu': ghiChu ?? 'Đang chờ xác nhận thanh toán',
                'paid_at': paidAt,
                'expired_at': DateTime.now()
                    .add(const Duration(minutes: 15))
                    .toUtc()
                    .toIso8601String(),
              }
            : null,
      },
    },
  };
}

BookingDraft _sampleDraft() {
  return BookingDraft(
    roomId: 1,
    roomName: 'Studio Trung Tâm Q1',
    roomAddress: 'Quận 1, TP. Hồ Chí Minh',
    hostName: 'Nguyễn Minh',
    checkIn: DateTime(2026, 12, 10),
    checkOut: DateTime(2026, 12, 12),
    guestCount: 2,
    nightlyPrice: 750000,
    maxGuests: 4,
    guestName: 'Nguyễn Văn A',
    guestPhone: '0909123456',
    guestEmail: 'a@stayly.vn',
  );
}

BookingModel _sampleBookingModel({
  String bookingStatus = 'pending',
  List<Map<String, dynamic>> payments = const [],
}) {
  return BookingModel.fromJson({
    'id': 12,
    'ma_phong': 1,
    'ngay_den': '2026-12-10T00:00:00.000Z',
    'ngay_di': '2026-12-12T00:00:00.000Z',
    'so_luong_khach': 2,
    'ma_nguoi_dat': 2,
    'trang_thai': bookingStatus,
    'Phong': {
      'id': 1,
      'ten_phong': 'Studio Trung Tâm Q1',
      'gia_tien': 750000,
      'khach': 4,
      'phong_ngu': 1,
      'giuong': 1,
      'phong_tam': 1,
      'mo_ta': 'Studio trung tâm',
      'ma_vi_tri': 1,
    },
    'ThanhToan': payments,
  });
}

class _GatedPaymentService extends PaymentService {
  final gate = Completer<PaymentSessionResult>();

  @override
  Future<PaymentSessionResult> getBookingPayment(int bookingId) => gate.future;
}

class _GatedMyBookingsService extends BookingService {
  final gate = Completer<List<BookingModel>>();

  @override
  Future<List<BookingModel>> getMyBookings({
    String? status,
    int page = 1,
    int pageSize = 50,
  }) => gate.future;
}

class _SpyBookingProvider extends BookingProvider {
  int fetchMyBookingsCount = 0;

  @override
  Future<void> fetchMyBookings({bool forceRefresh = false}) async {
    fetchMyBookingsCount += 1;
  }
}

Future<void> _advanceToPaymentStep(WidgetTester tester) async {
  for (var i = 0; i < 2; i++) {
    final next = find.widgetWithText(FilledButton, 'Tiếp tục');
    if (next.evaluate().isEmpty) return;
    await tester.tap(next);
    await tester.pumpAndSettle();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    _seedAccessToken();
  });

  group('PaymentModel & Mock Payment helpers', () {
    test('normalizes mock methods and maps Vietnamese labels', () {
      expect(normalizeMockPaymentMethod('mock_bank'), 'MOCK_BANK');
      expect(normalizeMockPaymentMethod('MOCK_CARD'), 'MOCK_WALLET');
      expect(normalizeMockPaymentMethod('VNPAY'), 'MOCK_WALLET');
      expect(mockPaymentMethodLabel('VNPAY'), 'VNPay');
      expect(normalizeMockPaymentMethod('SIMULATED'), 'SIMULATED');
      expect(normalizeMockPaymentMethod('SEPAY'), 'MOCK_WALLET');
      expect(normalizeMockPaymentMethod('SEPAY_VA'), 'MOCK_WALLET');
      expect(
        mockPaymentMethodLabel('SEPAY_VA'),
        'Chuyển khoản ngân hàng (SePay)',
      );
      expect(normalizeMockPaymentMethod('unknown'), 'MOCK_WALLET');

      expect(mockPaymentMethodLabel('MOCK_WALLET'), 'Ví điện tử');
      expect(mockPaymentMethodLabel('MOCK_BANK'), 'Chuyển khoản ngân hàng');
      expect(mockPaymentMethodLabel('MOCK_CARD'), 'Thẻ thanh toán');
      expect(mockPaymentMethodLabel('SIMULATED'), 'Thanh toán trực tuyến');
    });

    test('parses PENDING/PAID/FAILED Mock Payment payloads and canRetry', () {
      final pendingSession = PaymentSessionResult.fromResponse(
        _mockSessionPayload(phuongThuc: 'MOCK_BANK', trangThai: 'PENDING'),
      );
      final pending = pendingSession.payment!;
      expect(pending.isPending, isTrue);
      expect(pending.isPaid, isFalse);
      expect(pending.canRetry, isFalse);
      expect(pending.methodLabel, 'Chuyển khoản ngân hàng');
      expect(pending.hasGhiChu, isTrue);

      final failed = PaymentModel.fromJson({
        'id': 8,
        'dat_phong_id': 12,
        'ma_nguoi_dung': 2,
        'so_tien': '1500000',
        'phuong_thuc': 'MOCK_CARD',
        'trang_thai': 'FAILED',
        'result_message': 'Fallback message từ ghi chú',
      });
      expect(failed.isFailed, isTrue);
      expect(failed.canRetry, isTrue);
      expect(failed.ghiChu, 'Fallback message từ ghi chú');

      final paidSession = PaymentSessionResult.fromResponse(
        _mockSessionPayload(
          trangThai: 'PAID',
          bookingStatus: 'confirmed',
          phuongThuc: 'MOCK_CARD',
          transId: 'MOCK_TX_999888',
          paidAt: '2026-11-14T08:00:00.000Z',
        ),
      );
      expect(paidSession.isPaid, isTrue);
      expect(paidSession.payment!.transId, 'MOCK_TX_999888');
      expect(paidSession.payment!.canRetry, isFalse);
    });

    test('BookingModel distinguishes paidPayment vs latestPayment', () {
      final pendingBooking = _sampleBookingModel(
        bookingStatus: 'pending',
        payments: [
          {
            'id': 3,
            'dat_phong_id': 12,
            'ma_nguoi_dung': 2,
            'so_tien': '1500000',
            'phuong_thuc': 'MOCK_WALLET',
            'trang_thai': 'CANCELLED',
          },
        ],
      );
      expect(pendingBooking.hasPaidPayment, isFalse);
      expect(pendingBooking.paidPayment, isNull);
      expect(pendingBooking.latestPayment?.isCancelled, isTrue);

      final confirmedBooking = _sampleBookingModel(
        bookingStatus: 'confirmed',
        payments: [
          {
            'id': 4,
            'dat_phong_id': 12,
            'ma_nguoi_dung': 2,
            'so_tien': '1500000',
            'phuong_thuc': 'MOCK_BANK',
            'trang_thai': 'PAID',
          },
          {
            'id': 3,
            'dat_phong_id': 12,
            'ma_nguoi_dung': 2,
            'so_tien': '1500000',
            'phuong_thuc': 'MOCK_WALLET',
            'trang_thai': 'CANCELLED',
          },
        ],
      );
      expect(confirmedBooking.hasPaidPayment, isTrue);
      expect(confirmedBooking.paidPayment?.id, 4);
      expect(
        confirmedBooking.paidPayment?.methodLabel,
        'Chuyển khoản ngân hàng',
      );
    });
  });

  group('PaymentService (Mock Payment)', () {
    test(
      'calls checkout, get, fail, retry, confirm, cancel endpoints and throws PaymentException on 409',
      () async {
        final calledRequests = <String>[];
        final client = MockClient((req) async {
          calledRequests.add('${req.method} ${req.url.path}');
          expect(req.headers['authorization'], 'Bearer test-access-token');

          if (req.method == 'POST' &&
              req.url.path.endsWith('/payments/checkout')) {
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            expect(body['paymentMethod'], 'MOCK_BANK');
            return _utf8JsonResponse(
              _mockSessionPayload(phuongThuc: 'MOCK_BANK'),
              201,
            );
          }

          if (req.method == 'GET' &&
              req.url.path.endsWith('/payments/bookings/12')) {
            return _utf8JsonResponse(
              _mockSessionPayload(phuongThuc: 'MOCK_BANK'),
              200,
            );
          }

          if (req.method == 'POST' &&
              req.url.path.endsWith('/payments/bookings/12/fail')) {
            return _utf8JsonResponse(
              _mockSessionPayload(
                phuongThuc: 'MOCK_BANK',
                trangThai: 'FAILED',
                ghiChu: 'Lỗi mô phỏng',
              ),
              200,
            );
          }

          if (req.method == 'POST' &&
              req.url.path.endsWith('/payments/bookings/12/retry')) {
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            expect(body['paymentMethod'], 'MOCK_WALLET');
            return _utf8JsonResponse(
              _mockSessionPayload(
                paymentId: 6,
                phuongThuc: 'MOCK_WALLET',
                orderId: 'MOCK_12_RETRY_2',
              ),
              201,
            );
          }

          if (req.method == 'POST' &&
              req.url.path.endsWith('/payments/bookings/12/confirm')) {
            return _utf8JsonResponse(
              _mockSessionPayload(
                paymentId: 6,
                phuongThuc: 'MOCK_WALLET',
                trangThai: 'PAID',
                bookingStatus: 'confirmed',
                transId: 'MOCK_TX_7788',
                paidAt: '2026-11-14T09:00:00.000Z',
              ),
              200,
            );
          }

          if (req.method == 'POST' &&
              req.url.path.endsWith('/payments/bookings/12/cancel')) {
            return _utf8JsonResponse({
              'message': 'Đơn đã thanh toán trước đó, không thể hủy.',
            }, 409);
          }

          return _utf8JsonResponse({'message': 'Unexpected request'}, 404);
        });

        await http.runWithClient(() async {
          final service = PaymentService();

          final checkout = await service.checkoutBooking(
            _sampleDraft(),
            paymentMethod: 'MOCK_BANK',
          );
          expect(checkout.payment?.isPending, isTrue);

          final fetched = await service.getBookingPayment(12);
          expect(fetched.booking.id, 12);

          final failed = await service.failMockPayment(
            12,
            paymentId: 5,
            reason: 'Lỗi mô phỏng',
          );
          expect(failed.payment?.isFailed, isTrue);

          final retried = await service.retryMockPayment(
            12,
            paymentMethod: 'MOCK_WALLET',
          );
          expect(retried.payment?.id, 6);
          expect(retried.payment?.phuongThuc, 'MOCK_WALLET');

          final confirmed = await service.confirmMockPayment(
            12,
            paymentId: 6,
            paymentMethod: 'MOCK_WALLET',
          );
          expect(confirmed.isPaid, isTrue);
          expect(confirmed.payment?.transId, 'MOCK_TX_7788');

          await expectLater(
            service.cancelBookingPayment(12),
            throwsA(
              isA<PaymentException>().having(
                (e) => e.statusCode,
                'statusCode',
                409,
              ),
            ),
          );
        }, () => client);

        expect(calledRequests.length, 6);
      },
    );
  });

  group('BookingConfirmationScreen -> PaymentScreen Mock Payment UI flow', () {
    testWidgets(
      'selects MOCK_WALLET, creates session, confirms mock payment, renders receipt, and syncs BookingProvider',
      (tester) async {
        final paymentProvider = PaymentProvider();
        final spyBookingProvider = _SpyBookingProvider();
        final draft = _sampleDraft();
        String? checkoutMethod;
        String? confirmMethod;

        final client = MockClient((req) async {
          if (req.method == 'POST' &&
              req.url.path.endsWith('/payments/checkout')) {
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            checkoutMethod = body['paymentMethod']?.toString();
            return _utf8JsonResponse(
              _mockSessionPayload(phuongThuc: checkoutMethod ?? 'MOCK_WALLET'),
              201,
            );
          }

          if (req.method == 'POST' &&
              req.url.path.endsWith('/payments/bookings/12/confirm')) {
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            confirmMethod = body['paymentMethod']?.toString();
            return _utf8JsonResponse(
              _mockSessionPayload(
                phuongThuc: confirmMethod ?? 'MOCK_WALLET',
                trangThai: 'PAID',
                bookingStatus: 'confirmed',
                transId: 'MOCK_TX_CARD_01',
                paidAt: '2026-11-14T10:00:00.000Z',
              ),
              200,
            );
          }

          return _utf8JsonResponse({'message': 'Unexpected route'}, 500);
        });

        final router = GoRouter(
          initialLocation: '/home/room/1/booking-confirm',
          routes: [
            GoRoute(
              path: '/home',
              builder: (_, _) => const Scaffold(body: Text('HOME_PAGE')),
            ),
            GoRoute(
              path: '/home/trips',
              builder: (_, _) => const Scaffold(body: Text('TRIPS_PAGE')),
            ),
            GoRoute(
              path: '/home/room/1/booking-confirm',
              builder: (_, _) => BookingConfirmationScreen(draft: draft),
            ),
            GoRoute(
              path: '/home/bookings/:bookingId/payment',
              builder: (context, state) {
                final bookingId =
                    int.tryParse(state.pathParameters['bookingId'] ?? '') ?? 0;
                final args = state.extra as PaymentRouteArgs?;
                return PaymentScreen(
                  bookingId: bookingId,
                  initialSession: args?.session,
                  draft: args?.draft,
                );
              },
            ),
          ],
        );

        await http.runWithClient(() async {
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<BookingProvider>.value(
                  value: spyBookingProvider,
                ),
                ChangeNotifierProvider.value(value: paymentProvider),
              ],
              child: MaterialApp.router(routerConfig: router),
            ),
          );
          await tester.pumpAndSettle();

          await _advanceToPaymentStep(tester);
          expect(find.text('Chế độ giả lập'), findsNothing);
          expect(find.text('Ví điện tử'), findsOneWidget);
          expect(find.text('Chuyển khoản ngân hàng'), findsOneWidget);
          expect(find.text('Thẻ thanh toán'), findsNothing);
          expect(find.text('VNPay'), findsNothing);

          await tester.ensureVisible(find.text('Ví điện tử'));
          await tester.tap(find.text('Ví điện tử'));
          await tester.pumpAndSettle();

          await tester.tap(find.text('Tiếp tục thanh toán'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          expect(checkoutMethod, 'MOCK_WALLET');
          expect(find.text('Chi tiết thanh toán'), findsOneWidget);
          expect(find.text('Xác nhận thanh toán'), findsOneWidget);
          expect(find.text('Báo lỗi giao dịch'), findsOneWidget);
          expect(find.text('Đổi cách thanh toán'), findsOneWidget);
          expect(find.text('Hủy phiên'), findsNothing);

          await tester.tap(find.text('Xác nhận thanh toán'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          expect(confirmMethod, 'MOCK_WALLET');
          expect(spyBookingProvider.fetchMyBookingsCount, 1);
          expect(find.text('Đặt phòng thành công'), findsWidgets);
          expect(find.text('Thông tin lưu trú'), findsOneWidget);
          expect(find.text('#12'), findsOneWidget);
          expect(find.text('Đã xác nhận'), findsOneWidget);
          expect(find.text('MOCK_TX_CARD_01'), findsOneWidget);
          expect(find.text('Xem chuyến đi'), findsOneWidget);
          expect(find.text('Về trang chủ'), findsOneWidget);
        }, () => client);
      },
    );

    testWidgets(
      'supports fail -> retry -> Đổi cách thanh toán lifecycle on PaymentScreen',
      (tester) async {
        final paymentProvider = PaymentProvider();
        final initialSession = PaymentSessionResult.fromResponse(
          _mockSessionPayload(phuongThuc: 'MOCK_WALLET', trangThai: 'PENDING'),
        );
        final retryMethods = <String?>[];
        var cancelCalls = 0;

        final client = MockClient((req) async {
          if (req.method == 'POST' &&
              req.url.path.endsWith('/payments/bookings/12/fail')) {
            return _utf8JsonResponse(
              _mockSessionPayload(
                phuongThuc: 'MOCK_WALLET',
                trangThai: 'FAILED',
                ghiChu: 'Thanh toán thất bại theo thao tác kiểm thử',
              ),
              200,
            );
          }

          if (req.method == 'POST' &&
              req.url.path.endsWith('/payments/bookings/12/retry')) {
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            retryMethods.add(body['paymentMethod']?.toString());
            final paymentId = 8 + retryMethods.length;
            return _utf8JsonResponse(
              _mockSessionPayload(
                paymentId: paymentId,
                phuongThuc: body['paymentMethod']?.toString() ?? 'MOCK_BANK',
                trangThai: 'PENDING',
                orderId: 'MOCK_12_RETRY_$paymentId',
              ),
              201,
            );
          }

          if (req.url.path.endsWith('/payments/bookings/12/cancel')) {
            cancelCalls += 1;
          }

          return _utf8JsonResponse({'message': 'Unexpected route'}, 500);
        });

        final router = GoRouter(
          initialLocation: '/home/bookings/12/payment',
          routes: [
            GoRoute(
              path: '/home',
              builder: (_, _) => const Scaffold(body: Text('HOME_PAGE')),
            ),
            GoRoute(
              path: '/home/bookings/:bookingId/payment',
              builder: (_, _) =>
                  PaymentScreen(bookingId: 12, initialSession: initialSession),
            ),
          ],
        );

        await http.runWithClient(() async {
          await tester.pumpWidget(
            ChangeNotifierProvider.value(
              value: paymentProvider,
              child: MaterialApp.router(routerConfig: router),
            ),
          );
          await tester.pumpAndSettle();

          await tester.ensureVisible(find.text('Báo lỗi giao dịch'));
          await tester.tap(find.text('Báo lỗi giao dịch'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          expect(find.text('Thanh toán không thành công'), findsWidgets);
          expect(find.text('Thử thanh toán lại'), findsWidgets);

          await tester.ensureVisible(find.text('Chuyển khoản ngân hàng'));
          await tester.tap(find.text('Chuyển khoản ngân hàng'));
          await tester.pump();

          await tester.tap(find.text('Thử thanh toán lại').last);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          expect(find.text('Chuyển khoản VietQR'), findsOneWidget);
          expect(find.textContaining('Mã phiên'), findsNothing);
          expect(find.text('Xác nhận thanh toán'), findsOneWidget);
          expect(retryMethods, ['MOCK_BANK']);

          await tester.ensureVisible(find.text('Đổi cách thanh toán'));
          await tester.tap(find.text('Đổi cách thanh toán'));
          await tester.pumpAndSettle();
          expect(find.text('Chọn cách thanh toán'), findsOneWidget);
          expect(find.text('Đang dùng'), findsOneWidget);
          await tester.tap(find.text('Chuyển khoản ngân hàng').last);
          await tester.pumpAndSettle();
          expect(retryMethods, ['MOCK_BANK']);

          await tester.ensureVisible(find.text('Đổi cách thanh toán'));
          await tester.tap(find.text('Đổi cách thanh toán'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Ví điện tử').last);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          expect(retryMethods, ['MOCK_BANK', 'MOCK_WALLET']);
          expect(cancelCalls, 0);
          expect(find.text('Chuyển khoản VietQR'), findsNothing);
          expect(find.text('Đã chuyển sang Ví điện tử.'), findsOneWidget);
          expect(find.text('Xác nhận thanh toán'), findsOneWidget);
        }, () => client);
      },
    );
  });

  group('TripCard & TripInvoiceModal status rendering', () {
    testWidgets(
      'shows Thanh toán CTA on pending unpaid booking and Đang chờ thanh toán in invoice',
      (tester) async {
        final unpaidBooking = _sampleBookingModel(
          bookingStatus: 'pending',
          payments: [
            {
              'id': 3,
              'dat_phong_id': 12,
              'ma_nguoi_dung': 2,
              'so_tien': '1500000',
              'phuong_thuc': 'MOCK_WALLET',
              'trang_thai': 'CANCELLED',
            },
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: TripCard(booking: unpaidBooking),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Thanh toán'), findsOneWidget);
        expect(find.text('Xem đánh giá'), findsNothing);

        await tester.ensureVisible(find.text('Hóa đơn'));
        await tester.tap(find.text('Hóa đơn'));
        await tester.pumpAndSettle();

        expect(find.text('Đang chờ thanh toán'), findsOneWidget);
        expect(find.text('Ví điện tử'), findsOneWidget);
      },
    );

    testWidgets(
      'shows Đã thanh toán thành công and methodLabel for confirmed PAID booking',
      (tester) async {
        final paidBooking = _sampleBookingModel(
          bookingStatus: 'confirmed',
          payments: [
            {
              'id': 4,
              'dat_phong_id': 12,
              'ma_nguoi_dung': 2,
              'so_tien': '1500000',
              'phuong_thuc': 'MOCK_BANK',
              'order_id': 'MOCK_12_ORDER',
              'trans_id': 'MOCK_TX_PAID',
              'trang_thai': 'PAID',
              'paid_at': '2026-11-14T10:00:00.000Z',
            },
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: SingleChildScrollView(
                  child: TripCard(booking: paidBooking),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Thanh toán'), findsNothing);
        expect(find.text('Xem đánh giá'), findsOneWidget);

        await tester.ensureVisible(find.text('Hóa đơn'));
        await tester.tap(find.text('Hóa đơn'));
        await tester.pumpAndSettle();

        expect(find.text('Đã thanh toán thành công'), findsOneWidget);
        expect(find.text('Chuyển khoản ngân hàng'), findsOneWidget);
        expect(find.byType(TripInvoiceModal), findsOneWidget);
      },
    );

    testWidgets(
      'PaymentScreen and PaymentSuccessReceiptView render without overflow at 320px width',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final paymentProvider = PaymentProvider();
        final pendingSession = PaymentSessionResult.fromResponse(
          _mockSessionPayload(phuongThuc: 'MOCK_WALLET', trangThai: 'PENDING'),
        );

        final routerPending = GoRouter(
          initialLocation: '/home/bookings/12/payment',
          routes: [
            GoRoute(
              path: '/home',
              builder: (_, _) => const Scaffold(body: Text('HOME_PAGE')),
            ),
            GoRoute(
              path: '/home/bookings/:bookingId/payment',
              builder: (_, _) =>
                  PaymentScreen(bookingId: 12, initialSession: pendingSession),
            ),
          ],
        );

        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: paymentProvider,
            child: MaterialApp.router(routerConfig: routerPending),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Chi tiết thanh toán'), findsOneWidget);

        final paidSession = PaymentSessionResult.fromResponse(
          _mockSessionPayload(
            phuongThuc: 'MOCK_BANK',
            trangThai: 'PAID',
            bookingStatus: 'confirmed',
            transId: 'MOCK_TX_320PX_01',
          ),
        );
        paymentProvider.reset();
        final routerPaid = GoRouter(
          initialLocation: '/home/bookings/12/payment',
          routes: [
            GoRoute(
              path: '/home',
              builder: (_, _) => const Scaffold(body: Text('HOME_PAGE')),
            ),
            GoRoute(
              path: '/home/trips',
              builder: (_, _) => const Scaffold(body: Text('TRIPS_PAGE')),
            ),
            GoRoute(
              path: '/home/bookings/:bookingId/payment',
              builder: (_, _) =>
                  PaymentScreen(bookingId: 12, initialSession: paidSession),
            ),
          ],
        );

        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: paymentProvider,
            child: MaterialApp.router(routerConfig: routerPaid),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Đặt phòng thành công'), findsWidgets);
        expect(find.text('Xem chuyến đi'), findsOneWidget);
        expect(find.text('Về trang chủ'), findsOneWidget);
      },
    );

    test(
      'PaymentBookingSummary parses adults, child ages, pets and unit price cleanly',
      () {
        final summary = PaymentBookingSummary.fromJson({
          'id': 55,
          'ten_phong': 'Villa Đồi Thông',
          'ngay_den': '2026-12-10T14:00:00.000Z',
          'ngay_di': '2026-12-12T12:00:00.000Z',
          'so_luong_khach': 3,
          'so_nguoi_lon': 2,
          'so_tre_em': 1,
          'so_thu_cung': 1,
          'do_tuoi_tre_em': [0],
          'gia_don_vi': 900000,
          'tong_tien': 1800000,
          'trang_thai': 'pending',
        });

        expect(summary.soNguoiLon, 2);
        expect(summary.soTreEm, 1);
        expect(summary.soThuCung, 1);
        expect(summary.doTuoiTreEm, [0]);
        expect(summary.giaDonVi, 900000);
        expect(summary.guestSummaryText, contains('2 người lớn'));
        expect(summary.guestSummaryText, contains('1 trẻ em'));
        expect(summary.guestSummaryText, contains('1 thú cưng'));
      },
    );

    testWidgets(
      'TripCard highlights expired hold and PaymentScreen blocks Confirm on expired PENDING session (TASK 03)',
      (tester) async {
        final expiredBooking = BookingModel.fromJson({
          'id': 88,
          'ma_phong': 1,
          'ngay_den': '2026-12-10T00:00:00.000Z',
          'ngay_di': '2026-12-12T00:00:00.000Z',
          'so_luong_khach': 2,
          'ma_nguoi_dat': 2,
          'trang_thai': 'pending',
          'is_hold_expired': true,
          'hold_expires_at': DateTime.now()
              .subtract(const Duration(minutes: 2))
              .toUtc()
              .toIso8601String(),
          'Phong': {
            'id': 1,
            'ten_phong': 'Studio Trung Tâm Q1',
            'gia_tien': 750000,
          },
          'ThanhToan': const [],
        });

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: TripCard(booking: expiredBooking),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Chờ thanh toán'), findsOneWidget);
        expect(find.text('Đặt lại'), findsOneWidget);

        final expiredSession = PaymentSessionResult.fromResponse({
          'status': 'success',
          'statusCode': 200,
          'data': {
            'item': {
              'booking': {
                'id': 88,
                'ngay_den': '2026-12-10T00:00:00.000Z',
                'ngay_di': '2026-12-12T00:00:00.000Z',
                'ten_phong': 'Studio Trung Tâm Q1',
                'so_luong_khach': 2,
                'trang_thai': 'pending',
                'tong_tien': 1500000,
                'is_hold_expired': true,
              },
              'payment': {
                'id': 19,
                'dat_phong_id': 88,
                'ma_nguoi_dung': 2,
                'so_tien': '1500000',
                'phuong_thuc': 'MOCK_WALLET',
                'order_id': 'MOCK_88_EXP',
                'trang_thai': 'PENDING',
                'expired_at': DateTime.now()
                    .subtract(const Duration(seconds: 30))
                    .toUtc()
                    .toIso8601String(),
              },
            },
          },
        });

        final paymentProvider = PaymentProvider();
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: paymentProvider,
            child: MaterialApp(
              home: PaymentScreen(
                bookingId: 88,
                initialSession: expiredSession,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Xác nhận thanh toán'), findsNothing);
        expect(find.text('Thử thanh toán lại'), findsNothing);
        expect(find.text('Đã hết thời gian giữ chỗ'), findsWidgets);
        expect(
          find.text('Vui lòng chọn lại ngày để tiếp tục đặt phòng.'),
          findsWidgets,
        );
        expect(find.text('Về trang phòng'), findsWidgets);
      },
    );

    testWidgets(
      'TripCard opens TripEditModal for pending future booking and submits PATCH /api/bookings/:id (TASK 05)',
      (tester) async {
        _seedAccessToken();
        Map<String, dynamic>? capturedPatch;
        final tripNow = DateTime.now();
        final tripIn = tripNow
            .add(const Duration(days: 10))
            .toUtc()
            .toIso8601String();
        final tripOut = tripNow
            .add(const Duration(days: 12))
            .toUtc()
            .toIso8601String();
        final initialBooking = BookingModel.fromJson({
          'id': 12,
          'ma_phong': 1,
          'ngay_den': tripIn,
          'ngay_di': tripOut,
          'so_luong_khach': 1,
          'so_nguoi_lon': 1,
          'so_tre_em': 0,
          'so_thu_cung': 0,
          'gia_don_vi': 750000,
          'tong_tien': 1500000,
          'ma_nguoi_dat': 2,
          'trang_thai': 'pending',
          'createdAt': DateTime.now().toUtc().toIso8601String(),
          'Phong': {
            'id': 1,
            'ten_phong': 'Studio Trung Tâm Q1',
            'gia_tien': 750000,
            'khach': 4,
            'cho_phep_thu_cung': true,
            'so_thu_cung_toi_da': 2,
          },
          'ThanhToan': const [],
        });

        final client = MockClient((req) async {
          if (req.url.path.endsWith('/room/1/availability')) {
            return _utf8JsonResponse({'unavailableRanges': const []}, 200);
          }
          if (req.method == 'PATCH' && req.url.path.endsWith('/bookings/12')) {
            capturedPatch = jsonDecode(req.body) as Map<String, dynamic>;
            return _utf8JsonResponse({
              'item': {
                'id': 12,
                'ma_phong': 1,
                'ngay_den': tripIn,
                'ngay_di': tripOut,
                'so_luong_khach': 2,
                'so_nguoi_lon': 2,
                'so_tre_em': 0,
                'so_thu_cung': 1,
                'gia_don_vi': 750000,
                'tong_tien': 1500000,
                'ma_nguoi_dat': 2,
                'trang_thai': 'pending',
                'ThanhToan': const [],
              },
            }, 200);
          }
          return _utf8JsonResponse({'message': 'Not found'}, 404);
        });

        await http.runWithClient(() async {
          final bookingProvider = BookingProvider();
          await tester.pumpWidget(
            ChangeNotifierProvider<BookingProvider>.value(
              value: bookingProvider,
              child: MaterialApp(
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: TripCard(booking: initialBooking),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Chỉnh sửa'), findsOneWidget);
          await tester.ensureVisible(find.text('Chỉnh sửa'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Chỉnh sửa'));
          await tester.pumpAndSettle();

          expect(find.text('Chỉnh sửa đơn đặt phòng'), findsOneWidget);
          final incrementIcons = find.byIcon(Icons.add_circle_outline_rounded);
          await tester.ensureVisible(incrementIcons.at(0));
          await tester.tap(incrementIcons.at(0));
          await tester.ensureVisible(incrementIcons.at(2));
          await tester.tap(incrementIcons.at(2));
          await tester.pump();

          await tester.ensureVisible(find.text('Lưu thay đổi'));
          await tester.tap(find.text('Lưu thay đổi'));
          await tester.pumpAndSettle();

          expect(capturedPatch, isNotNull);
          expect(capturedPatch!['so_nguoi_lon'], 2);
          expect(capturedPatch!['so_thu_cung'], 1);
          expect(
            find.text('Đã cập nhật đơn đặt phòng thành công.'),
            findsOneWidget,
          );
        }, () => client);
      },
    );
  });

  group('VietQR MOCK_BANK, idempotent alreadyConfirmed & 15m expiry flow', () {
    test(
      'PaymentModel and PaymentSessionResult remain backward compatible with legacy and VietQR JSON',
      () {
        final legacyPayment = PaymentModel.fromJson({
          'id': 1,
          'dat_phong_id': 12,
          'ma_nguoi_dung': 2,
          'so_tien': 1500000,
          'phuong_thuc': 'MOCK_WALLET',
          'trang_thai': 'PENDING',
        });
        expect(legacyPayment.qrCodeUrl, isNull);
        expect(legacyPayment.noiDungChuyenKhoan, isNull);

        final vietQrSession = PaymentSessionResult.fromResponse({
          'status': 'success',
          'statusCode': 200,
          'data': {
            'item': {
              'alreadyConfirmed': true,
              'booking': {
                'id': 12,
                'ma_phong': 9,
                'ten_phong': 'Studio Q1',
                'ngay_den': '2026-12-10T14:00:00.000Z',
                'ngay_di': '2026-12-12T12:00:00.000Z',
                'trang_thai': 'confirmed',
                'tong_tien': 1500000,
              },
              'payment': {
                'id': 88,
                'dat_phong_id': 12,
                'ma_nguoi_dung': 2,
                'so_tien': 1500000,
                'phuong_thuc': 'MOCK_BANK',
                'trang_thai': 'PAID',
                'qr_code_url':
                    'https://img.vietqr.io/image/MB-0123456789-compact2.png?amount=1500000&addInfo=STAYLY%20DP12',
                'noi_dung_chuyen_khoan': 'STAYLY DP12',
              },
            },
          },
        });

        expect(vietQrSession.alreadyConfirmed, isTrue);
        expect(vietQrSession.isPaid, isTrue);
        expect(vietQrSession.booking.maPhong, 9);
        expect(vietQrSession.payment?.noiDungChuyenKhoan, 'STAYLY DP12');
        expect(vietQrSession.payment?.qrCodeUrl, contains('img.vietqr.io'));
      },
    );

    testWidgets(
      'MOCK_BANK renders VietQR image/details, copies transfer content, and confirms idempotent alreadyConfirmed=true',
      (tester) async {
        _seedAccessToken();
        String? clipboardText;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
              if (call.method == 'Clipboard.setData') {
                clipboardText = (call.arguments as Map)['text']?.toString();
                return null;
              }
              if (call.method == 'Clipboard.getData') {
                return {'text': clipboardText};
              }
              return null;
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        final bankSession = PaymentSessionResult.fromResponse({
          'status': 'success',
          'statusCode': 200,
          'data': {
            'item': {
              'booking': {
                'id': 12,
                'ma_phong': 5,
                'ngay_den': '2026-12-10T14:00:00.000Z',
                'ngay_di': '2026-12-12T12:00:00.000Z',
                'ten_phong': 'Studio Trung Tâm Q1',
                'so_luong_khach': 2,
                'trang_thai': 'pending',
                'tong_tien': 1500000,
              },
              'payment': {
                'id': 77,
                'dat_phong_id': 12,
                'ma_nguoi_dung': 2,
                'so_tien': '1500000',
                'phuong_thuc': 'MOCK_BANK',
                'order_id': 'MOCKPAY-12-BANK',
                'trang_thai': 'PENDING',
                'qr_code_url':
                    'https://img.vietqr.io/image/MB-0123456789-compact2.png?amount=1500000&addInfo=STAYLY%20DP12',
                'noi_dung_chuyen_khoan': 'STAYLY DP12',
                'expired_at': DateTime.now()
                    .add(const Duration(minutes: 10))
                    .toUtc()
                    .toIso8601String(),
              },
            },
          },
        });

        const samplePngBase64 =
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';
        const sampleVietQrSvg =
            '<svg xmlns="http://www.w3.org/2000/svg" width="540" height="640" viewBox="0 0 540 640">'
            '<rect width="540" height="640" fill="#ffffff"/>'
            '<image x="0" y="0" width="540" height="640" href="data:image/png;base64,$samplePngBase64"/>'
            '<g transform="translate(92 94) scale(6.7)"><path fill="#111111" d="M0 0h7v7h-7z"/></g>'
            '<text x="270" y="562" text-anchor="middle">QUY VAC XIN COVID</text>'
            '</svg>';

        var confirmCalls = 0;
        Uri? fetchedQrUri;
        final client = MockClient((req) async {
          if (req.method == 'GET' && req.url.host == 'img.vietqr.io') {
            fetchedQrUri = req.url;
            return http.Response.bytes(
              utf8.encode(sampleVietQrSvg),
              200,
              headers: {'content-type': 'image/svg+xml; charset=utf-8'},
            );
          }
          if (req.method == 'POST' &&
              req.url.path.endsWith('/payments/bookings/12/confirm')) {
            confirmCalls += 1;
            return _utf8JsonResponse({
              'status': 'success',
              'statusCode': 201,
              'data': {
                'message': 'Đơn đặt phòng đã được xác nhận thanh toán trước đó',
                'item': {
                  'alreadyConfirmed': true,
                  'booking': {
                    'id': 12,
                    'ma_phong': 5,
                    'ngay_den': '2026-12-10T14:00:00.000Z',
                    'ngay_di': '2026-12-12T12:00:00.000Z',
                    'ten_phong': 'Studio Trung Tâm Q1',
                    'so_luong_khach': 2,
                    'trang_thai': 'confirmed',
                    'tong_tien': 1500000,
                  },
                  'payment': {
                    'id': 77,
                    'dat_phong_id': 12,
                    'ma_nguoi_dung': 2,
                    'so_tien': '1500000',
                    'phuong_thuc': 'MOCK_BANK',
                    'order_id': 'MOCKPAY-12-BANK',
                    'trans_id': 'MOCKTX-77-TEST',
                    'trang_thai': 'PAID',
                    'qr_code_url':
                        'https://img.vietqr.io/image/MB-0123456789-compact2.png?amount=1500000&addInfo=STAYLY%20DP12',
                    'noi_dung_chuyen_khoan': 'STAYLY DP12',
                  },
                },
              },
            }, 201);
          }
          return _utf8JsonResponse({'message': 'Not found'}, 404);
        });

        final paymentProvider = PaymentProvider();
        final spyBookingProvider = _SpyBookingProvider();

        await http.runWithClient(() async {
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<BookingProvider>.value(
                  value: spyBookingProvider,
                ),
                ChangeNotifierProvider.value(value: paymentProvider),
              ],
              child: MaterialApp(
                home: PaymentScreen(bookingId: 12, initialSession: bankSession),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Chuyển khoản VietQR'), findsOneWidget);
          expect(fetchedQrUri?.path, endsWith('-compact2.svg'));
          expect(find.byType(Image), findsOneWidget);
          expect(find.byType(SvgPicture), findsOneWidget);
          expect(find.text('STAYLY DP12'), findsOneWidget);
          expect(find.text('Tôi đã chuyển khoản'), findsNothing);

          await tester.ensureVisible(find.text('Copy'));
          await tester.tap(find.text('Copy'));
          await tester.pump();
          expect(clipboardText, 'STAYLY DP12');
          expect(
            find.text('Đã sao chép nội dung chuyển khoản'),
            findsOneWidget,
          );

          await tester.tap(find.text('Xác nhận thanh toán'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          expect(confirmCalls, 1);
          expect(spyBookingProvider.fetchMyBookingsCount, 1);
          expect(find.text('Đặt phòng thành công'), findsWidgets);
        }, () => client);
      },
    );

    testWidgets(
      'VietQR normalizes .png/.jpg to .svg, supports raster PNG fallback, and retries on network error',
      (tester) async {
        expect(
          normalizeVietQrImageUrl(
            'https://img.vietqr.io/image/970415-113366668888-compact2.png?amount=100000',
          ),
          'https://img.vietqr.io/image/970415-113366668888-compact2.svg?amount=100000',
        );
        expect(
          normalizeVietQrImageUrl(
            'https://img.vietqr.io/image/970415-113366668888-compact2.jpg?amount=100000',
          ),
          'https://img.vietqr.io/image/970415-113366668888-compact2.svg?amount=100000',
        );
        expect(
          normalizeVietQrImageUrl('https://cdn.example.com/qr/demo.png'),
          'https://cdn.example.com/qr/demo.png',
        );

        final onePixelPng = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        );
        var svgAttempts = 0;

        final client = MockClient((req) async {
          if (req.url.host == 'img.vietqr.io') {
            svgAttempts += 1;
            if (svgAttempts == 1) {
              return http.Response('Upstream error', 503);
            }
            return http.Response.bytes(
              utf8.encode(
                '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">'
                '<rect width="100" height="100" fill="#ffffff"/>'
                '<path fill="#111111" d="M10 10h20v20h-20z"/>'
                '</svg>',
              ),
              200,
              headers: {'content-type': 'image/svg+xml; charset=utf-8'},
            );
          }
          if (req.url.host == 'cdn.example.com') {
            return http.Response.bytes(
              onePixelPng,
              200,
              headers: {'content-type': 'image/png'},
            );
          }
          return http.Response('Not found', 404);
        });

        final svgPayment = PaymentModel(
          id: 501,
          datPhongId: 42,
          maNguoiDung: 2,
          soTien: 1500000,
          trangThai: 'PENDING',
          phuongThuc: 'MOCK_BANK',
          qrCodeUrl:
              'https://img.vietqr.io/image/970415-113366668888-compact2.svg?amount=1500000',
          noiDungChuyenKhoan: 'STAYLY DP42',
        );

        await http.runWithClient(() async {
          await tester.pumpWidget(
            ChangeNotifierProvider(
              create: (_) => PaymentProvider(),
              child: MaterialApp(
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: MockPaymentCard(
                      payment: svgPayment,
                      amount: 1500000,
                      isBusy: false,
                      onFailPayment: () {},
                      onChangeMethod: () {},
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.textContaining('Không thể tải ảnh QR'), findsOneWidget);
          expect(find.text('Thử tải lại'), findsOneWidget);

          await tester.tap(find.text('Thử tải lại'));
          await tester.pumpAndSettle();
          expect(svgAttempts, 2);
          expect(find.byType(SvgPicture), findsOneWidget);

          final rasterPayment = PaymentModel(
            id: 502,
            datPhongId: 43,
            maNguoiDung: 2,
            soTien: 500000,
            trangThai: 'PENDING',
            phuongThuc: 'MOCK_BANK',
            qrCodeUrl: 'https://cdn.example.com/qr/demo.png',
            noiDungChuyenKhoan: 'STAYLY DP43',
          );
          await tester.pumpWidget(
            ChangeNotifierProvider(
              create: (_) => PaymentProvider(),
              child: MaterialApp(
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: MockPaymentCard(
                      payment: rasterPayment,
                      amount: 500000,
                      isBusy: false,
                      onFailPayment: () {},
                      onChangeMethod: () {},
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(Image), findsOneWidget);
          expect(tester.takeException(), isNull);
        }, () => client);
      },
    );

    testWidgets(
      'Countdown reaching 00:00 locks actions, shows non-dismissible dialog, clears selection, navigates via context.go without back stack, and disposes Timer',
      (tester) async {
        _seedAccessToken();
        final bookingProvider = BookingProvider();
        bookingProvider.setDateRange(
          DateTime.now().add(const Duration(days: 5)),
          DateTime.now().add(const Duration(days: 7)),
        );
        bookingProvider.setAdultsCount(3, maxGuests: 6);
        bookingProvider.setChildrenCount(1, maxGuests: 6);
        bookingProvider.setChildAge(0, 8);
        bookingProvider.setPetsCount(1, petsAllowed: true, maxPets: 2);

        var simulatedNow = DateTime.now();
        final shortHoldSession = PaymentSessionResult.fromResponse({
          'status': 'success',
          'statusCode': 200,
          'data': {
            'item': {
              'booking': {
                'id': 33,
                'ma_phong': 7,
                'ngay_den': '2026-12-15T14:00:00.000Z',
                'ngay_di': '2026-12-17T12:00:00.000Z',
                'ten_phong': 'Villa Biển',
                'so_luong_khach': 4,
                'trang_thai': 'pending',
                'tong_tien': 2000000,
              },
              'payment': {
                'id': 303,
                'dat_phong_id': 33,
                'ma_nguoi_dung': 2,
                'so_tien': '2000000',
                'phuong_thuc': 'MOCK_WALLET',
                'order_id': 'MOCKPAY-33-SHORT',
                'trang_thai': 'PENDING',
                'expired_at': simulatedNow
                    .add(const Duration(seconds: 2))
                    .toUtc()
                    .toIso8601String(),
              },
            },
          },
        });

        final paymentProvider = PaymentProvider();
        final router = GoRouter(
          initialLocation: '/home/bookings/33/payment',
          routes: [
            GoRoute(
              path: '/home',
              builder: (_, _) => const Scaffold(body: Text('HOME_PAGE')),
            ),
            GoRoute(
              path: '/home/room/:id',
              builder: (_, state) => Scaffold(
                body: Text('ROOM_DETAIL_${state.pathParameters['id']}'),
              ),
            ),
            GoRoute(
              path: '/home/bookings/:bookingId/payment',
              builder: (_, _) => PaymentScreen(
                bookingId: 33,
                initialSession: shortHoldSession,
                nowProvider: () => simulatedNow,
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
        await tester.pump();
        expect(find.text('Xác nhận thanh toán'), findsOneWidget);

        simulatedNow = simulatedNow.add(const Duration(seconds: 3));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();

        expect(find.text('Đã hết thời gian giữ chỗ'), findsWidgets);
        expect(
          find.text('Vui lòng chọn lại ngày để tiếp tục đặt phòng.'),
          findsWidgets,
        );
        expect(find.text('Thử thanh toán lại'), findsNothing);
        expect(find.text('Xác nhận thanh toán'), findsNothing);

        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Về trang phòng'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('ROOM_DETAIL_7'), findsOneWidget);
        expect(router.canPop(), isFalse);
        expect(bookingProvider.checkIn, isNull);
        expect(bookingProvider.checkOut, isNull);
        expect(bookingProvider.adultsCount, 1);
        expect(bookingProvider.childrenCount, 0);
        expect(bookingProvider.petsCount, 0);

        paymentProvider.reset();
        var activeNow = DateTime.now();
        final disposeSession = PaymentSessionResult.fromResponse(
          _mockSessionPayload(phuongThuc: 'MOCK_WALLET', trangThai: 'PENDING'),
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
            child: MaterialApp(
              home: PaymentScreen(
                bookingId: 12,
                initialSession: disposeSession,
                nowProvider: () => activeNow,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
        await tester.pump(const Duration(seconds: 2));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Backend transient 500 error does not trigger expired dialog while expired/overlap errors do, and BookingConfirmationScreen recovers to RoomDetailScreen',
      (tester) async {
        _seedAccessToken();
        final paymentProvider = PaymentProvider();
        final bookingProvider = BookingProvider();
        final activeSession = PaymentSessionResult.fromResponse(
          _mockSessionPayload(phuongThuc: 'MOCK_WALLET', trangThai: 'PENDING'),
        );

        var confirmAttempt = 0;
        final client = MockClient((req) async {
          if (req.method == 'POST' &&
              req.url.path.endsWith('/payments/bookings/12/confirm')) {
            confirmAttempt += 1;
            if (confirmAttempt == 1) {
              return _utf8JsonResponse({
                'message': 'Lỗi máy chủ tạm thời',
              }, 500);
            }
            return _utf8JsonResponse({
              'message': 'Đã hết thời gian giữ chỗ, vui lòng đặt lại',
            }, 400);
          }
          if (req.method == 'POST' &&
              req.url.path.endsWith('/payments/checkout')) {
            return _utf8JsonResponse({
              'message': 'Phòng đã được đặt trong khoảng thời gian này',
            }, 400);
          }
          return _utf8JsonResponse({'message': 'Not found'}, 404);
        });

        await http.runWithClient(() async {
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<BookingProvider>.value(
                  value: bookingProvider,
                ),
                ChangeNotifierProvider.value(value: paymentProvider),
              ],
              child: MaterialApp(
                home: PaymentScreen(
                  bookingId: 12,
                  initialSession: activeSession,
                  draft: _sampleDraft(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('Xác nhận thanh toán'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.byType(AlertDialog), findsNothing);
          expect(find.text('Lỗi máy chủ tạm thời'), findsWidgets);

          await tester.tap(find.text('Xác nhận thanh toán'));
          await tester.pump();
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(find.text('Đã hết thời gian giữ chỗ'), findsWidgets);

          paymentProvider.reset();
          final router = GoRouter(
            initialLocation: '/home/room/1/booking-confirm',
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const Scaffold(body: Text('HOME_PAGE')),
              ),
              GoRoute(
                path: '/home/room/:id',
                builder: (_, state) => Scaffold(
                  body: Text('ROOM_DETAIL_${state.pathParameters['id']}'),
                ),
              ),
              GoRoute(
                path: '/home/room/1/booking-confirm',
                builder: (_, _) =>
                    BookingConfirmationScreen(draft: _sampleDraft()),
              ),
            ],
          );

          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<BookingProvider>.value(
                  value: bookingProvider,
                ),
                ChangeNotifierProvider.value(value: paymentProvider),
              ],
              child: MaterialApp.router(routerConfig: router),
            ),
          );
          await tester.pumpAndSettle();

          await _advanceToPaymentStep(tester);
          await tester.tap(find.text('Tiếp tục thanh toán'));
          await tester.pumpAndSettle();
          expect(find.text('Phòng không còn khả dụng'), findsOneWidget);

          await tester.tap(find.text('Về trang phòng'));
          await tester.pumpAndSettle();
          expect(find.text('ROOM_DETAIL_1'), findsOneWidget);
        }, () => client);
      },
    );
  });

  group('P0-6 – đăng xuất trong lúc request đang chạy', () {
    test(
      'PaymentProvider.reset: phiên của người trước về muộn không ghi vào state',
      () async {
        final service = _GatedPaymentService();
        final provider = PaymentProvider(paymentService: service);

        final pending = provider.loadBookingPayment(12);
        provider.reset();
        service.gate.complete(
          PaymentSessionResult.fromResponse(_mockSessionPayload()),
        );
        await pending;

        expect(provider.currentSession, isNull);
        expect(provider.isLoadingPayment, isFalse);
      },
    );

    test(
      'BookingProvider.clear: chuyến đi của người trước về muộn không ghi vào state',
      () async {
        final service = _GatedMyBookingsService();
        final provider = BookingProvider(bookingService: service);

        final pending = provider.fetchMyBookings();
        provider.clear();
        service.gate.complete([_sampleBookingModel()]);
        await pending;

        expect(provider.myBookings, isEmpty);
        expect(provider.isLoadingMyBookings, isFalse);
      },
    );
  });

  group('P0-2 – hết giờ theo đồng hồ máy phải hỏi lại server', () {
    testWidgets(
      'server báo PAID → không mở hộp thoại hết hạn, hiện thanh toán thành công',
      (tester) async {
        var simulatedNow = DateTime.now();
        final requests = <String>[];
        final client = MockClient((req) async {
          requests.add('${req.method} ${req.url.path}');
          return _utf8JsonResponse(
            _mockSessionPayload(
              trangThai: 'PAID',
              bookingStatus: 'confirmed',
              transId: 'MOCK_TX_LAST_SECOND',
              paidAt: '2026-12-01T03:00:00.000Z',
            ),
            200,
          );
        });

        await http.runWithClient(() async {
          await tester.pumpWidget(
            ChangeNotifierProvider(
              create: (_) => PaymentProvider(),
              child: MaterialApp(
                home: PaymentScreen(
                  bookingId: 12,
                  initialSession: PaymentSessionResult.fromResponse(
                    _mockSessionPayload(),
                  ),
                  nowProvider: () => simulatedNow,
                ),
              ),
            ),
          );
          await tester.pump();
          expect(find.text('Xác nhận thanh toán'), findsOneWidget);

          simulatedNow = simulatedNow.add(const Duration(minutes: 16));
          await tester.pump(const Duration(seconds: 1));
          await tester.pump(const Duration(milliseconds: 100));
        }, () => client);

        expect(requests, ['GET /api/payments/bookings/12']);
        expect(find.text('Đã hết thời gian giữ chỗ'), findsNothing);
        expect(find.text('Đặt phòng thành công'), findsWidgets);

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  });

  group('Anti-double-tap & loading state guards', () {
    test(
      'PaymentProvider in-flight guards drop duplicate checkout/confirm/fail/retry/cancel calls cleanly',
      () async {
        _seedAccessToken();
        final checkoutCompleter = Completer<http.Response>();
        final actionCompleter = Completer<http.Response>();
        var checkoutCalls = 0;
        var confirmCalls = 0;
        var failCalls = 0;
        var retryCalls = 0;
        var cancelCalls = 0;

        final client = MockClient((req) {
          if (req.url.path.endsWith('/payments/checkout')) {
            checkoutCalls += 1;
            return checkoutCompleter.future;
          }
          if (req.url.path.endsWith('/payments/bookings/12/confirm')) {
            confirmCalls += 1;
            return actionCompleter.future;
          }
          if (req.url.path.endsWith('/payments/bookings/12/fail')) {
            failCalls += 1;
            return Future.value(_utf8JsonResponse(_mockSessionPayload(), 200));
          }
          if (req.url.path.endsWith('/payments/bookings/12/retry')) {
            retryCalls += 1;
            return Future.value(_utf8JsonResponse(_mockSessionPayload(), 201));
          }
          if (req.url.path.endsWith('/payments/bookings/12/cancel')) {
            cancelCalls += 1;
            return Future.value(_utf8JsonResponse(_mockSessionPayload(), 200));
          }
          return Future.value(_utf8JsonResponse({'message': 'Not found'}, 404));
        });

        await http.runWithClient(() async {
          final provider = PaymentProvider();

          final checkout1 = provider.checkoutBooking(_sampleDraft());
          final checkout2 = await provider.checkoutBooking(_sampleDraft());
          final blockedConfirm = await provider.confirmPayment(12);
          await Future<void>.delayed(const Duration(milliseconds: 10));
          expect(checkout2, isNull);
          expect(blockedConfirm, isNull);
          expect(checkoutCalls, 1);
          expect(confirmCalls, 0);

          checkoutCompleter.complete(
            _utf8JsonResponse(_mockSessionPayload(), 201),
          );
          final firstCheckoutResult = await checkout1;
          expect(firstCheckoutResult, isNotNull);

          final confirm1 = provider.confirmPayment(12, paymentId: 5);
          final confirm2 = await provider.confirmPayment(12, paymentId: 5);
          final blockedFail = await provider.failPayment(12, paymentId: 5);
          final blockedRetry = await provider.retryPayment(12);
          final blockedCancel = await provider.cancelPayment(12);
          await Future<void>.delayed(const Duration(milliseconds: 10));

          expect(confirm2, isNull);
          expect(blockedFail, isNull);
          expect(blockedRetry, isNull);
          expect(blockedCancel, isNull);
          expect(confirmCalls, 1);
          expect(failCalls, 0);
          expect(retryCalls, 0);
          expect(cancelCalls, 0);

          actionCompleter.complete(
            _utf8JsonResponse(
              _mockSessionPayload(
                trangThai: 'PAID',
                bookingStatus: 'confirmed',
              ),
              200,
            ),
          );
          final confirmedResult = await confirm1;
          expect(confirmedResult?.isPaid, isTrue);
          expect(provider.isBusy, isFalse);
        }, () => client);
      },
    );

    testWidgets(
      'BookingConfirmationScreen disables buttons and shows loading on Tiếp tục thanh toán without double POST',
      (tester) async {
        _seedAccessToken();
        final checkoutCompleter = Completer<http.Response>();
        var checkoutCalls = 0;

        final client = MockClient((req) {
          if (req.method == 'POST' &&
              req.url.path.endsWith('/payments/checkout')) {
            checkoutCalls += 1;
            return checkoutCompleter.future;
          }
          return Future.value(_utf8JsonResponse({'message': 'Not found'}, 404));
        });

        final paymentProvider = PaymentProvider();
        final router = GoRouter(
          initialLocation: '/home/room/1/booking-confirm',
          routes: [
            GoRoute(
              path: '/home/room/1/booking-confirm',
              builder: (_, _) =>
                  BookingConfirmationScreen(draft: _sampleDraft()),
            ),
            GoRoute(
              path: '/home/bookings/:bookingId/payment',
              builder: (_, state) {
                final args = state.extra as PaymentRouteArgs?;
                return PaymentScreen(
                  bookingId:
                      int.tryParse(state.pathParameters['bookingId'] ?? '') ??
                      0,
                  initialSession: args?.session,
                  draft: args?.draft,
                );
              },
            ),
          ],
        );

        await http.runWithClient(() async {
          await tester.pumpWidget(
            ChangeNotifierProvider.value(
              value: paymentProvider,
              child: MaterialApp.router(routerConfig: router),
            ),
          );
          await tester.pumpAndSettle();

          await _advanceToPaymentStep(tester);
          await tester.tap(find.text('Tiếp tục thanh toán'));
          await tester.pump();

          expect(find.text('Đang tạo giao dịch...'), findsOneWidget);
          final submitButton = tester.widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Đang tạo giao dịch...'),
          );
          final editButton = tester.widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Quay lại'),
          );
          expect(submitButton.onPressed, isNull);
          expect(editButton.onPressed, isNull);
          expect(find.byType(CircularProgressIndicator), findsOneWidget);

          await tester.tap(
            find.text('Đang tạo giao dịch...'),
            warnIfMissed: false,
          );
          await tester.pump();
          expect(checkoutCalls, 1);

          checkoutCompleter.complete(
            _utf8JsonResponse(_mockSessionPayload(), 201),
          );
          await tester.pumpAndSettle();
          expect(find.text('Chi tiết thanh toán'), findsOneWidget);
        }, () => client);
      },
    );

    testWidgets(
      'PaymentScreen & MockPaymentCard disable Xác nhận thanh toán, Đổi cách thanh toán, Thử lại and show loading during API calls',
      (tester) async {
        _seedAccessToken();
        final confirmCompleter = Completer<http.Response>();
        final changeCompleter = Completer<http.Response>();
        final retryCompleter = Completer<http.Response>();
        var confirmCalls = 0;
        var retryCalls = 0;

        final client = MockClient((req) {
          if (req.method == 'POST' &&
              req.url.path.endsWith('/payments/bookings/12/confirm')) {
            confirmCalls += 1;
            return confirmCompleter.future;
          }
          if (req.method == 'POST' &&
              req.url.path.endsWith('/payments/bookings/12/fail')) {
            return Future.value(
              _utf8JsonResponse(
                _mockSessionPayload(
                  phuongThuc: 'MOCK_WALLET',
                  trangThai: 'FAILED',
                ),
                200,
              ),
            );
          }
          if (req.method == 'POST' &&
              req.url.path.endsWith('/payments/bookings/12/retry')) {
            retryCalls += 1;
            return retryCalls == 1
                ? changeCompleter.future
                : retryCompleter.future;
          }
          return Future.value(_utf8JsonResponse({'message': 'Not found'}, 404));
        });

        final bankSession = PaymentSessionResult.fromResponse({
          'status': 'success',
          'statusCode': 200,
          'data': {
            'item': {
              'booking': {
                'id': 12,
                'ma_phong': 5,
                'ngay_den': '2026-12-10T14:00:00.000Z',
                'ngay_di': '2026-12-12T12:00:00.000Z',
                'ten_phong': 'Studio Trung Tâm Q1',
                'so_luong_khach': 2,
                'trang_thai': 'pending',
                'tong_tien': 1500000,
              },
              'payment': {
                'id': 77,
                'dat_phong_id': 12,
                'ma_nguoi_dung': 2,
                'so_tien': '1500000',
                'phuong_thuc': 'MOCK_BANK',
                'order_id': 'MOCKPAY-12-BANK',
                'trang_thai': 'PENDING',
                'noi_dung_chuyen_khoan': 'STAYLY DP12',
                'expired_at': DateTime.now()
                    .add(const Duration(minutes: 10))
                    .toUtc()
                    .toIso8601String(),
              },
            },
          },
        });

        await http.runWithClient(() async {
          final paymentProvider = PaymentProvider();
          await tester.pumpWidget(
            ChangeNotifierProvider.value(
              value: paymentProvider,
              child: MaterialApp(
                home: PaymentScreen(bookingId: 12, initialSession: bankSession),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.ensureVisible(find.text('Đổi cách thanh toán'));
          await tester.tap(find.text('Đổi cách thanh toán'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Ví điện tử').last);
          await tester.pump();

          expect(find.text('Đang đổi...'), findsOneWidget);
          final disabledBottomConfirm = tester.widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Xác nhận thanh toán'),
          );
          expect(disabledBottomConfirm.onPressed, isNull);
          expect(retryCalls, 1);

          await tester.tap(find.text('Đang đổi...'), warnIfMissed: false);
          await tester.pump();
          expect(retryCalls, 1);

          changeCompleter.complete(
            _utf8JsonResponse(
              _mockSessionPayload(
                phuongThuc: 'MOCK_WALLET',
                trangThai: 'PENDING',
              ),
              201,
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Chuyển khoản VietQR'), findsNothing);

          await tester.ensureVisible(find.text('Báo lỗi giao dịch'));
          await tester.tap(find.text('Báo lỗi giao dịch'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Chuyển khoản ngân hàng'));
          await tester.tap(find.text('Chuyển khoản ngân hàng'));
          await tester.pump();

          await tester.ensureVisible(find.text('Thử thanh toán lại').first);
          await tester.tap(find.text('Thử thanh toán lại').first);
          await tester.pump();

          expect(find.text('Đang tạo phiên...'), findsWidgets);
          for (final btn in tester.widgetList<FilledButton>(
            find.widgetWithText(FilledButton, 'Đang tạo phiên...'),
          )) {
            expect(btn.onPressed, isNull);
          }
          await tester.tap(
            find.text('Đang tạo phiên...').first,
            warnIfMissed: false,
          );
          await tester.pump();
          expect(retryCalls, 2);

          retryCompleter.complete(
            _utf8JsonResponse({
              'status': 'success',
              'statusCode': 201,
              'data': {
                'item': {
                  'booking': {
                    'id': 12,
                    'ma_phong': 5,
                    'ngay_den': '2026-12-10T14:00:00.000Z',
                    'ngay_di': '2026-12-12T12:00:00.000Z',
                    'ten_phong': 'Studio Trung Tâm Q1',
                    'so_luong_khach': 2,
                    'trang_thai': 'pending',
                    'tong_tien': 1500000,
                  },
                  'payment': {
                    'id': 78,
                    'dat_phong_id': 12,
                    'ma_nguoi_dung': 2,
                    'so_tien': '1500000',
                    'phuong_thuc': 'MOCK_BANK',
                    'order_id': 'MOCKPAY-12-RETRY',
                    'trang_thai': 'PENDING',
                    'noi_dung_chuyen_khoan': 'STAYLY DP12',
                    'expired_at': DateTime.now()
                        .add(const Duration(minutes: 10))
                        .toUtc()
                        .toIso8601String(),
                  },
                },
              },
            }, 201),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('Xác nhận thanh toán'));
          await tester.pump();

          expect(find.text('Đang xử lý...'), findsOneWidget);
          expect(
            tester
                .widget<FilledButton>(
                  find.widgetWithText(FilledButton, 'Đang xử lý...'),
                )
                .onPressed,
            isNull,
          );
          expect(
            tester
                .widget<TextButton>(
                  find.widgetWithText(TextButton, 'Đổi cách thanh toán'),
                )
                .onPressed,
            isNull,
          );
          await tester.tap(find.text('Đang xử lý...'), warnIfMissed: false);
          await tester.pump();
          expect(confirmCalls, 1);

          confirmCompleter.complete(
            _utf8JsonResponse(
              _mockSessionPayload(
                paymentId: 78,
                phuongThuc: 'MOCK_BANK',
                trangThai: 'PAID',
                bookingStatus: 'confirmed',
              ),
              200,
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Đặt phòng thành công'), findsWidgets);
        }, () => client);
      },
    );
  });

  group('Nhóm 9 – Chỉ báo bước trên PaymentScreen', () {
    Future<void> pumpPaymentScreen(
      WidgetTester tester,
      PaymentSessionResult session,
    ) async {
      final client = MockClient(
        (_) async => _utf8JsonResponse({'message': 'Unexpected route'}, 404),
      );
      final router = GoRouter(
        initialLocation: '/home/bookings/12/payment',
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('HOME_PAGE')),
          ),
          GoRoute(
            path: '/home/bookings/:bookingId/payment',
            builder: (_, _) =>
                PaymentScreen(bookingId: 12, initialSession: session),
          ),
        ],
      );
      await http.runWithClient(() async {
        await tester.pumpWidget(
          ChangeNotifierProvider(
            create: (_) => PaymentProvider(),
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
      }, () => client);
    }

    testWidgets('phiên đang chờ thanh toán: Bước 3/4 · Giá & thanh toán', (
      tester,
    ) async {
      await pumpPaymentScreen(
        tester,
        PaymentSessionResult.fromResponse(
          _mockSessionPayload(phuongThuc: 'MOCK_WALLET', trangThai: 'PENDING'),
        ),
      );

      expect(find.byType(BookingStepIndicator), findsOneWidget);
      expect(find.text('Bước 3/4 · Giá & thanh toán'), findsOneWidget);
      expect(
        find.textContaining('Đơn đặt phòng đang chờ thanh toán'),
        findsOneWidget,
      );
      expect(find.textContaining('#12'), findsNothing);
      expect(find.textContaining('Mã phiên'), findsNothing);

      // Hủy Timer countdown của PaymentScreen trước khi kết thúc test.
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('đã thanh toán: Bước 4/4 · Xác nhận đặt chỗ', (tester) async {
      await pumpPaymentScreen(
        tester,
        PaymentSessionResult.fromResponse(
          _mockSessionPayload(
            phuongThuc: 'MOCK_CARD',
            trangThai: 'PAID',
            bookingStatus: 'confirmed',
            transId: 'MOCKTX-1',
            paidAt: '2026-11-29T03:00:00.000Z',
          ),
        ),
      );

      expect(find.text('Bước 4/4 · Xác nhận đặt chỗ'), findsOneWidget);
      expect(find.text('Đặt phòng thành công'), findsWidgets);
    });
  });

  group('Nhóm 9 – Tải ảnh VietQR qua PaymentProvider → PaymentService', () {
    test(
      'trả về bytes + isSvg theo content-type; lỗi HTTP trả về null',
      () async {
        final client = MockClient((req) async {
          if (req.url.path.endsWith('qr.svg')) {
            return http.Response.bytes(
              utf8.encode('<svg xmlns="http://www.w3.org/2000/svg"></svg>'),
              200,
              headers: {'content-type': 'image/svg+xml'},
            );
          }
          if (req.url.path.endsWith('qr.png')) {
            return http.Response.bytes(
              [137, 80, 78, 71],
              200,
              headers: {'content-type': 'image/png'},
            );
          }
          return http.Response('Upstream error', 503);
        });

        await http.runWithClient(() async {
          final provider = PaymentProvider();
          final svg = await provider.fetchVietQrImage(
            'https://img.vietqr.io/image/qr.svg',
          );
          expect(svg, isNotNull);
          expect(svg!.isSvg, isTrue);

          final png = await provider.fetchVietQrImage(
            'https://img.vietqr.io/image/qr.png',
          );
          expect(png!.isSvg, isFalse);
          expect(png.bytes, [137, 80, 78, 71]);

          expect(
            await provider.fetchVietQrImage('https://img.vietqr.io/image/x'),
            isNull,
          );
          expect(await provider.fetchVietQrImage('not a url'), isNull);
        }, () => client);
      },
    );
  });

  group('Nhóm 10 – Xác nhận đặt chỗ theo dữ liệu backend', () {
    Map<String, dynamic> payloadWith(
      Map<String, dynamic> base,
      Map<String, dynamic> bookingExtra,
    ) {
      final booking =
          ((base['data'] as Map)['item'] as Map)['booking']
              as Map<String, dynamic>;
      booking.addAll(bookingExtra);
      return base;
    }

    const contact = {
      'ten_nguoi_dat': 'Nguyễn Lan',
      'sdt_nguoi_dat': '0909123456',
      'email_nguoi_dat': 'lan@stayly.vn',
      'yeu_cau_dac_biet': 'Cần thêm gối',
    };

    test('PaymentBookingSummary đọc thông tin người đặt backend trả về', () {
      final session = PaymentSessionResult.fromResponse(
        payloadWith(_mockSessionPayload(), contact),
      );
      expect(session.booking.tenNguoiDat, 'Nguyễn Lan');
      expect(session.booking.sdtNguoiDat, '0909123456');
      expect(session.booking.emailNguoiDat, 'lan@stayly.vn');
      expect(session.booking.yeuCauDacBiet, 'Cần thêm gối');

      final noContact = PaymentSessionResult.fromResponse(
        _mockSessionPayload(),
      );
      expect(noContact.booking.tenNguoiDat, isNull);
    });

    Future<void> pumpReceipt(
      WidgetTester tester,
      PaymentSessionResult session,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: PaymentSuccessReceiptView(session: session)),
        ),
      );
    }

    testWidgets(
      'biên lai: trạng thái đọc từ backend + khối thông tin khách hàng',
      (tester) async {
        await pumpReceipt(
          tester,
          PaymentSessionResult.fromResponse(
            payloadWith(
              _mockSessionPayload(
                trangThai: 'PAID',
                bookingStatus: 'checked_in',
                transId: 'MOCKTX-9',
              ),
              contact,
            ),
          ),
        );

        expect(find.text('Đang lưu trú'), findsOneWidget);
        expect(find.text('Đã xác nhận'), findsNothing);
        expect(find.text('Mã đơn đặt phòng'), findsOneWidget);
        expect(find.text('#12'), findsOneWidget);
        expect(find.text('Thông tin khách hàng'), findsOneWidget);
        expect(find.text('Nguyễn Lan'), findsOneWidget);
        expect(find.text('0909123456'), findsOneWidget);
        expect(find.text('lan@stayly.vn'), findsOneWidget);
        expect(find.text('Cần thêm gối'), findsOneWidget);
      },
    );

    testWidgets(
      'biên lai đơn đã hủy (đã thanh toán, hoàn tiền): không ghi "đã được xác nhận"',
      (tester) async {
        await pumpReceipt(
          tester,
          PaymentSessionResult.fromResponse(
            _mockSessionPayload(trangThai: 'PAID', bookingStatus: 'cancelled'),
          ),
        );

        expect(find.text('Đã hủy'), findsOneWidget);
        expect(find.textContaining('đã được xác nhận'), findsNothing);
        expect(find.text('Thông tin khách hàng'), findsNothing);
      },
    );

    testWidgets('biên lai: badge trạng thái đổi màu theo trạng thái đơn', (
      tester,
    ) async {
      const cases = <String, (String, Color)>{
        'confirmed': ('Đã xác nhận', AppColors.success),
        'checked_in': ('Đang lưu trú', AppColors.success),
        'completed': ('Hoàn thành', AppColors.success),
        'cancelled': ('Đã hủy', AppColors.error),
        'expired': ('Hết hạn', AppColors.textSecondary),
        'no_show': ('Không đến', AppColors.textSecondary),
      };
      for (final entry in cases.entries) {
        await pumpReceipt(
          tester,
          PaymentSessionResult.fromResponse(
            _mockSessionPayload(trangThai: 'PAID', bookingStatus: entry.key),
          ),
        );
        final badge = tester.widget<StaylyStatusBadge>(
          find.byType(StaylyStatusBadge),
        );
        expect(badge.label, entry.value.$1, reason: entry.key);
        expect(badge.foregroundColor, entry.value.$2, reason: entry.key);
      }
    });

    testWidgets('biên lai: nút sao chép chép đúng mã đơn và báo đã sao chép', (
      tester,
    ) async {
      String? clipboardText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              clipboardText = (call.arguments as Map)['text']?.toString();
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      await pumpReceipt(
        tester,
        PaymentSessionResult.fromResponse(
          _mockSessionPayload(trangThai: 'PAID', bookingStatus: 'confirmed'),
        ),
      );

      await tester.tap(find.byTooltip('Sao chép mã đơn'));
      await tester.pump();

      expect(clipboardText, '12');
      expect(find.text('Đã sao chép mã đơn đặt phòng'), findsOneWidget);
    });

    testWidgets(
      'PaymentScreen: đơn đã hủy chưa thanh toán không cho thanh toán lại',
      (tester) async {
        final session = PaymentSessionResult.fromResponse(
          _mockSessionPayload(
            trangThai: 'CANCELLED',
            bookingStatus: 'cancelled',
          ),
        );
        final router = GoRouter(
          initialLocation: '/home/bookings/12/payment',
          routes: [
            GoRoute(
              path: '/home/bookings/:bookingId/payment',
              builder: (_, _) =>
                  PaymentScreen(bookingId: 12, initialSession: session),
            ),
          ],
        );
        await tester.pumpWidget(
          ChangeNotifierProvider(
            create: (_) => PaymentProvider(),
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));

        expect(find.text('Đơn đặt phòng đã hủy'), findsOneWidget);
        expect(find.byType(MockPaymentRetryCard), findsNothing);
        expect(find.byType(MockPaymentCard), findsNothing);
        expect(find.text('Đã hết thời gian giữ chỗ'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    test(
      'route booking-confirm thiếu BookingDraft chuyển về trang phòng (không tạo bản nháp giả)',
      () {
        expect(AppRouter.bookingConfirmRedirect(null, '15'), '/home/room/15');
        expect(AppRouter.bookingConfirmRedirect('rác', '15'), '/home/room/15');
        expect(AppRouter.bookingConfirmRedirect(null, 'abc'), '/home');
        expect(AppRouter.bookingConfirmRedirect(_sampleDraft(), '1'), isNull);
      },
    );
  });

  group('P1-2 – khớp Backend về giữ chỗ và câu báo lỗi', () {
    test('đơn pending không có hạn giữ chỗ dùng 15 phút như Backend', () {
      final createdAt = DateTime.now().subtract(const Duration(minutes: 10));
      final booking = BookingModel.fromJson({
        'id': 300,
        'ma_phong': 5,
        'trang_thai': 'pending',
        'createdAt': createdAt.toUtc().toIso8601String(),
        'ThanhToan': const [],
      });
      expect(booking.isPaymentHoldExpired, isFalse);
      expect(
        booking.effectiveHoldExpiresAt!.difference(createdAt.toUtc()),
        const Duration(minutes: 15),
      );
    });

    test('câu báo lỗi thật của Backend được phân loại đúng', () {
      const cases = <String, BookingPaymentErrorKind>{
        'Đơn đặt phòng đã hết hạn giữ chỗ': BookingPaymentErrorKind.expiredHold,
        'Đã hết thời gian giữ chỗ, vui lòng đặt lại':
            BookingPaymentErrorKind.expiredHold,
        'Phiên thanh toán đã hết hạn': BookingPaymentErrorKind.expiredHold,
        'Đơn đặt phòng không còn ở trạng thái chờ thanh toán':
            BookingPaymentErrorKind.expiredHold,
        'Đơn đặt phòng đã bị hủy, không thể thanh toán':
            BookingPaymentErrorKind.expiredHold,
        'Phiên thanh toán đã hết hạn. Vui lòng thử thanh toán lại.':
            BookingPaymentErrorKind.other,
        'Phòng đã được đặt trong khoảng thời gian này':
            BookingPaymentErrorKind.roomUnavailable,
        'Phòng hiện không còn khả dụng để thanh toán':
            BookingPaymentErrorKind.roomUnavailable,
        'Hạng phòng "Deluxe" đã hết phòng trong khoảng thời gian này':
            BookingPaymentErrorKind.roomUnavailable,
        'Hạng phòng "Deluxe" đang có khách khác giữ chỗ chờ thanh toán trong khoảng thời gian này. Vui lòng thử lại sau ít phút hoặc chọn hạng phòng khác.':
            BookingPaymentErrorKind.roomUnavailable,
      };
      cases.forEach((message, kind) {
        expect(
          classifyBookingPaymentError(message, statusCode: 400),
          kind,
          reason: message,
        );
      });
    });
  });
}
