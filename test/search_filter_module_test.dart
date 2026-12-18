import 'dart:async';
import 'dart:convert';

import 'package:app_stayly/models/auth/user_model.dart';
import 'package:app_stayly/models/favorite/favorite_model.dart';
import 'package:app_stayly/models/location/location_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/favorite/favorite_provider.dart';
import 'package:app_stayly/providers/location/location_provider.dart';
import 'package:app_stayly/providers/room/room_provider.dart';
import 'package:app_stayly/screens/location/location_search_screen.dart';
import 'package:app_stayly/screens/search/search_date_picker_screen.dart';
import 'package:app_stayly/screens/search/search_filter_screen.dart';
import 'package:app_stayly/screens/search/search_results_screen.dart';
import 'package:app_stayly/services/favorite_service.dart';
import 'package:app_stayly/services/location/location_service.dart';
import 'package:app_stayly/services/room_service.dart';
import 'package:app_stayly/widgets/favorite/favorite_button.dart';
import 'package:app_stayly/widgets/search/guest_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingRoomService extends RoomService {
  _RecordingRoomService({required this.rooms});

  final List<RoomModel> rooms;
  static const List<BusinessTypeModel> _businessTypes = [
    BusinessTypeModel(id: 1, tenLoai: 'Căn hộ'),
    BusinessTypeModel(id: 3, tenLoai: 'Biệt thự'),
    BusinessTypeModel(id: 4, tenLoai: 'Khách sạn', hoTroLoaiPhong: true),
    BusinessTypeModel(id: 5, tenLoai: 'Homestay'),
  ];
  final List<({RoomSearchQuery query, int page})> requests = [];
  bool shouldFail = false;
  Completer<void>? loadingGate;

  /// Cổng riêng cho từng lần gọi theo thứ tự, để giả response về sai thứ tự.
  final List<Completer<void>> callGates = [];

  @override
  Future<List<BusinessTypeModel>> getBusinessTypes() async => _businessTypes;

  @override
  Future<RoomPageResult> searchRoomsPage(
    RoomSearchQuery query, {
    int? page,
    int? pageSize,
  }) async {
    final tenPhong = query.tenPhong;
    final loaiHinhId = query.loaiHinhId;
    final viTriId = query.viTriId;
    final minPrice = query.minPrice;
    final maxPrice = query.maxPrice;
    final khach = query.minGuests;
    final phongNgu = query.phongNgu;
    final phongTam = query.phongTam;
    final giuong = query.giuong;
    final soThuCung = query.minPets;
    final sort = query.sort;

    requests.add((query: query, page: page ?? 1));

    if (loadingGate != null && !loadingGate!.isCompleted) {
      await loadingGate!.future;
    }
    if (callGates.isNotEmpty) await callGates.removeAt(0).future;

    if (shouldFail) {
      throw const RoomException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra mạng.',
      );
    }

    final keyword = (tenPhong ?? '').trim().toLowerCase();
    final filtered = rooms.where((room) {
      if (room.isDeleted) return false;
      if (loaiHinhId != null && room.loaiHinhId != loaiHinhId) return false;
      if (viTriId != null && room.viTriId != viTriId) return false;
      if (keyword.isNotEmpty) {
        final match =
            room.tenPhong.toLowerCase().contains(keyword) ||
            room.diaDiemHienThi.toLowerCase().contains(keyword);
        if (!match) return false;
      }
      if (minPrice != null && room.giaTien < minPrice) return false;
      if (maxPrice != null && room.giaTien > maxPrice) return false;
      if (khach != null && (room.khach ?? 0) < khach) return false;
      if (phongNgu != null && (room.phongNgu ?? 0) < phongNgu) return false;
      if (phongTam != null && (room.phongTam ?? 0) < phongTam) return false;
      if (giuong != null && (room.giuong ?? 0) < giuong) return false;
      if (query.wifiOnly && room.wifi != true) return false;
      if (query.poolOnly && room.hoBoi != true) return false;
      if (query.acOnly && room.dieuHoa != true) return false;
      if (query.kitchenOnly && room.bep != true) return false;
      if (query.parkingOnly && room.doXe != true) return false;
      if (query.tvOnly && room.tiVi != true) return false;
      if (query.ironOnly && room.banLa != true) return false;
      if (query.washerOnly && room.mayGiat != true) return false;
      if (query.petsOnly && !room.choPhepThuCung) return false;
      if (soThuCung != null &&
          soThuCung > 0 &&
          (!room.choPhepThuCung || room.soThuCungToiDa < soThuCung)) {
        return false;
      }
      return true;
    }).toList();

    if (sort == 'price_asc') {
      filtered.sort((a, b) => a.giaTien.compareTo(b.giaTien));
    } else if (sort == 'price_desc') {
      filtered.sort((a, b) => b.giaTien.compareTo(a.giaTien));
    } else if (sort == 'rating_desc') {
      filtered.sort((a, b) {
        final diff = (b.diemDanhGia ?? -1).compareTo(a.diemDanhGia ?? -1);
        if (diff != 0) return diff;
        return b.soLuongDanhGia.compareTo(a.soLuongDanhGia);
      });
    }

    final size = pageSize ?? query.pageSize;
    final p = page ?? 1;
    final start = (p - 1) * size;
    final items = start >= filtered.length
        ? const <RoomModel>[]
        : filtered.sublist(start, (start + size).clamp(0, filtered.length));
    final totalPage = filtered.isEmpty ? 1 : (filtered.length / size).ceil();

    return RoomPageResult(
      items: items,
      totalItem: filtered.length,
      totalPage: totalPage,
      page: p,
      pageSize: size,
    );
  }
}

