import 'dart:async';
import 'dart:convert';

import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/providers/comment/comment_provider.dart';
import 'package:app_stayly/providers/favorite/favorite_provider.dart';
import 'package:app_stayly/providers/room/room_provider.dart';
import 'package:app_stayly/screens/room/room_detail_screen.dart';
import 'package:app_stayly/widgets/booking/cancellation_policy_card.dart';
import 'package:app_stayly/widgets/comment/review_card.dart';
import 'package:app_stayly/widgets/comment/room_comment_section.dart';
import 'package:app_stayly/widgets/room/room_booking_section.dart';
import 'package:app_stayly/widgets/room/room_guest_selector.dart';
import 'package:app_stayly/widgets/room/room_info_section.dart';
import 'package:app_stayly/widgets/room/room_policy_section.dart';
import 'package:app_stayly/widgets/room/room_price_breakdown.dart';
import 'package:app_stayly/widgets/room/room_type_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

http.Response _okUtf8(Object data) => http.Response.bytes(
  utf8.encode(
    jsonEncode({'status': 'success', 'statusCode': 200, 'data': data}),
  ),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> _hotelJson() => {
  'id': 501,
  'ten_phong': 'Stayly Riverside Hotel',
  'khach': 4,
  'mo_ta': 'Khách sạn bên sông, gần trung tâm.',
  'gia_tien': 900000,
  'vi_tri_Id': 1,
  'host_id': 9,
  'loai_hinh_id': 4,
  'trang_thai': 'approved',
  'createdAt': '2026-01-01T00:00:00.000Z',
  'updatedAt': '2026-01-01T00:00:00.000Z',
  'LoaiHinhKinhDoanh': {
    'id': 4,
    'ten_loai': 'Khách sạn',
    'ho_tro_loai_phong': true,
  },
  'LoaiPhong': [
    {
      'id': 21,
      'ma_phong': 501,
      'ten_loai_phong': 'Superior Twin',
      'so_khach_toi_da': 2,
      'so_luong_phong': 4,
      'gia_tien': 1200000,
      'trang_thai': 'ACTIVE',
      'thu_tu': 1,
    },
  ],
};

Map<String, dynamic> _homestayJson() => {
  'id': 502,
  'ten_phong': 'Homestay Đà Lạt',
  'khach': 3,
  'gia_tien': 650000,
  'vi_tri_Id': 1,
  'host_id': 9,
  'loai_hinh_id': 1,
  'trang_thai': 'approved',
  'createdAt': '2026-01-01T00:00:00.000Z',
  'updatedAt': '2026-01-01T00:00:00.000Z',
};

Future<void> _pumpRoomDetail(
  WidgetTester tester, {
  required int roomId,
  required Map<String, dynamic> roomJson,
}) async {
  final client = MockClient((req) async {
    if (req.url.path.endsWith('/room/$roomId/availability')) {
      return _okUtf8({'unavailableRanges': const [], 'isHotel': false});
    }
    if (req.url.path.endsWith('/room/$roomId')) {
      return _okUtf8({'item': roomJson});
    }
    if (req.url.path.contains('/comment')) {
      return _okUtf8({'comment': const []});
    }
    return http.Response('Not found', 404);
  });

  await http.runWithClient(() async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: AuthProvider()),
          ChangeNotifierProvider<RoomProvider>.value(value: RoomProvider()),
          ChangeNotifierProvider<CommentProvider>.value(
            value: CommentProvider(),
          ),
          ChangeNotifierProvider<BookingProvider>.value(
            value: BookingProvider(),
          ),
          ChangeNotifierProvider<FavoriteProvider>.value(
            value: FavoriteProvider(),
          ),
        ],
        child: MaterialApp(home: RoomDetailScreen(roomId: roomId)),
      ),
    );
    await tester.pumpAndSettle();
  }, () => client);
}

