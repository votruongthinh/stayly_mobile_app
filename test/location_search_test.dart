import 'dart:async';

import 'package:app_stayly/models/location/location_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/models/voucher/voucher_model.dart';
import 'package:app_stayly/providers/location/location_provider.dart';
import 'package:app_stayly/providers/room/room_provider.dart';
import 'package:app_stayly/providers/voucher/voucher_provider.dart';
import 'package:app_stayly/screens/location/location_search_screen.dart';
import 'package:app_stayly/services/location/location_service.dart';
import 'package:app_stayly/services/room_service.dart';
import 'package:app_stayly/services/voucher_service.dart';
import 'package:app_stayly/widgets/search/search_criteria_card.dart';
import 'package:app_stayly/widgets/search/search_voucher_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeLocationService extends LocationService {
  _FakeLocationService(this.locations);

  final List<LocationModel> locations;

  @override
  Future<List<LocationModel>> getLocations({
    int? page,
    int? pageSize,
    String? query,
    String? quocGia,
    String? sort,
    String? tenViTri,
    String? tinhThanh,
  }) async => locations;
}

class _FakeRoomService extends RoomService {
  _FakeRoomService({this.rooms = const [], this.onSearch});

  final List<RoomModel> rooms;
  final Future<RoomPageResult> Function(String? tenPhong)? onSearch;

  @override
  Future<RoomPageResult> searchRoomsPage(
    RoomSearchQuery query, {
    int? page,
    int? pageSize,
  }) => onSearch?.call(query.tenPhong) ?? Future.value(_page(rooms));
}

RoomPageResult _page(List<RoomModel> items) => RoomPageResult(
  items: items,
  totalItem: items.length,
  totalPage: 1,
  page: 1,
  pageSize: 10,
);

RoomModel _room(int id, String name) =>
    RoomModel.fromJson({'id': id, 'ten_phong': name, 'gia_tien': 1});

class _FakeVoucherService extends VoucherService {
  _FakeVoucherService(this.vouchers);

  final List<VoucherModel> vouchers;

  @override
  Future<List<VoucherModel>> getPublicVouchers() async => vouchers;

  @override
  Future<List<UserVoucherModel>> getMyWallet({String? status}) async =>
      const [];
}

final _phuQuoc = LocationModel.fromJson({
  'id': 8,
  'ten_vi_tri': 'Phú Quốc',
  'tinh_thanh': 'Kiên Giang',
  'quoc_gia': 'Việt Nam',
});
final _daLat = LocationModel.fromJson({
  'id': 2,
  'ten_vi_tri': 'Đà Lạt',
  'tinh_thanh': 'Lâm Đồng',
  'quoc_gia': 'Việt Nam',
});

VoucherModel _voucher(
  int id, {
  String scope = 'ALL',
  int? viTriId,
  String status = 'ACTIVE',
  int daysLeft = 10,
}) => VoucherModel.fromJson({
  'id': id,
  'ma_voucher': 'MA$id',
  'ten_voucher': 'Ưu đãi $id',
  'loai_giam_gia': 'PERCENT',
  'gia_tri_giam': 10,
  'don_toi_thieu': 0,
  'pham_vi_ap_dung': scope,
  'vi_tri_id': ?viTriId,
  'trang_thai': status,
  'ngay_bat_dau': DateTime.now()
      .subtract(const Duration(days: 1))
      .toIso8601String(),
  'ngay_ket_thuc': DateTime.now()
      .add(Duration(days: daysLeft))
      .toIso8601String(),
  'co_the_luu': true,
});