class _FakeLocationService extends LocationService {
  _FakeLocationService(this.locations);

  final List<LocationModel> locations;

  @override
  Future<List<LocationModel>> getLocations({
    String? sort,
    String? query,
    String? tenViTri,
    String? tinhThanh,
    String? quocGia,
    int? page,
    int? pageSize,
  }) async => locations;
}

class _FakeSignedInAuthProvider extends AuthProvider {
  static const _guest = UserModel(
    id: 2,
    name: 'Khách Stayly',
    email: 'guest@stayly.vn',
    roleId: 2,
    avatar: null,
  );

  @override
  bool get isAuthenticated => true;

  @override
  UserModel? get user => _guest;
}

class _FakeFavoriteService extends FavoriteService {
  int _nextId = 500;
  final Map<int, FavoriteModel> _store = {};

  @override
  Future<List<FavoriteModel>> getFavorites() async => _store.values.toList();

  @override
  Future<FavoriteModel> addFavorite(int roomId) async {
    final model = FavoriteModel(
      id: ++_nextId,
      maNguoiDung: 2,
      maPhong: roomId,
      createdAt: DateTime.now(),
    );
    _store[model.id] = model;
    return model;
  }

  @override
  Future<void> deleteFavorite(int favoriteId) async {
    _store.remove(favoriteId);
  }
}

final _locations = [
  LocationModel(
    id: 1,
    tenViTri: 'Trung tâm',
    tinhThanh: 'Đà Lạt',
    quocGia: 'Việt Nam',
    soLuongPhong: 2,
    viDoTrungTam: 11.9404,
    kinhDoTrungTam: 108.4583,
  ),
  LocationModel(
    id: 2,
    tenViTri: 'Mỹ Khê',
    tinhThanh: 'Đà Nẵng',
    quocGia: 'Việt Nam',
    soLuongPhong: 1,
    viDoTrungTam: 16.0544,
    kinhDoTrungTam: 108.2022,
  ),
];