RoomModel _hotel({bool withRoomTypes = true}) => RoomModel.fromJson({
  'id': 501,
  'ten_phong': 'Stayly Riverside Hotel',
  'khach': 4,
  'gia_tien': 900000,
  'vi_tri_id': 1,
  'host_id': 9,
  'loai_hinh_id': 4,
  'trang_thai': 'approved',
  'LoaiHinhKinhDoanh': {
    'id': 4,
    'ten_loai': 'Khách sạn',
    'ho_tro_loai_phong': true,
  },
  'LoaiPhong': withRoomTypes
      ? [
          {
            'id': 21,
            'ma_phong': 501,
            'ten_loai_phong': 'Superior Twin',
            'so_khach_toi_da': 2,
            'so_luong_phong': 4,
            'gia_tien': 1200000,
            'trang_thai': 'ACTIVE',
            'thu_tu': 1,
          },
        ]
      : [],
});

RoomModel _homestay() => RoomModel.fromJson({
  'id': 502,
  'ten_phong': 'Homestay Đà Lạt',
  'khach': 3,
  'gia_tien': 650000,
  'vi_tri_id': 1,
  'host_id': 9,
  'loai_hinh_id': 1,
  'trang_thai': 'approved',
  'LoaiHinhKinhDoanh': {
    'id': 1,
    'ten_loai': 'Homestay',
    'ho_tro_loai_phong': false,
  },
});

