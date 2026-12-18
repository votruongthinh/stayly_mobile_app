import 'dart:async';

import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/models/voucher/voucher_model.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/providers/payment/payment_provider.dart';
import 'package:app_stayly/providers/voucher/voucher_provider.dart';
import 'package:app_stayly/screens/booking/booking_confirmation_screen.dart';
import 'package:app_stayly/services/booking_service.dart';
import 'package:app_stayly/services/voucher_service.dart';
import 'package:app_stayly/widgets/booking/booking_customer_step.dart';
import 'package:app_stayly/widgets/booking/booking_info_step.dart';
import 'package:app_stayly/widgets/booking/booking_price_payment_step.dart';
import 'package:app_stayly/widgets/booking/booking_stay_step.dart';
import 'package:app_stayly/widgets/booking/booking_step_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

BookingDraft _draft({
  String? guestPhone,
  DateTime? checkIn,
  DateTime? checkOut,
}) => BookingDraft(
  roomId: 501,
  roomName: 'Stayly Riverside Hotel',
  roomAddress: 'Quận 1, TP. Hồ Chí Minh',
  hostName: 'Lan Host',
  roomTypeId: 21,
  roomTypeName: 'Superior Twin',
  roomQuantity: 2,
  checkIn: checkIn ?? DateTime(2026, 12, 20, 14, 0),
  checkOut: checkOut ?? DateTime(2026, 12, 22, 12, 0),
  guestCount: 3,
  adultsCount: 3,
  nightlyPrice: 1200000,
  guestPhone: guestPhone,
);