List<RoomModel> _sampleRooms() {
  final epoch = DateTime.utc(2026, 1, 1);
  return [
    RoomModel(
      id: 101,
      tenPhong: 'Stayly Pine Hotel Đà Lạt',
      khach: 4,
      phongNgu: 2,
      giuong: 2,
      phongTam: 2,
      giaTien: 1200000,
      wifi: true,
      tiVi: true,
      banLa: true,
      dieuHoa: true,
      doXe: true,
      hoBoi: true,
      mayGiat: false,
      bep: false,
      choPhepThuCung: true,
      soThuCungToiDa: 2,
      viTriId: 1,
      hostId: 3,
      loaiHinhId: 4,
      tenViTri: 'Trung tâm',
      tinhThanh: 'Đà Lạt',
      quocGia: 'Việt Nam',
      tenLoaiHinh: 'Khách sạn',
      hoTroLoaiPhong: true,
      diemDanhGia: 4.9,
      soLuongDanhGia: 28,
      viDo: 11.9404,
      kinhDo: 108.4583,
      createdAt: epoch,
      updatedAt: epoch,
    ),
    RoomModel(
      id: 102,
      tenPhong: 'Nhà gỗ Đồi Thông Đà Lạt',
      khach: 2,
      phongNgu: 1,
      giuong: 1,
      phongTam: 1,
      giaTien: 550000,
      wifi: true,
      tiVi: false,
      banLa: false,
      dieuHoa: false,
      doXe: false,
      hoBoi: false,
      mayGiat: false,
      bep: true,
      choPhepThuCung: false,
      soThuCungToiDa: 0,
      viTriId: 1,
      hostId: 3,
      loaiHinhId: 5,
      tenViTri: 'Trung tâm',
      tinhThanh: 'Đà Lạt',
      quocGia: 'Việt Nam',
      tenLoaiHinh: 'Homestay',
      diemDanhGia: 4.3,
      soLuongDanhGia: 12,
      viDo: 11.9460,
      kinhDo: 108.4620,
      createdAt: epoch,
      updatedAt: epoch,
    ),
    RoomModel(
      id: 103,
      tenPhong: 'Biệt thự Biển Mỹ Khê',
      khach: 8,
      phongNgu: 3,
      giuong: 4,
      phongTam: 3,
      giaTien: 3800000,
      wifi: true,
      tiVi: true,
      banLa: true,
      dieuHoa: true,
      doXe: true,
      hoBoi: true,
      mayGiat: true,
      bep: true,
      choPhepThuCung: true,
      soThuCungToiDa: 2,
      viTriId: 2,
      hostId: 3,
      loaiHinhId: 3,
      tenViTri: 'Mỹ Khê',
      tinhThanh: 'Đà Nẵng',
      quocGia: 'Việt Nam',
      tenLoaiHinh: 'Biệt thự',
      diemDanhGia: 4.7,
      soLuongDanhGia: 19,
      viDo: 16.0544,
      kinhDo: 108.2022,
      createdAt: epoch,
      updatedAt: epoch,
    ),
  ];
}

Future<
  ({
    RoomProvider roomProvider,
    FavoriteProvider favoriteProvider,
    List<int> openedRoomIds,
  })
>
_pumpResultsHarness(
  WidgetTester tester, {
  required _RecordingRoomService roomService,
  RoomSearchQuery initialQuery = const RoomSearchQuery(),
  Size size = const Size(390, 844),
  bool signedInUser = true,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final roomProvider = RoomProvider(roomService: roomService);
  final locationProvider = LocationProvider(
    locationService: _FakeLocationService(_locations),
  );
  final favoriteProvider = FavoriteProvider(
    favoriteService: _FakeFavoriteService(),
    roomService: roomService,
  );
  if (signedInUser) {
    favoriteProvider.syncAuthSession(
      isAuthenticated: true,
      user: const UserModel(
        id: 2,
        name: 'Khách Stayly',
        email: 'guest@stayly.vn',
        roleId: 2,
        avatar: null,
      ),
    );
  }

  final openedRoomIds = <int>[];
  final router = GoRouter(
    initialLocation: '/home/search-results',
    routes: [
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('HOME_ROOT')),
        routes: [
          GoRoute(
            path: 'location-search',
            builder: (_, state) => LocationSearchScreen(
              initial: state.extra is LocationSearchResult
                  ? state.extra as LocationSearchResult
                  : null,
            ),
          ),
          GoRoute(
            path: 'search-results',
            builder: (_, _) => SearchResultsScreen(initialQuery: initialQuery),
          ),
          GoRoute(
            path: 'room/:id',
            builder: (_, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              openedRoomIds.add(id);
              return Scaffold(body: Text('ROOM_DETAIL_$id'));
            },
          ),
        ],
      ),
    ],
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) =>
              signedInUser ? _FakeSignedInAuthProvider() : AuthProvider(),
        ),
        ChangeNotifierProvider<RoomProvider>.value(value: roomProvider),
        ChangeNotifierProvider<LocationProvider>.value(value: locationProvider),
        ChangeNotifierProvider<FavoriteProvider>.value(value: favoriteProvider),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));

  return (
    roomProvider: roomProvider,
    favoriteProvider: favoriteProvider,
    openedRoomIds: openedRoomIds,
  );
}

class _DetailRoomService extends RoomService {
  final gates = <int, Completer<RoomModel>>{};