void main() {
  group(
    'Nhóm 1 – formatRoomNightlyPriceLabel (dùng chung cho thanh đặt phòng và section)',
    () {
      test('khách sạn chưa chọn hạng phòng hiển thị tiền tố "Từ"', () {
        final hotel = _hotel();
        expect(
          formatRoomNightlyPriceLabel(hotel, 1200000, selectedRoomType: null),
          'Từ ${formatVnd(1200000)}',
        );
      });

      test('khách sạn đã chọn hạng phòng hiển thị giá không tiền tố', () {
        final hotel = _hotel();
        expect(
          formatRoomNightlyPriceLabel(
            hotel,
            1200000,
            selectedRoomType: hotel.activeLoaiPhongs.first,
          ),
          formatVnd(1200000),
        );
      });

      test(
        'khách sạn không còn hạng phòng mở bán và homestay không có tiền tố',
        () {
          expect(
            formatRoomNightlyPriceLabel(_hotel(withRoomTypes: false), 900000),
            formatVnd(900000),
          );
          expect(
            formatRoomNightlyPriceLabel(_homestay(), 650000),
            formatVnd(650000),
          );
        },
      );
    },
  );

  group('Nhóm 1 – RoomBookingSection nằm ở file riêng', () {
    testWidgets(
      'render từ room_booking_section.dart với giá "Từ" của khách sạn',
      (tester) async {
        final hotel = _hotel();
        final provider = BookingProvider();

        await tester.pumpWidget(
          ChangeNotifierProvider<BookingProvider>.value(
            value: provider,
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: RoomBookingSection(room: hotel),
                ),
              ),
            ),
          ),
        );

        expect(
          find.textContaining('Từ ${formatVnd(900000)}', findRichText: true),
          findsWidgets,
        );
        expect(find.text('Superior Twin'), findsWidgets);
      },
    );
  });

  group('Nhóm 2 – Thông tin khách sạn tách khỏi khu chọn đặt phòng', () {
    testWidgets(
      'khách sạn: "Chọn hạng phòng" là section riêng nằm sau phần giới thiệu',
      (tester) async {
        await _pumpRoomDetail(tester, roomId: 501, roomJson: _hotelJson());

        expect(find.text('Giới thiệu về chỗ ở này'), findsOneWidget);
        expect(find.text('Chọn hạng phòng'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('Chọn hạng phòng')).dy,
          greaterThan(
            tester.getTopLeft(find.text('Giới thiệu về chỗ ở này')).dy,
          ),
        );
        expect(
          find.descendant(
            of: find.byType(RoomInfoSection),
            matching: find.byType(RoomBookingSection),
          ),
          findsNothing,
        );
        expect(find.byType(RoomBookingSection), findsOneWidget);
        expect(find.textContaining('Chọn hạng phòng ('), findsNothing);
        expect(find.text('1 hạng phòng đang mở bán'), findsOneWidget);
      },
    );

    testWidgets(
      'homestay thiếu mô tả/chủ nhà/tọa độ: hiển thị "Chọn ngày & khách", không crash',
      (tester) async {
        await _pumpRoomDetail(tester, roomId: 502, roomJson: _homestayJson());

        expect(tester.takeException(), isNull);
        expect(find.text('Chọn ngày & khách'), findsOneWidget);
        expect(find.text('Chọn hạng phòng'), findsNothing);
        expect(find.byType(RoomBookingSection), findsOneWidget);
      },
    );
  });

  group('Nhóm 3 – RoomTypeCard (hạng phòng)', () {
    RoomTypeModel roomType({String? moTa}) => RoomTypeModel.fromJson({
      'id': 31,
      'ma_phong': 501,
      'ten_loai_phong': 'Deluxe River View',
      'mo_ta': moTa,
      'dien_tich': 35,
      'loai_giuong': 'giường King',
      'so_giuong': 1,
      'so_khach_toi_da': 2,
      'so_luong_phong': 4,
      'gia_tien': 1500000,
      'huong_nhin': 'Hướng sông',
      'trang_thai': 'ACTIVE',
      'thu_tu': 1,
    });

    RoomTypeAvailabilityModel availability({required int remaining}) =>
        RoomTypeAvailabilityModel.fromJson({
          'loai_phong_id': 31,
          'so_luong_phong': 4,
          'remaining_rooms': remaining,
          'has_date_range': true,
        });

    Future<int> pumpCard(
      WidgetTester tester, {
      required RoomTypeModel type,
      RoomTypeAvailabilityModel? avail,
    }) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: RoomTypeCard(
                roomType: type,
                availability: avail,
                isSelected: false,
                onTap: () => taps++,
              ),
            ),
          ),
        ),
      );
      return taps;
    }

    testWidgets('hiển thị mô tả ngắn của hạng phòng, không có "Xem thêm"', (
      tester,
    ) async {
      await pumpCard(tester, type: roomType(moTa: 'Phòng có cửa sổ lớn.'));
      expect(find.text('Phòng có cửa sổ lớn.'), findsOneWidget);
      expect(find.text('Xem thêm'), findsNothing);
      expect(find.text('Deluxe River View'), findsOneWidget);
    });

    testWidgets(
      'mô tả dài: "Xem thêm" mở rộng tại chỗ và không đổi hạng phòng đang chọn',
      (tester) async {
        final longText = 'Phòng rộng rãi nhìn ra sông Sài Gòn, ' * 6;
        var taps = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: RoomTypeCard(
                  roomType: roomType(moTa: longText.trim()),
                  availability: null,
                  isSelected: false,
                  onTap: () => taps++,
                ),
              ),
            ),
          ),
        );

        expect(find.text('Xem thêm'), findsOneWidget);
        await tester.tap(find.text('Xem thêm'));
        await tester.pump();
        expect(find.text('Thu gọn'), findsOneWidget);
        expect(taps, 0);
      },
    );

    testWidgets('không có mô tả: không crash, không hiện "Xem thêm"', (
      tester,
    ) async {
      await pumpCard(tester, type: roomType());
      expect(tester.takeException(), isNull);
      expect(find.text('Xem thêm'), findsNothing);
    });

    testWidgets('tồn kho lấy từ availability: "Còn 3/4 phòng" và "Hết phòng"', (
      tester,
    ) async {
      await pumpCard(
        tester,
        type: roomType(),
        avail: availability(remaining: 3),
      );
      expect(find.text('Còn 3/4 phòng'), findsOneWidget);

      await pumpCard(
        tester,
        type: roomType(),
        avail: availability(remaining: 0),
      );
      expect(find.text('Hết phòng'), findsOneWidget);
    });
  });

  group(
    'Nhóm 3 – RoomGuestSelector & RoomPriceBreakdown (tách khỏi RoomBookingSection)',
    () {
      Widget wrap(BookingProvider provider, Widget child) =>
          ChangeNotifierProvider<BookingProvider>.value(
            value: provider,
            child: MaterialApp(
              home: Scaffold(body: SingleChildScrollView(child: child)),
            ),
          );

      testWidgets('RoomGuestSelector tăng người lớn qua BookingProvider', (
        tester,
      ) async {
        final provider = BookingProvider();
        await tester.pumpWidget(
          wrap(provider, RoomGuestSelector(room: _homestay())),
        );

        expect(find.text('Người lớn'), findsOneWidget);
        expect(find.text('Trẻ em'), findsOneWidget);
        expect(find.text('Thú cưng'), findsOneWidget);
        expect(provider.adultsCount, 1);

        await tester.tap(find.byTooltip('Tăng số người lớn'));
        await tester.pump();
        expect(provider.adultsCount, 2);
      });

      testWidgets(
        'RoomPriceBreakdown hiển thị đơn giá × số đêm và tổng tạm tính',
        (tester) async {
          final provider = BookingProvider();
          final start = DateTime.now().add(const Duration(days: 4));
          final d1 = DateTime(start.year, start.month, start.day);
          expect(
            provider.setDateRange(d1, d1.add(const Duration(days: 2))),
            isNull,
          );

          await tester.pumpWidget(
            wrap(provider, RoomPriceBreakdown(room: _homestay())),
          );

          expect(find.text('${formatVnd(650000)} × 2 đêm'), findsOneWidget);
          expect(find.text('Tổng cộng tạm tính'), findsOneWidget);
          expect(find.text(formatVnd(1300000)), findsWidgets);
        },
      );
    },
  );

  group('Nhóm 4 – Tiện ích & chính sách', () {
    Widget host(Widget child) => MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

    testWidgets(
      'CancellationPolicyCard: 3 mức hoàn theo luật chung của backend',
      (tester) async {
        await tester.pumpWidget(host(const CancellationPolicyCard()));

        expect(find.text('Chính sách hủy & hoàn tiền'), findsOneWidget);
        expect(
          find.textContaining('Chính sách chung của Stayly'),
          findsOneWidget,
        );
        expect(find.textContaining('hoàn 100%'), findsOneWidget);
        expect(find.textContaining('hoàn 50%'), findsOneWidget);
        expect(find.textContaining('hoàn 0%'), findsOneWidget);
      },
    );

    testWidgets(
      'RoomPolicySection (file riêng): homestay không cho thú cưng + chính sách hủy',
      (tester) async {
        await tester.pumpWidget(host(RoomPolicySection(room: _homestay())));

        expect(find.text('Chính sách lưu trú & Sức chứa'), findsOneWidget);
        expect(find.textContaining('Tối đa 3 khách'), findsOneWidget);
        expect(find.text('Không cho phép mang theo thú cưng'), findsOneWidget);
        expect(find.byType(CancellationPolicyCard), findsOneWidget);
        expect(find.textContaining('giờ nhận'), findsNothing);
      },
    );

    testWidgets(
      'RoomPolicySection: chỗ nghỉ cho phép thú cưng hiển thị giới hạn',
      (tester) async {
        final petRoom = RoomModel.fromJson({
          ..._homestayJson(),
          'cho_phep_thu_cung': true,
          'so_thu_cung_toi_da': 2,
        });
        await tester.pumpWidget(host(RoomPolicySection(room: petRoom)));

        expect(
          find.textContaining('Cho phép mang theo tối đa 2 thú cưng'),
          findsOneWidget,
        );
      },
    );
  });

  group('Nhóm 5 – RoomCommentSection nhúng (widgets/comment)', () {
    Future<CommentProvider> pumpSection(
      WidgetTester tester,
      Future<http.Response> Function() respond, {
      bool settle = true,
    }) async {
      final commentProvider = CommentProvider();
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/comments/room/501')) return respond();
        return http.Response('Not found', 404);
      });

      await http.runWithClient(() async {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: AuthProvider()),
              ChangeNotifierProvider<CommentProvider>.value(
                value: commentProvider,
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: RoomCommentSection(
                    roomId: 501,
                    roomTitle: 'Riverside',
                  ),
                ),
              ),
            ),
          ),
        );
        unawaited(commentProvider.fetchComments(501));
        await tester.pump();
        if (settle) await tester.pumpAndSettle();
      }, () => client);
      return commentProvider;
    }

    testWidgets(
      'có dữ liệu: header "★ 4.5 · 2 đánh giá", có "Xem tất cả" và thẻ đánh giá',
      (tester) async {
        await pumpSection(
          tester,
          () async => _okUtf8({
            'comment': [
              {
                'id': 1,
                'ma_phong': 501,
                'ma_nguoi_binh_luan': 7,
                'noi_dung': 'Phòng sạch, nhân viên thân thiện.',
                'sao_binh_luan': 5,
                'ngay_binh_luan': '2026-11-01T10:00:00.000Z',
                'NguoiDung': {'id': 7, 'name': 'Lan', 'avatar': null},
              },
              {
                'id': 2,
                'ma_phong': 501,
                'ma_nguoi_binh_luan': 8,
                'noi_dung': 'Vị trí tốt.',
                'sao_binh_luan': 4,
                'ngay_binh_luan': '2026-11-02T10:00:00.000Z',
                'NguoiDung': {'id': 8, 'name': 'Minh', 'avatar': null},
              },
            ],
          }),
        );

        expect(find.text('4.5 · 2 đánh giá'), findsOneWidget);
        expect(find.text('Xem tất cả'), findsOneWidget);
        expect(find.byType(ReviewCard), findsNWidgets(2));
        expect(find.text('Viết đánh giá'), findsOneWidget);
      },
    );

    testWidgets(
      'rỗng: tiêu đề mặc định và ReviewEmptyState, không có "Xem tất cả"',
      (tester) async {
        await pumpSection(tester, () async => _okUtf8({'comment': const []}));

        expect(find.text('Đánh giá từ khách lưu trú'), findsOneWidget);
        expect(find.byType(ReviewEmptyState), findsOneWidget);
        expect(find.text('Xem tất cả'), findsNothing);
      },
    );

    testWidgets('lỗi API: hiện thông báo lỗi và nút "Thử lại"', (tester) async {
      await pumpSection(
        tester,
        () async => http.Response.bytes(
          utf8.encode(jsonEncode({'message': 'Máy chủ đang bận'})),
          500,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      );

      expect(find.text('Máy chủ đang bận'), findsOneWidget);
      expect(find.text('Thử lại'), findsOneWidget);
    });

    testWidgets('đang tải: hiện skeleton, chưa có thẻ, chưa báo rỗng', (
      tester,
    ) async {
      final pending = Completer<http.Response>();
      final provider = await pumpSection(
        tester,
        () => pending.future,
        settle: false,
      );

      expect(provider.isLoading, isTrue);
      expect(
        find.byWidgetPredicate(
          (w) => w.runtimeType.toString() == '_HorizontalReviewSkeleton',
        ),
        findsOneWidget,
      );
      expect(find.byType(ReviewCard), findsNothing);
      expect(find.byType(ReviewEmptyState), findsNothing);

      pending.complete(_okUtf8({'comment': const []}));
      await tester.pumpAndSettle();
    });
  });
}