Future<void> _pump(WidgetTester tester, BookingDraft draft) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<PaymentProvider>(
      create: (_) => PaymentProvider(),
      child: MaterialApp(home: BookingConfirmationScreen(draft: draft)),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _next(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Tiếp tục'));
  await tester.pumpAndSettle();
}

class _FakePreviewVoucherService extends VoucherService {
  bool fail = false;

  @override
  Future<List<VoucherModel>> getPublicVouchers() async => const [];

  @override
  Future<List<UserVoucherModel>> getMyWallet({String? status}) async =>
      const [];

  @override
  Future<DiscountPreviewModel> previewBookingDiscount(
    BookingDraft draft, {
    String? voucherCode,
    int? voucherKhachHangId,
  }) async => fail
      ? throw Exception('network')
      : DiscountPreviewModel.fromJson({
          'so_dem': 2,
          'gia_don_vi': 1200000,
          'tien_phong': 4800000,
          'phu_thu_tre_em': 0,
          'phu_thu_thu_cung': 0,
          'tam_tinh': 4800000,
          'tien_giam_vip': 0,
          'tien_giam_voucher': 0,
          'tong_giam_gia': 0,
          'tong_tien': 4750000,
          'voucher_applied': false,
        });
}

/// VoucherService giả cho M4: mỗi lần báo giá trả về một Completer để test tự quyết thứ tự phản hồi.
class _ControlledPreviewVoucherService extends VoucherService {
  final calls = <Completer<DiscountPreviewModel>>[];

  @override
  Future<List<VoucherModel>> getPublicVouchers() async => const [];

  @override
  Future<List<UserVoucherModel>> getMyWallet({String? status}) async =>
      const [];

  @override
  Future<DiscountPreviewModel> previewBookingDiscount(
    BookingDraft draft, {
    String? voucherCode,
    int? voucherKhachHangId,
  }) {
    final call = Completer<DiscountPreviewModel>();
    calls.add(call);
    return call.future;
  }
}

DiscountPreviewModel _previewTotal(num total) => DiscountPreviewModel.fromJson({
  'so_dem': 2,
  'gia_don_vi': 1200000,
  'tien_phong': 4800000,
  'tam_tinh': 4800000,
  'tong_tien': total,
  'voucher_applied': false,
});

class _FakeAvailabilityService extends BookingService {
  _FakeAvailabilityService(this.ranges);

  List<BookingUnavailableRange> ranges;

  @override
  Future<RoomAvailabilityResult> getRoomAvailabilityDetail(
    int roomId, {
    int? loaiPhongId,
    DateTime? checkIn,
    DateTime? checkOut,
  }) async => RoomAvailabilityResult(unavailableRanges: ranges);
}

void main() {
  group('Nhóm 6 – Luồng đặt phòng nhiều bước', () {
    testWidgets('bắt đầu ở Bước 1/5 (Khách hàng); chưa có nút thanh toán', (
      tester,
    ) async {
      await _pump(tester, _draft(guestPhone: '0909123456'));

      expect(find.byType(BookingStepIndicator), findsOneWidget);
      expect(find.text('Bước 1/4 · Thông tin khách hàng'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('booking_guest_phone_field')),
        findsOneWidget,
      );
      expect(find.text('Tiếp tục thanh toán'), findsNothing);
      expect(find.text('Phương thức thanh toán'), findsNothing);
    });

    testWidgets('SĐT trống: không sang bước 2, hiện lỗi bắt buộc', (
      tester,
    ) async {
      await _pump(tester, _draft());

      await _next(tester);

      expect(find.text('Vui lòng nhập số điện thoại liên hệ'), findsOneWidget);
      expect(find.text('Bước 1/4 · Thông tin khách hàng'), findsOneWidget);
    });

    testWidgets('đi qua 3 bước form và quay lại vẫn giữ dữ liệu đã nhập', (
      tester,
    ) async {
      await _pump(tester, _draft());

      await tester.enterText(
        find.byKey(const ValueKey('booking_guest_phone_field')),
        '0912345678',
      );
      await _next(tester);

      expect(find.text('Bước 2/4 · Phòng & lịch lưu trú'), findsOneWidget);
      expect(find.text('Stayly Riverside Hotel'), findsOneWidget);
      expect(find.textContaining('Superior Twin'), findsOneWidget);
      expect(find.text('Chuyến đi của bạn'), findsOneWidget);
      expect(find.text('2 đêm'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('booking_special_request_field')),
        'Cần thêm gối',
      );
      await _next(tester);

      expect(find.text('Bước 3/4 · Giá & thanh toán'), findsOneWidget);
      expect(find.text('Phương thức thanh toán'), findsOneWidget);
      expect(find.text('Tiếp tục thanh toán'), findsOneWidget);

      for (var i = 0; i < 2; i++) {
        await tester.tap(find.widgetWithText(OutlinedButton, 'Quay lại'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Bước 1/4 · Thông tin khách hàng'), findsOneWidget);
      expect(find.text('0912345678'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Quay lại'), findsOneWidget);

      await _next(tester);
      expect(find.text('Cần thêm gối'), findsOneWidget);
    });

    testWidgets('nút Back hệ thống ở bước 2 lùi về bước 1 thay vì thoát màn', (
      tester,
    ) async {
      await _pump(tester, _draft(guestPhone: '0909123456'));
      await _next(tester);
      expect(find.text('Bước 2/4 · Phòng & lịch lưu trú'), findsOneWidget);

      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      await navigator.maybePop();
      await tester.pumpAndSettle();

      expect(find.text('Bước 1/4 · Thông tin khách hàng'), findsOneWidget);
      expect(find.byType(BookingConfirmationScreen), findsOneWidget);
    });

    testWidgets(
      'lưu trú dưới 1 đêm: chặn ở bước 2, không sang bước thanh toán',
      (tester) async {
        await _pump(
          tester,
          _draft(
            guestPhone: '0909123456',
            checkIn: DateTime(2026, 12, 20, 14, 0),
            checkOut: DateTime(2026, 12, 20, 18, 0),
          ),
        );
        await _next(tester);
        await _next(tester);

        expect(find.text('Bước 2/4 · Phòng & lịch lưu trú'), findsOneWidget);
        expect(
          find.text('Ngày trả phòng phải sau ngày nhận phòng ít nhất 1 đêm.'),
          findsWidgets,
        );
        expect(find.text('Phương thức thanh toán'), findsNothing);
      },
    );

    testWidgets('màn hình 320px: không tràn ở cả 3 bước form', (tester) async {
      tester.view.physicalSize = const Size(960, 1920);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await _pump(tester, _draft(guestPhone: '0909123456'));
      for (var i = 0; i < 2; i++) {
        expect(tester.takeException(), isNull);
        await _next(tester);
      }
      expect(find.text('Bước 3/4 · Giá & thanh toán'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Nhóm 7 – BookingInfoStep (đầu Bước 2)', () {
    Future<void> pumpInfo(
      WidgetTester tester,
      BookingDraft draft, {
      RoomTypeModel? roomType,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BookingInfoStep(draft: draft, roomType: roomType),
            ),
          ),
        ),
      );
    }

    testWidgets(
      'khách sạn: chỗ nghỉ, địa chỉ, chủ nhà, hạng phòng × số phòng trong cùng một thẻ',
      (tester) async {
        await pumpInfo(tester, _draft(guestPhone: '0909123456'));

        expect(find.text('Stayly Riverside Hotel'), findsOneWidget);
        expect(find.text('Quận 1, TP. Hồ Chí Minh'), findsOneWidget);
        expect(find.text('Chủ nhà: Lan Host'), findsOneWidget);
        expect(find.text('Hạng phòng'), findsOneWidget);
        expect(find.text('Superior Twin • 2 phòng'), findsOneWidget);
        expect(find.text('Thành phần khách'), findsNothing);
        expect(find.text('Chỉnh sửa'), findsNothing);
      },
    );

    testWidgets(
      'khách sạn có dữ liệu hạng phòng: hiện ảnh, thông số, tiện ích và giá × số phòng như thẻ lúc chọn',
      (tester) async {
        const roomType = RoomTypeModel(
          id: 21,
          maPhong: 501,
          tenLoaiPhong: 'Superior Twin',
          dienTich: 25,
          loaiGiuong: 'giường đôi',
          soKhachToiDa: 2,
          giaTien: 1200000,
          coBuaSang: true,
          coBanCong: true,
        );
        await pumpInfo(
          tester,
          _draft(guestPhone: '0909123456'),
          roomType: roomType,
        );

        expect(find.text('Superior Twin'), findsOneWidget);
        expect(find.text('2 khách · 1 giường đôi · 25 m²'), findsOneWidget);
        expect(find.text('Bữa sáng'), findsOneWidget);
        expect(find.text('Ban công'), findsOneWidget);
        expect(
          find.text('${formatVnd(1200000)}/đêm × 2 phòng'),
          findsOneWidget,
        );
        expect(find.text('Superior Twin • 2 phòng'), findsNothing);
      },
    );

    testWidgets(
      'homestay: không có dòng hạng phòng; thiếu địa chỉ dùng "Việt Nam"',
      (tester) async {
        final homestay = BookingDraft(
          roomId: 502,
          roomName: 'Homestay Đà Lạt',
          checkIn: DateTime(2026, 12, 20, 14, 0),
          checkOut: DateTime(2026, 12, 21, 12, 0),
          guestCount: 2,
          nightlyPrice: 650000,
        );
        await pumpInfo(tester, homestay);

        expect(find.text('Hạng phòng'), findsNothing);
        expect(find.text('Việt Nam'), findsOneWidget);
        expect(find.textContaining('Chủ nhà'), findsNothing);
      },
    );
  });

  group('Nhóm 8 – BookingStayStep (cuối Bước 2)', () {
    Future<void> pumpStay(
      WidgetTester tester,
      BookingDraft draft,
      TextEditingController controller,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BookingStayStep(
                draft: draft,
                specialRequestController: controller,
                enabled: true,
                onEdit: () {},
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('ngày giờ nhận/trả, số đêm, khách và yêu cầu đặc biệt', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'Nhận phòng sớm');
      addTearDown(controller.dispose);
      final draft = _draft(guestPhone: '0909123456');
      await pumpStay(tester, draft, controller);

      final checkIn = draft.checkIn.toLocal();
      final checkOut = draft.checkOut.toLocal();
      expect(find.text('Nhận phòng'), findsOneWidget);
      expect(find.text(formatViDate(checkIn)), findsOneWidget);
      expect(find.text('Từ ${formatViTime(checkIn)}'), findsOneWidget);
      expect(find.text('Trả phòng'), findsOneWidget);
      expect(find.text(formatViDate(checkOut)), findsOneWidget);
      expect(find.text('Trước ${formatViTime(checkOut)}'), findsOneWidget);
      expect(find.text('Không bắt buộc'), findsOneWidget);
      expect(find.text('2 đêm'), findsOneWidget);
      expect(find.text('Thành phần khách'), findsOneWidget);
      expect(find.text('Nhận phòng sớm'), findsOneWidget);
      expect(
        find.text('Ngày trả phòng phải sau ngày nhận phòng ít nhất 1 đêm.'),
        findsNothing,
      );

      final field = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const ValueKey('booking_special_request_field')),
          matching: find.byType(TextField),
        ),
      );
      expect(field.maxLength, 500);
    });

    testWidgets('dưới 1 đêm: hiện cảnh báo ngay trong thẻ lưu trú', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpStay(
        tester,
        _draft(
          checkIn: DateTime(2026, 12, 20, 14, 0),
          checkOut: DateTime(2026, 12, 20, 18, 0),
        ),
        controller,
      );

      expect(
        find.text('Ngày trả phòng phải sau ngày nhận phòng ít nhất 1 đêm.'),
        findsOneWidget,
      );
    });
  });

  group('Nhóm 9 – BookingPricePaymentStep (Bước 4)', () {
    Future<PaymentProvider> pumpPrice(
      WidgetTester tester, {
      VoucherProvider? voucherProvider,
    }) async {
      final paymentProvider = PaymentProvider();
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final draft = _draft(guestPhone: '0909123456');
      if (voucherProvider != null) {
        await voucherProvider.fetchDiscountPreview(draft);
      }
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<PaymentProvider>.value(
              value: paymentProvider,
            ),
            if (voucherProvider != null)
              ChangeNotifierProvider<VoucherProvider>.value(
                value: voucherProvider,
              ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: BookingPricePaymentStep(
                  draft: draft,
                  voucherCodeController: controller,
                  onApplyVoucher: () {},
                  onClearVoucher: () {},
                  onOpenWallet: () {},
                  onBackToRoom: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return paymentProvider;
    }

    testWidgets(
      'chưa có giá từ server: hiện tổng ước tính kèm nhãn "Tạm tính"',
      (tester) async {
        final paymentProvider = await pumpPrice(tester);

        expect(find.text('Tổng tiền tạm tính'), findsOneWidget);
        expect(find.text(formatVnd(4800000)), findsWidgets);
        expect(find.textContaining('Phụ thu'), findsNothing);
        expect(
          find.text('Tạm tính – tổng chính xác hiển thị ở bước thanh toán.'),
          findsOneWidget,
        );
        expect(find.text('Chính sách hủy & hoàn tiền'), findsOneWidget);

        expect(find.text('Thẻ thanh toán'), findsNothing);
        expect(find.text('VNPay'), findsNothing);
        await tester.ensureVisible(find.text('Chuyển khoản ngân hàng'));
        await tester.tap(find.text('Chuyển khoản ngân hàng'));
        await tester.pump();
        expect(paymentProvider.selectedMethod, 'MOCK_BANK');
      },
    );

    testWidgets(
      'có báo giá từ server (/vouchers/preview): dùng tổng server, không gắn nhãn "Tạm tính"',
      (tester) async {
        await pumpPrice(
          tester,
          voucherProvider: VoucherProvider(
            voucherService: _FakePreviewVoucherService(),
          ),
        );

        expect(find.text(formatVnd(4750000)), findsOneWidget);
        expect(
          find.text('Tạm tính – tổng chính xác hiển thị ở bước thanh toán.'),
          findsNothing,
        );
        expect(find.text('Ưu đãi VIP & Mã giảm giá'), findsOneWidget);
      },
    );
  });

  group('Review Gói A – kiểm tra liên hệ dùng chung & báo giá cũ', () {
    test(
      'validateBookingPhone / validateBookingEmail dùng chung cho form và lúc thanh toán',
      () {
        expect(validateBookingPhone(''), 'Vui lòng nhập số điện thoại liên hệ');
        expect(
          validateBookingPhone('12345'),
          'Số điện thoại không đúng định dạng Việt Nam',
        );
        expect(validateBookingPhone('0909123456'), isNull);
        expect(validateBookingEmail(''), isNull);
        expect(
          validateBookingEmail('khong-hop-le'),
          'Email không đúng định dạng',
        );
        expect(validateBookingEmail('khach@stayly.vn'), isNull);
      },
    );

    testWidgets(
      'mở màn xác nhận đơn mới: xóa báo giá của đơn trước; lỗi lấy giá thì hiện "Tạm tính", không dùng tổng/voucher cũ',
      (tester) async {
        final service = _FakePreviewVoucherService();
        final voucherProvider = VoucherProvider(voucherService: service);
        await voucherProvider.fetchDiscountPreview(_draft());
        expect(voucherProvider.preview, isNotNull);
        service.fail = true;

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<PaymentProvider>(
                create: (_) => PaymentProvider(),
              ),
              ChangeNotifierProvider<VoucherProvider>.value(
                value: voucherProvider,
              ),
            ],
            child: MaterialApp(
              home: BookingConfirmationScreen(
                draft: _draft(guestPhone: '0909123456'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(voucherProvider.preview, isNull);
        for (var i = 0; i < 2; i++) {
          await _next(tester);
        }
        expect(find.text(formatVnd(4750000)), findsNothing);
        expect(
          find.text('Tạm tính – tổng chính xác hiển thị ở bước thanh toán.'),
          findsOneWidget,
        );
      },
    );
  });

  group('Giữ chỗ – báo trùng lịch ngay từ bước nhập thông tin', () {
    BookingDraft homestayDraft() => BookingDraft(
      roomId: 502,
      roomName: 'Homestay Đà Lạt',
      checkIn: DateTime(2026, 12, 20, 14, 0),
      checkOut: DateTime(2026, 12, 22, 12, 0),
      guestCount: 2,
      nightlyPrice: 650000,
      guestPhone: '0909123456',
    );

    BookingUnavailableRange holdOn21st(DateTime expiresAt) =>
        BookingUnavailableRange(
          checkIn: DateTime(2026, 12, 21, 14, 0),
          checkOut: DateTime(2026, 12, 23, 12, 0),
          blockType: BookingAvailabilityBlockType.holding,
          holdExpiresAt: expiresAt,
        );

    Future<BookingProvider> providerWith(
      List<BookingUnavailableRange> ranges,
    ) async {
      final provider = BookingProvider(
        bookingService: _FakeAvailabilityService(ranges),
      );
      await provider.fetchRoomAvailability(502, forceRefresh: true);
      return provider;
    }

    test(
      'đêm bị người khác giữ chỗ: trạng thái "holding" kèm giờ hết hạn, đêm trống vẫn là "available"',
      () async {
        final expiresAt = DateTime.now().add(const Duration(minutes: 4));
        final provider = await providerWith([holdOn21st(expiresAt)]);

        final result = provider.draftAvailability(homestayDraft());

        expect(result.status, StayNightStatus.holding);
        expect(result.holdUntil, expiresAt);
        expect(result.nights.map((n) => n.status).toList(), [
          StayNightStatus.available,
          StayNightStatus.holding,
        ]);
      },
    );

    test(
      'giữ chỗ đã hết hạn thì không còn chặn; đã có khách đặt thì là "booked"',
      () async {
        final expired = await providerWith([
          holdOn21st(DateTime.now().subtract(const Duration(minutes: 1))),
        ]);
        expect(
          expired.draftAvailability(homestayDraft()).status,
          StayNightStatus.available,
        );

        final booked = await providerWith([
          BookingUnavailableRange(
            checkIn: DateTime(2026, 12, 19, 14, 0),
            checkOut: DateTime(2026, 12, 21, 12, 0),
          ),
        ]);
        final result = booked.draftAvailability(homestayDraft());
        expect(result.status, StayNightStatus.booked);
        expect(result.nights.first.status, StayNightStatus.booked);
      },
    );

    Future<void> pumpWithBooking(
      WidgetTester tester,
      BookingProvider bookingProvider,
    ) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<PaymentProvider>(
              create: (_) => PaymentProvider(),
            ),
            ChangeNotifierProvider<BookingProvider>.value(
              value: bookingProvider,
            ),
          ],
          child: MaterialApp(
            home: BookingConfirmationScreen(draft: homestayDraft()),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'Bước 1: hiện thẻ "đang giữ chỗ" có chú thích màu và khóa nút Tiếp tục',
      (tester) async {
        final provider = await providerWith([
          holdOn21st(DateTime.now().add(const Duration(minutes: 4))),
        ]);
        await pumpWithBooking(tester, provider);

        expect(find.text('Bước 1/4 · Thông tin khách hàng'), findsOneWidget);
        expect(find.text('Có khách khác đang giữ chỗ'), findsOneWidget);
        expect(find.text('Còn trống'), findsOneWidget);
        expect(find.text('Đang giữ chỗ'), findsOneWidget);
        expect(find.text('Đã đặt'), findsOneWidget);
        expect(find.text('Chọn ngày khác'), findsOneWidget);
        final next = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Tiếp tục'),
        );
        expect(next.onPressed, isNull);
      },
    );

    testWidgets('lịch trống: thẻ báo "đang trống" và vẫn sang bước 2 được', (
      tester,
    ) async {
      final provider = await providerWith(const []);
      await pumpWithBooking(tester, provider);

      expect(find.text('Còn trống'), findsOneWidget);
      expect(find.bySemanticsLabel('Ngày bạn chọn còn trống'), findsOneWidget);
      expect(find.text('Còn trống · 20/12 – 22/12 · 2 đêm'), findsNothing);
      expect(find.text('Đang giữ chỗ'), findsNothing);
      expect(find.textContaining('kiểm tra lại liên tục'), findsNothing);
      await _next(tester);
      expect(find.text('Bước 2/4 · Phòng & lịch lưu trú'), findsOneWidget);
    });

    testWidgets(
      'M3 – Bước 4: "đang giữ chỗ" (có thể là đơn của chính khách khi mạng chậm) không khóa "Tiếp tục thanh toán"; "đã đặt" thì khóa',
      (tester) async {
        final service = _FakeAvailabilityService(const []);
        final provider = BookingProvider(bookingService: service);
        await provider.fetchRoomAvailability(502, forceRefresh: true);
        await pumpWithBooking(tester, provider);
        for (var i = 0; i < 2; i++) {
          await _next(tester);
        }
        expect(find.text('Bước 3/4 · Giá & thanh toán'), findsOneWidget);

        FilledButton payButton() => tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Tiếp tục thanh toán'),
        );

        service.ranges = [
          holdOn21st(DateTime.now().add(const Duration(minutes: 4))),
        ];
        await provider.fetchRoomAvailability(502, forceRefresh: true);
        await tester.pumpAndSettle();
        expect(find.text('Có khách khác đang giữ chỗ'), findsOneWidget);
        expect(payButton().onPressed, isNotNull);

        service.ranges = [
          BookingUnavailableRange(
            checkIn: DateTime(2026, 12, 21, 14, 0),
            checkOut: DateTime(2026, 12, 23, 12, 0),
          ),
        ];
        await provider.fetchRoomAvailability(502, forceRefresh: true);
        await tester.pumpAndSettle();
        expect(find.text('Ngày bạn chọn đã có khách đặt'), findsOneWidget);
        expect(payButton().onPressed, isNull);
      },
    );
  });

  group('M4 – báo giá voucher không dùng kết quả cũ', () {
    test(
      '2 báo giá chồng nhau: kết quả về muộn của lần cũ không ghi đè lần mới',
      () async {
        final service = _ControlledPreviewVoucherService();
        final provider = VoucherProvider(voucherService: service);

        final older = provider.fetchDiscountPreview(_draft(), voucherCode: 'A');
        final newer = provider.fetchDiscountPreview(_draft());
        service.calls[1].complete(_previewTotal(4800000));
        await newer;
        service.calls[0].complete(_previewTotal(4000000));
        await older;

        expect(provider.preview?.tongTien, 4800000);
        expect(provider.isLoadingPreview, isFalse);
      },
    );

    test(
      'lần cũ xong trước khi lần mới về: vẫn đang tải, chưa nhận giá cũ',
      () async {
        final service = _ControlledPreviewVoucherService();
        final provider = VoucherProvider(voucherService: service);

        final older = provider.fetchDiscountPreview(_draft(), voucherCode: 'A');
        provider.fetchDiscountPreview(_draft());
        service.calls[0].complete(_previewTotal(4000000));
        await older;

        expect(provider.isLoadingPreview, isTrue);
        expect(provider.preview, isNull);
      },
    );

    test(
      'báo giá lỗi: xóa báo giá cũ để checkout không gửi voucher cũ',
      () async {
        final service = _ControlledPreviewVoucherService();
        final provider = VoucherProvider(voucherService: service);
        final first = provider.fetchDiscountPreview(_draft(), voucherCode: 'A');
        service.calls[0].complete(_previewTotal(4000000));
        await first;
        expect(provider.preview, isNotNull);

        final second = provider.fetchDiscountPreview(_draft());
        service.calls[1].completeError(Exception('network'));
        await second;

        expect(provider.preview, isNull);
      },
    );

    testWidgets('Bước 4: báo giá đang tải thì khóa "Tiếp tục thanh toán"', (
      tester,
    ) async {
      final service = _ControlledPreviewVoucherService();
      final voucherProvider = VoucherProvider(voucherService: service);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<PaymentProvider>(
              create: (_) => PaymentProvider(),
            ),
            ChangeNotifierProvider<VoucherProvider>.value(
              value: voucherProvider,
            ),
          ],
          child: MaterialApp(
            home: BookingConfirmationScreen(
              draft: _draft(guestPhone: '0909123456'),
            ),
          ),
        ),
      );
      await tester.pump();
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.widgetWithText(FilledButton, 'Tiếp tục'));
        await tester.pump();
      }
      expect(find.text('Bước 3/4 · Giá & thanh toán'), findsOneWidget);
      expect(voucherProvider.isLoadingPreview, isTrue);

      FilledButton payButton() => tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Tiếp tục thanh toán'),
      );
      expect(payButton().onPressed, isNull);

      service.calls.last.complete(_previewTotal(4750000));
      await tester.pumpAndSettle();
      expect(payButton().onPressed, isNotNull);
    });
  });

  group('Nhóm 6 – BookingStepIndicator', () {
    testWidgets('hiển thị bước hiện tại và nhãn trợ năng "Bước X trên 4"', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: BookingStepIndicator(
              currentStep: 4,
              trailing: Text('Còn trống'),
            ),
          ),
        ),
      );

      expect(find.text('Bước 4/4 · Xác nhận đặt chỗ'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Bước 4 trên 4')), findsOneWidget);
      expect(find.text('Còn trống'), findsOneWidget);
    });
  });
}