  @override
  Future<RoomModel> getRoomById(int roomId) =>
      (gates[roomId] = Completer<RoomModel>()).future;
}

RoomModel _plainRoom(int id) => RoomModel(
  id: id,
  tenPhong: 'Phòng $id',
  giaTien: 100000,
  viTriId: 1,
  hostId: 3,
  loaiHinhId: 1,
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('P0-5 – RoomProvider chống response cũ ghi đè', () {
    List<RoomModel> manyRooms() => List.generate(25, (i) => _plainRoom(i + 1));

    test(
      'tìm kiếm mới lúc đang tải trang kế: sau đó vẫn tải thêm được',
      () async {
        final service = _RecordingRoomService(rooms: manyRooms());
        final provider = RoomProvider(roomService: service);
        await provider.fetchSearchResults(
          query: const RoomSearchQuery(tenPhong: 'Phòng'),
        );

        final hang = Completer<void>();
        service.callGates.add(hang);
        unawaited(provider.loadMoreSearchResults());
        await provider.fetchSearchResults(
          query: const RoomSearchQuery(tenPhong: 'Phòng 1'),
        );
        expect(provider.isLoadingMoreSearchResults, isFalse);

        await provider.loadMoreSearchResults();
        expect(service.requests.last.query.tenPhong, 'Phòng 1');
        expect(service.requests.last.page, 2);
        expect(provider.searchResults, hasLength(11));
        hang.complete();
      },
    );

    test('fetchRooms: query cũ về sau không ghi đè query mới', () async {
      final service = _RecordingRoomService(rooms: manyRooms());
      final provider = RoomProvider(roomService: service);

      final slow = Completer<void>();
      service.callGates.add(slow);
      final oldQuery = provider.fetchRooms(
        query: const RoomSearchQuery(tenPhong: 'Phòng 2'),
      );
      await provider.fetchRooms(
        query: const RoomSearchQuery(tenPhong: 'Phòng 1'),
      );
      slow.complete();
      await oldQuery;

      expect(
        provider.rooms.map((r) => r.tenPhong),
        everyElement(startsWith('Phòng 1')),
      );
      expect(provider.isLoading, isFalse);
    });

    test('fetchRoomById: mở phòng A rồi B, A về sau không ghi đè B', () async {
      final service = _DetailRoomService();
      final provider = RoomProvider(roomService: service);

      final a = provider.fetchRoomById(1);
      final b = provider.fetchRoomById(2);
      service.gates[2]!.complete(_plainRoom(2));
      await b;
      service.gates[1]!.complete(_plainRoom(1));
      await a;

      expect(provider.selectedRoom?.id, 2);
      expect(provider.isLoadingDetail, isFalse);
    });
  });

  group(
    'Kịch bản 1–3: Tìm kiếm địa điểm, Lịch sử gần đây, Lịch tháng & Phòng/Khách',
    () {
      testWidgets(
        '1. Lưu và tái sử dụng lịch sử tìm kiếm gần đây (không tạo dữ liệu giả)',
        (tester) async {
          final roomService = _RecordingRoomService(rooms: _sampleRooms());
          final roomProvider = RoomProvider(roomService: roomService);
          final locationProvider = LocationProvider(
            locationService: _FakeLocationService(_locations),
          );

          await roomProvider.loadRecentSearches();
          expect(roomProvider.recentSearches, isEmpty);

          LocationSearchResult? firstResult;
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, _) => Scaffold(
                  body: TextButton(
                    onPressed: () async => firstResult = await context
                        .push<LocationSearchResult>('/search'),
                    child: const Text('Mở tìm kiếm'),
                  ),
                ),
              ),
              GoRoute(
                path: '/search',
                builder: (_, _) => const LocationSearchScreen(),
              ),
            ],
          );

          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<RoomProvider>.value(value: roomProvider),
                ChangeNotifierProvider<LocationProvider>.value(
                  value: locationProvider,
                ),
              ],
              child: MaterialApp.router(routerConfig: router),
            ),
          );

          await tester.tap(find.text('Mở tìm kiếm'));
          await tester.pumpAndSettle();
          expect(find.text('Tìm kiếm gần đây'), findsNothing);
          expect(find.text('Điểm đến nổi bật'), findsNothing);
          expect(find.text('Chỗ ở nổi bật'), findsNothing);

          await tester.enterText(find.byType(TextField), 'da lat');
          await tester.pumpAndSettle();
          expect(find.text('Địa điểm gợi ý'), findsOneWidget);
          await tester.tap(find.byKey(const ValueKey('search_loc_1')));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Tìm kiếm'));
          await tester.pumpAndSettle();

          expect(firstResult?.location?.id, 1);
          expect(roomProvider.recentSearches, hasLength(1));
          expect(roomProvider.recentSearches.first.query, 'Trung tâm, Đà Lạt');

          await tester.tap(find.text('Mở tìm kiếm'));
          await tester.pumpAndSettle();
          expect(find.text('Tìm kiếm gần đây'), findsOneWidget);
          expect(find.text('Trung tâm, Đà Lạt'), findsWidgets);
        },
      );

      testWidgets(
        '2. SearchDatePickerScreen chọn khoảng ngày DateTime, hiển thị số đêm, chặn trả <= nhận và chuyển tháng',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(390, 844));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          DateTimeRange? pickedRange;
          final fixedNow = DateTime(2026, 11, 20);

          await tester.pumpWidget(
            MaterialApp(
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () async {
                        pickedRange = await openSearchDatePicker(
                          context,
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

          await tester.tap(find.byKey(const ValueKey('cal_2026-11-15')));
          await tester.pump();
          expect(find.text('15/11/2026'), findsNothing);

          await tester.ensureVisible(
            find.byKey(const ValueKey('cal_2026-11-28')),
          );
          await tester.tap(find.byKey(const ValueKey('cal_2026-11-28')));
          await tester.pump();
          await tester.tap(find.byKey(const ValueKey('cal_2026-11-28')));
          await tester.pump();
          expect(
            find.text('Ngày trả phòng phải sau ngày nhận phòng ít nhất 1 đêm.'),
            findsOneWidget,
          );

          await tester.ensureVisible(
            find.byKey(const ValueKey('cal_2026-11-30')),
          );
          await tester.tap(find.byKey(const ValueKey('cal_2026-11-30')));
          await tester.pump();
          expect(find.text('Tổng thời gian: 2 đêm'), findsOneWidget);
          expect(find.text('Xác nhận (2 đêm)'), findsOneWidget);

          await tester.tap(find.byTooltip('Tháng sau'));
          await tester.pump();
          expect(find.text('Tháng 12/2026'), findsOneWidget);

          await tester.tap(find.text('Xác nhận (2 đêm)'));
          await tester.pumpAndSettle();

          expect(pickedRange, isNotNull);
          expect(pickedRange!.start, DateTime(2026, 11, 28));
          expect(pickedRange!.end, DateTime(2026, 11, 30));
        },
      );

      testWidgets(
        '3. SearchGuestPickerScreen chọn Phòng, Người lớn (18+), Trẻ em (0-17) và chọn độ tuổi từng trẻ',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(390, 844));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          SearchOccupancySelection? picked;

          await tester.pumpWidget(
            MaterialApp(
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () async {
                        picked = await openSearchOccupancyPicker(
                          context,
                          initial: const SearchOccupancySelection(),
                        );
                      },
                      child: const Text('Mở khách'),
                    ),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('Mở khách'));
          await tester.pumpAndSettle();

          expect(find.text('Từ 18 tuổi trở lên'), findsOneWidget);
          await tester.tap(find.byTooltip('Tăng Phòng'));
          await tester.pump();
          await tester.tap(find.byTooltip('Tăng Người lớn'));
          await tester.pump();
          await tester.tap(find.byTooltip('Tăng Trẻ em'));
          await tester.pump();
          await tester.tap(find.byTooltip('Tăng Trẻ em'));
          await tester.pumpAndSettle();

          await tester.ensureVisible(
            find.byKey(const ValueKey('child_age_row_0')),
          );
          expect(find.byKey(const ValueKey('child_age_row_0')), findsOneWidget);
          expect(find.byKey(const ValueKey('child_age_row_1')), findsOneWidget);

          await tester.tap(find.byKey(const ValueKey('child_age_row_0')));
          await tester.pumpAndSettle();
          final sheetScrollable = find.byType(Scrollable).last;
          await tester.scrollUntilVisible(
            find.text('10 tuổi'),
            120,
            scrollable: sheetScrollable,
          );
          await tester.ensureVisible(find.text('10 tuổi'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('10 tuổi'));
          await tester.pumpAndSettle();

          await tester.tap(find.text('Xác nhận'));
          await tester.pumpAndSettle();

          expect(picked, isNotNull);
          expect(picked!.rooms, 2);
          expect(picked!.adults, 2);
          expect(picked!.children, 2);
          expect(picked!.childrenAges, [10, 6]);
        },
      );
    },
  );

  group(
    'Kịch bản 4–14: Kết quả tìm kiếm, Bộ lọc, Ngân sách, Sắp xếp, Bản đồ, Yêu thích & Trạng thái',
    () {
      testWidgets(
        '4, 5, 6, 7. Lọc ngân sách, lọc kết hợp không spam API, xóa từng chip, xóa tất cả & Empty state',
        (tester) async {
          final service = _RecordingRoomService(rooms: _sampleRooms());
          await _pumpResultsHarness(tester, roomService: service);
          await tester.pumpAndSettle();

          expect(find.text('Tìm thấy 3 chỗ nghỉ'), findsOneWidget);
          final initialCallCount = service.requests.length;

          await tester.tap(find.byKey(const ValueKey('chip_budget')));
          await tester.pumpAndSettle();
          expect(find.text('Ngân sách'), findsOneWidget);
          expect(find.byType(RangeSlider), findsOneWidget);
          final slider = tester.widget<RangeSlider>(find.byType(RangeSlider));
          slider.onChanged?.call(const RangeValues(1000000, 2000000));
          await tester.pump();
          await tester.tap(find.text('Chọn lọc'));
          await tester.pumpAndSettle();

          expect(service.requests.length, initialCallCount + 1);
          expect(service.requests.last.query.minPrice, 1000000);
          expect(service.requests.last.query.maxPrice, 2000000);
          expect(find.text('Stayly Pine Hotel Đà Lạt'), findsOneWidget);
          expect(find.text('Nhà gỗ Đồi Thông Đà Lạt'), findsNothing);

          final beforeFilterCalls = service.requests.length;
          await tester.tap(find.byKey(const ValueKey('chip_all_filters')));
          await tester.pumpAndSettle();

          final filterScrollable = find
              .descendant(
                of: find.byType(SearchFilterScreen),
                matching: find.byType(Scrollable),
              )
              .first;
          for (final label in const [
            '3+ phòng ngủ',
            'Bãi đỗ xe',
            'TV',
            'Máy giặt',
            'Xem thêm tiện ích',
            'Tủ lạnh',
            'Khu nướng BBQ',
          ]) {
            final target = find.descendant(
              of: find.byType(SearchFilterScreen),
              matching: find.text(label),
            );
            await tester.scrollUntilVisible(
              target,
              180,
              scrollable: filterScrollable,
            );
            await tester.ensureVisible(target);
            await tester.pumpAndSettle();
            await tester.tap(target);
            await tester.pump();
          }

          expect(service.requests.length, beforeFilterCalls);

          await tester.tap(find.byKey(const ValueKey('filter_apply_btn')));
          await tester.pumpAndSettle();

          expect(service.requests.length, beforeFilterCalls + 1);
          expect(service.requests.last.query.fridgeOnly, isTrue);
          expect(service.requests.last.query.bbqOnly, isTrue);
          expect(service.requests.last.query.cookwareOnly, isFalse);
          expect(service.requests.last.query.phongNgu, 3);
          expect(service.requests.last.query.parkingOnly, isTrue);
          expect(service.requests.last.query.tvOnly, isTrue);
          expect(service.requests.last.query.washerOnly, isTrue);
          expect(find.text('Không tìm thấy chỗ nghỉ phù hợp'), findsOneWidget);

          await tester.tap(find.text('Xóa toàn bộ bộ lọc'));
          await tester.pumpAndSettle();
          expect(find.text('Tìm thấy 3 chỗ nghỉ'), findsOneWidget);
        },
      );

      testWidgets(
        '8 & 9. Sắp xếp tăng/giảm theo giá và theo đánh giá qua Bottom Sheet Sắp xếp',
        (tester) async {
          final service = _RecordingRoomService(rooms: _sampleRooms());
          await _pumpResultsHarness(tester, roomService: service);
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(const ValueKey('chip_sort')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('sort_option_priceAsc')));
          await tester.pumpAndSettle();
          expect(service.requests.last.query.sort, 'price_asc');
          expect(
            tester
                    .getTopLeft(
                      find.byKey(const ValueKey('search_result_room_102')),
                    )
                    .dy <
                tester
                    .getTopLeft(
                      find.byKey(const ValueKey('search_result_room_101')),
                    )
                    .dy,
            isTrue,
          );

          await tester.tap(find.byKey(const ValueKey('chip_sort')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('sort_option_priceDesc')));
          await tester.pumpAndSettle();
          expect(service.requests.last.query.sort, 'price_desc');
          expect(
            find.byKey(const ValueKey('search_result_room_103')),
            findsOneWidget,
          );

          await tester.tap(find.byKey(const ValueKey('chip_sort')));
          await tester.pumpAndSettle();
          await tester.tap(
            find.byKey(const ValueKey('sort_option_ratingDesc')),
          );
          await tester.pumpAndSettle();
          expect(service.requests.last.query.sort, 'rating_desc');
          expect(
            find.byKey(const ValueKey('search_result_room_101')),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        '10, 11, 12. Chuyển đổi Danh sách <-> Bản đồ, Yêu thích qua FavoriteProvider & Mở chi tiết phòng',
        (tester) async {
          final service = _RecordingRoomService(rooms: _sampleRooms());
          final harness = await _pumpResultsHarness(
            tester,
            roomService: service,
            initialQuery: RoomSearchQuery(
              checkIn: DateTime(2026, 12, 10),
              checkOut: DateTime(2026, 12, 12),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.textContaining('2 đêm'), findsWidgets);
          expect(find.text('Wi-Fi'), findsWidgets);

          final firstHeart = find.byType(FavoriteButton).first;
          await tester.tap(firstHeart);
          await tester.pumpAndSettle();
          expect(harness.favoriteProvider.isFavorite(101), isTrue);

          await tester.tap(firstHeart);
          await tester.pumpAndSettle();
          expect(harness.favoriteProvider.isFavorite(101), isFalse);

          await tester.tap(find.byKey(const ValueKey('toggle_map_list_btn')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 150));
          expect(
            find.byKey(const ValueKey('search_results_map_view')),
            findsOneWidget,
          );
          expect(find.text('Danh sách'), findsOneWidget);

          await tester.tap(find.byKey(const ValueKey('toggle_map_list_btn')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 150));
          expect(
            find.byKey(const ValueKey('search_results_list_view')),
            findsOneWidget,
          );

          await tester.tap(find.text('Xem chi tiết').first);
          await tester.pumpAndSettle();
          expect(harness.openedRoomIds, contains(101));
          expect(find.text('ROOM_DETAIL_101'), findsOneWidget);
        },
      );

      testWidgets(
        '13 & 14. Xử lý mất mạng / API lỗi (Thử lại thành công), Loading skeleton & responsive 360x740 không overflow',
        (tester) async {
          final gate = Completer<void>();
          final service = _RecordingRoomService(rooms: _sampleRooms())
            ..loadingGate = gate
            ..shouldFail = true;

          await _pumpResultsHarness(
            tester,
            roomService: service,
            size: const Size(360, 740),
          );

          expect(find.text('Đang tìm chỗ nghỉ phù hợp...'), findsOneWidget);

          gate.complete();
          await tester.pumpAndSettle();
          expect(find.text('Không thể tải kết quả tìm kiếm'), findsOneWidget);
          expect(find.text('Thử lại'), findsOneWidget);

          service.shouldFail = false;
          await tester.tap(find.text('Thử lại'));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Tìm thấy 3 chỗ nghỉ'), findsOneWidget);
          expect(find.textContaining('₫'), findsNothing);
        },
      );

      testWidgets(
        '15. Truyền so_phong khi chọn >= 2 phòng; thanh chip không còn chip Khu vực (địa điểm nằm ở ô tìm kiếm)',
        (tester) async {
          final service = _RecordingRoomService(rooms: _sampleRooms());

          await _pumpResultsHarness(
            tester,
            roomService: service,
            initialQuery: const RoomSearchQuery(
              tenPhong: 'Đà Lạt',
              roomCount: 2,
            ),
          );
          await tester.pumpAndSettle();

          expect(service.requests.last.query.tenPhong, 'Đà Lạt');
          expect(service.requests.last.query.roomCount, 2);
          expect(find.byKey(const ValueKey('chip_location')), findsNothing);
        },
      );

      testWidgets(
        '16. Thú cưng & điểm đến không tính là bộ lọc; "Xóa lọc" chỉ xóa bộ lọc + sắp xếp',
        (tester) async {
          final service = _RecordingRoomService(rooms: _sampleRooms());

          await _pumpResultsHarness(
            tester,
            roomService: service,
            initialQuery: const RoomSearchQuery(
              viTriId: 2,
              locationLabel: 'Mỹ Khê, Đà Nẵng',
              tenPhong: 'biển',
              petsOnly: true,
              minPets: 1,
              wifiOnly: true,
              sort: 'price_asc',
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Bộ lọc (1)'), findsOneWidget);

          await tester.tap(find.text('Xóa lọc'));
          await tester.pumpAndSettle();

          final last = service.requests.last;
          expect(last.query.wifiOnly, isFalse);
          expect(last.query.sort, isNull);
          expect(last.query.viTriId, 2);
          expect(last.query.tenPhong, 'biển');
          expect(last.query.minPets, 1);
          expect(last.query.petsOnly, isTrue);
          expect(find.text('Bộ lọc'), findsOneWidget);
        },
      );
    },
  );

  testWidgets('17. Bottom sheet Bộ lọc & thanh chip không tràn ở màn 320px', (
    tester,
  ) async {
    final service = _RecordingRoomService(rooms: _sampleRooms());
    await _pumpResultsHarness(
      tester,
      roomService: service,
      size: const Size(320, 640),
      initialQuery: const RoomSearchQuery(
        minPrice: 1000000,
        maxPrice: 3000000,
        loaiHinhId: 4,
        sort: 'price_asc',
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('chip_all_filters')));
    await tester.pumpAndSettle();
    expect(find.byType(SearchFilterScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('filter_apply_btn')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('RoomSearchQuery – đếm & xóa bộ lọc', () {
    test(
      '5 tiện ích D5 được đếm và đổi cacheKey; thú cưng/từ khóa không đếm',
      () {
        const base = RoomSearchQuery(
          tenPhong: 'Đà Lạt',
          petsOnly: true,
          minPets: 2,
        );
        expect(base.activeFilterCount, 0);

        final withD5 = base.copyWith(
          fridgeOnly: true,
          cookwareOnly: true,
          bbqOnly: true,
          kidsPlayOnly: true,
          babyGearOnly: true,
        );
        expect(withD5.activeFilterCount, 5);
        expect(withD5.cacheKey, isNot(base.cacheKey));
        expect(withD5.isUnfiltered, isFalse);

        final cleared = withD5.clearAdvancedFilters();
        expect(cleared.activeFilterCount, 0);
        expect(cleared.tenPhong, 'Đà Lạt');
        expect(cleared.petsOnly, isTrue);
        expect(cleared.minPets, 2);
      },
    );
  });

  test(
    'RoomService.searchRoomsPage chuyển RoomSearchQuery thành query param',
    () async {
      late Uri captured;
      final client = MockClient((request) async {
        captured = request.url;
        return http.Response(
          jsonEncode({
            'data': {'items': []},
          }),
          200,
        );
      });

      await http.runWithClient(
        () => RoomService().searchRoomsPage(
          RoomSearchQuery(
            tenPhong: ' Đà Lạt ',
            viTriId: 5,
            minPrice: 1000000,
            minGuests: 3,
            roomCount: 2,
            petsOnly: true,
            minPets: 1,
            checkIn: DateTime(2026, 12, 20),
            checkOut: DateTime(2026, 12, 22),
            sort: 'price_asc',
            wifiOnly: true,
            fridgeOnly: true,
            kidsPlayOnly: true,
          ),
          page: 2,
        ),
        () => client,
      );

      expect(captured.path, endsWith('/room'));
      expect(captured.queryParameters, {
        'page': '2',
        'pageSize': '10',
        'ten_phong': 'Đà Lạt',
        'id_vi_tri': '5',
        'minPrice': '1000000',
        'khach': '3',
        'so_phong': '2',
        'cho_phep_thu_cung': 'true',
        'so_thu_cung': '1',
        'checkIn': '2026-12-20',
        'checkOut': '2026-12-22',
        'sort': 'price_asc',
        'wifi': 'true',
        'tu_lanh': 'true',
        'khu_vui_choi_tre_em': 'true',
      });
    },
  );
}