Future<void> _pumpSearch(
  WidgetTester tester, {
  required void Function(LocationSearchResult? result) onResult,
  List<VoucherModel> vouchers = const [],
  List<RoomModel> rooms = const [],
  Size size = const Size(390, 1400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async =>
                  onResult(await context.push<LocationSearchResult>('/search')),
              child: const Text('Mở tìm kiếm'),
            ),
          ),
        ),
      ),
      GoRoute(path: '/search', builder: (_, _) => const LocationSearchScreen()),
      GoRoute(
        path: '/home/room/:id',
        builder: (_, state) =>
            Text('Trang phòng ${state.pathParameters['id']}'),
      ),
    ],
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => LocationProvider(
            locationService: _FakeLocationService([_phuQuoc, _daLat]),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              RoomProvider(roomService: _FakeRoomService(rooms: rooms)),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              VoucherProvider(voucherService: _FakeVoucherService(vouchers)),
        ),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.tap(find.text('Mở tìm kiếm'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('formatSearchDate hiện thứ viết tắt và ngày/tháng', () {
    expect(formatSearchDate(DateTime(2026, 11, 26)), 'T5, 26/11');
    expect(formatSearchDate(DateTime(2026, 11, 29)), 'CN, 29/11');
    expect(formatSearchDate(DateTime(2026, 11, 30)), 'T2, 30/11');
  });

  test(
    'filterVouchersForSearch lọc hết hạn, khu vực khác, ưu tiên khu vực chọn',
    () {
      final now = DateTime.now();
      final vouchers = [
        _voucher(1),
        _voucher(2, scope: 'LOCATION', viTriId: 2),
        _voucher(3, scope: 'LOCATION', viTriId: 8),
        _voucher(4, status: 'INACTIVE'),
        _voucher(5, daysLeft: -1),
      ];

      expect(filterVouchersForSearch(vouchers, now: now).map((v) => v.id), [
        1,
        2,
        3,
      ]);
      expect(
        filterVouchersForSearch(
          vouchers,
          viTriId: 8,
          now: now,
        ).map((v) => v.id),
        [3, 1],
      );
    },
  );

  testWidgets(
    'không hiện Điểm đến nổi bật & Chỗ ở nổi bật; gõ không dấu gợi ý ngay dưới ô nhập, chọn điểm đến & khách trả đủ kết quả',
    (tester) async {
      LocationSearchResult? result;
      var returned = false;
      await _pumpSearch(
        tester,
        vouchers: [_voucher(1)],
        onResult: (r) {
          returned = true;
          result = r;
        },
      );

      expect(find.text('Điểm đến nổi bật'), findsNothing);
      expect(find.text('Chỗ ở nổi bật'), findsNothing);
      expect(find.byKey(const ValueKey('search_loc_8')), findsNothing);
      expect(find.text('Ưu đãi dành cho bạn'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'phu quoc');
      await tester.pumpAndSettle();

      expect(find.text('Ưu đãi dành cho bạn'), findsNothing);
      expect(
        find.byKey(const ValueKey('location_autocomplete_panel')),
        findsOneWidget,
      );
      expect(find.text('Địa điểm gợi ý'), findsOneWidget);
      expect(find.byKey(const ValueKey('search_loc_8')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('search_loc_8')));
      await tester.pumpAndSettle();

      expect(returned, isFalse);
      expect(find.text('Tìm điểm đến & chỗ ở'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Phú Quốc, Kiên Giang',
      );
      expect(
        find.byKey(const ValueKey('location_autocomplete_panel')),
        findsNothing,
      );

      await tester.tap(find.text('1 người lớn · 0 trẻ em'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tăng Người lớn'));
      await tester.tap(find.byTooltip('Tăng Trẻ em'));
      await tester.tap(find.byTooltip('Tăng Thú cưng'));
      await tester.pump();
      await tester.tap(find.text('Xác nhận'));
      await tester.pumpAndSettle();
      expect(find.text('2 người lớn · 1 trẻ em · 1 thú cưng'), findsOneWidget);

      await tester.tap(find.text('Tìm kiếm'));
      await tester.pumpAndSettle();

      expect(returned, isTrue);
      expect(result!.location?.id, 8);
      expect(result!.query, 'Phú Quốc, Kiên Giang');
      expect(result!.guests, (adults: 2, children: 1, pets: 1));
      expect(result!.checkIn, isNull);
    },
  );

  testWidgets('gõ chữ khác sau khi chọn thì bỏ chọn điểm đến', (tester) async {
    LocationSearchResult? result;
    await _pumpSearch(tester, onResult: (r) => result = r);

    await tester.enterText(find.byType(TextField), 'da lat');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('search_loc_2')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'villa');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Tìm kiếm'));
    await tester.pumpAndSettle();

    expect(result!.location, isNull);
    expect(result!.query, 'villa');
  });

  testWidgets('màn hình 320px không tràn khi đang gõ gợi ý và sau khi chọn', (
    tester,
  ) async {
    await _pumpSearch(
      tester,
      onResult: (_) {},
      vouchers: [_voucher(1)],
      size: const Size(320, 900),
    );
    await tester.enterText(find.byType(TextField), 'phu');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('search_loc_8')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Tìm kiếm'), findsOneWidget);
  });

  testWidgets(
    'gõ tên chỗ ở: sau 300ms hiện Chỗ ở gợi ý, vẫn giữ dòng Tìm kiếm theo khi có địa điểm khớp',
    (tester) async {
      await _pumpSearch(
        tester,
        onResult: (_) {},
        rooms: [_room(11, 'Sunset Villa Phú Quốc')],
      );

      await tester.enterText(find.byType(TextField), 'phu quoc');
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Chỗ ở gợi ý'), findsNothing);

      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();

      expect(find.text('Địa điểm gợi ý'), findsOneWidget);
      expect(find.byKey(const ValueKey('search_loc_8')), findsOneWidget);
      expect(find.text('Chỗ ở gợi ý'), findsOneWidget);
      expect(find.byKey(const ValueKey('search_room_11')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('search_free_text_action')),
        findsOneWidget,
      );
    },
  );

  testWidgets('gõ 1 ký tự thì không gợi ý chỗ ở', (tester) async {
    await _pumpSearch(tester, onResult: (_) {}, rooms: [_room(11, 'Villa')]);
    await tester.enterText(find.byType(TextField), 'v');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(find.text('Chỗ ở gợi ý'), findsNothing);
    expect(
      find.byKey(const ValueKey('search_free_text_action')),
      findsOneWidget,
    );
  });

  testWidgets('chạm gợi ý chỗ ở mở trang chi tiết phòng', (tester) async {
    await _pumpSearch(
      tester,
      onResult: (_) {},
      rooms: [_room(11, 'Sunset Villa')],
    );
    await tester.enterText(find.byType(TextField), 'sunset');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('search_room_11')));
    await tester.pumpAndSettle();

    expect(find.text('Trang phòng 11'), findsOneWidget);
  });

  test(
    'searchRoomSuggestions: kết quả cũ về muộn không đè kết quả mới',
    () async {
      final completers = {
        'vi': Completer<RoomPageResult>(),
        'villa': Completer<RoomPageResult>(),
      };
      final provider = RoomProvider(
        roomService: _FakeRoomService(onSearch: (k) => completers[k]!.future),
      );

      final older = provider.searchRoomSuggestions('vi');
      final newer = provider.searchRoomSuggestions('villa');
      completers['villa']!.complete(_page([_room(2, 'Villa mới')]));
      await newer;
      completers['vi']!.complete(_page([_room(1, 'Kết quả cũ')]));
      await older;

      expect(provider.searchSuggestions.map((r) => r.id), [2]);
      expect(provider.searchSuggestionsKeyword, 'villa');
      expect(provider.isSearchingSuggestions, isFalse);
    },
  );

  testWidgets('mục ưu đãi ẩn khi không có voucher', (tester) async {
    await _pumpSearch(tester, onResult: (_) {});
    expect(find.text('Ưu đãi dành cho bạn'), findsNothing);
  });

  testWidgets('mục ưu đãi hiện voucher còn hạn kèm nút Lưu mã', (tester) async {
    await _pumpSearch(
      tester,
      onResult: (_) {},
      vouchers: [_voucher(1), _voucher(5, daysLeft: -1)],
    );

    expect(find.text('Ưu đãi dành cho bạn'), findsOneWidget);
    expect(find.byKey(const ValueKey('search_voucher_1')), findsOneWidget);
    expect(find.byKey(const ValueKey('search_voucher_5')), findsNothing);
    expect(find.text('Lưu mã'), findsOneWidget);
  });
}
