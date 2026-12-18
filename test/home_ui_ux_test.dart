import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/location/location_model.dart';
import 'package:app_stayly/models/notification/notification_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/models/vip/vip_model.dart';
import 'package:app_stayly/models/voucher/voucher_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/favorite/favorite_provider.dart';
import 'package:app_stayly/providers/location/location_provider.dart';
import 'package:app_stayly/providers/notification/notification_provider.dart';
import 'package:app_stayly/providers/room/room_provider.dart';
import 'package:app_stayly/providers/vip/vip_provider.dart';
import 'package:app_stayly/providers/voucher/voucher_provider.dart';
import 'package:app_stayly/screens/home/home_screen.dart';
import 'package:app_stayly/services/favorite_service.dart';
import 'package:app_stayly/services/location/location_service.dart';
import 'package:app_stayly/services/notification_service.dart';
import 'package:app_stayly/services/room_service.dart';
import 'package:app_stayly/services/vip_service.dart';
import 'package:app_stayly/services/voucher_service.dart';
import 'package:app_stayly/widgets/common/stayly_horizontal_photo_strip.dart';
import 'package:app_stayly/widgets/common/stayly_svg_icon.dart';
import 'package:app_stayly/widgets/favorite/favorite_button.dart';
import 'package:app_stayly/widgets/home/home_category_strip.dart';
import 'package:app_stayly/widgets/home/home_featured_locations.dart';
import 'package:app_stayly/widgets/home/home_recommended_carousel.dart';
import 'package:app_stayly/widgets/home/home_room_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRoomService extends RoomService {
  _FakeRoomService({
    required this.rooms,
    required this.businessTypes,
    this.unavailableRoomIdsOnRange = const {},
  });

  final List<RoomModel> rooms;
  final List<BusinessTypeModel> businessTypes;
  final Set<int> unavailableRoomIdsOnRange;
  final List<RoomSearchQuery> capturedQueries = [];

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
    final soThuCung = query.minPets;
    final checkIn = query.checkIn;
    final checkOut = query.checkOut;
    final sort = query.sort;

    capturedQueries.add(query);

    final keyword = (tenPhong ?? '').trim().toLowerCase();
    final filtered = rooms.where((room) {
      if (room.isDeleted) return false;
      if (loaiHinhId != null && room.loaiHinhId != loaiHinhId) return false;
      if (viTriId != null && room.viTriId != viTriId) return false;
      if (keyword.isNotEmpty) {
        final matchName = room.tenPhong.toLowerCase().contains(keyword);
        final matchLoc =
            room.diaDiemHienThi.toLowerCase().contains(keyword) ||
            room.diaChiDayDu.toLowerCase().contains(keyword);
        final matchType = (room.tenLoaiHinh ?? '').toLowerCase().contains(
          keyword,
        );
        if (!matchName && !matchLoc && !matchType) return false;
      }
      if (minPrice != null && room.giaTien < minPrice) return false;
      if (maxPrice != null && room.giaTien > maxPrice) return false;
      if (khach != null && (room.khach ?? 0) < khach) return false;
      if (query.wifiOnly && room.wifi != true) return false;
      if (query.poolOnly && room.hoBoi != true) return false;
      if (query.acOnly && room.dieuHoa != true) return false;
      if (query.kitchenOnly && room.bep != true) return false;
      if (query.parkingOnly && room.doXe != true) return false;
      if (query.petsOnly && !(room.choPhepThuCung && room.soThuCungToiDa > 0)) {
        return false;
      }
      if (soThuCung != null &&
          soThuCung > 0 &&
          (!room.choPhepThuCung || room.soThuCungToiDa < soThuCung)) {
        return false;
      }
      if (checkIn != null &&
          checkOut != null &&
          unavailableRoomIdsOnRange.contains(room.id)) {
        return false;
      }
      return true;
    }).toList();

    if (sort == 'price_asc') {
      filtered.sort((a, b) => a.giaTien.compareTo(b.giaTien));
    } else if (sort == 'price_desc') {
      filtered.sort((a, b) => b.giaTien.compareTo(a.giaTien));
    } else if (sort == 'rating_desc') {
      filtered.sort(
        (a, b) => (b.diemDanhGia ?? -1).compareTo(a.diemDanhGia ?? -1),
      );
    }

    final size = pageSize ?? query.pageSize;
    final p = page ?? 1;
    final start = (p - 1) * size;
    final paged = start >= filtered.length
        ? const <RoomModel>[]
        : filtered.sublist(start, (start + size).clamp(0, filtered.length));
    final totalPage = filtered.isEmpty ? 1 : (filtered.length / size).ceil();

    return RoomPageResult(
      items: paged,
      totalItem: filtered.length,
      totalPage: totalPage,
      page: p,
      pageSize: size,
    );
  }

  @override
  Future<List<RoomModel>> getFeaturedHomeRooms({int limit = 6}) async {
    final sorted = rooms.where((r) => !r.isDeleted).toList()
      ..sort((a, b) => b.soLuotDat.compareTo(a.soLuotDat));
    return sorted.take(limit).toList(growable: false);
  }

  @override
  Future<List<BusinessTypeModel>> getBusinessTypes() async => businessTypes;
}

class _FakeVipService extends VipService {
  _FakeVipService({required this.tiers});

  final List<VipTierModel> tiers;

  @override
  Future<List<VipTierModel>> getActiveTiers() async => tiers;

  @override
  Future<MyVipOverviewModel> getMyVipOverview() async =>
      MyVipOverviewModel(allTiers: tiers);
}

class _FakeVoucherService extends VoucherService {
  _FakeVoucherService({required List<VoucherModel> initialVouchers})
    : _vouchers = List<VoucherModel>.of(initialVouchers);

  List<VoucherModel> _vouchers;

  @override
  Future<List<VoucherModel>> getPublicVouchers() async =>
      List<VoucherModel>.unmodifiable(_vouchers);

  @override
  Future<List<UserVoucherModel>> getMyWallet({String? status}) async =>
      const [];

  @override
  Future<UserVoucherModel> claimVoucher({
    int? voucherId,
    String? maVoucher,
  }) async {
    final now = DateTime.now();
    _vouchers = _vouchers.map((v) {
      if ((voucherId != null && v.id == voucherId) ||
          (maVoucher != null && v.maVoucher == maVoucher)) {
        return VoucherModel(
          id: v.id,
          maVoucher: v.maVoucher,
          tenVoucher: v.tenVoucher,
          moTa: v.moTa,
          loaiGiamGia: v.loaiGiamGia,
          giaTriGiam: v.giaTriGiam,
          giamToiDa: v.giamToiDa,
          donToiThieu: v.donToiThieu,
          soLuongDaDung: v.soLuongDaDung,
          gioiHanMoiKhach: v.gioiHanMoiKhach,
          kieuPhanPhoi: v.kieuPhanPhoi,
          doiTuongApDung: v.doiTuongApDung,
          hangVipToiThieuId: v.hangVipToiThieuId,
          hangVipToiThieuTen: v.hangVipToiThieuTen,
          phamViApDung: v.phamViApDung,
          choPhepDungChungVip: v.choPhepDungChungVip,
          ngayBatDau: v.ngayBatDau,
          ngayKetThuc: v.ngayKetThuc,
          trangThai: v.trangThai,
          daLuu: true,
          duDieuKienVip: v.duDieuKienVip,
          coTheLuu: false,
          soLuotTrongVi: 1,
        );
      }
      return v;
    }).toList();
    return UserVoucherModel(
      id: 99,
      voucherId: voucherId ?? 1,
      maNguoiDung: 2,
      nguonNhan: 'CLAIM',
      trangThai: 'AVAILABLE',
      ngayNhan: now,
      ngayHetHan: now.add(const Duration(days: 30)),
    );
  }
}

class _FakeLocationService extends LocationService {
  _FakeLocationService({required this.locations});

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

class _FakeFavoriteService extends FavoriteService {}

class _FakeNotificationService extends NotificationService {
  @override
  Future<NotificationFeed> getMyNotifications({int limit = 30}) async {
    return const NotificationFeed(items: [], unreadCount: 0);
  }
}

RoomModel _buildRoom({
  required int id,
  required String tenPhong,
  required double giaTien,
  required int viTriId,
  required int loaiHinhId,
  String tenViTri = 'Quận 1',
  String tinhThanh = 'Hồ Chí Minh',
  String tenLoaiHinh = 'Khách sạn',
  int khach = 2,
  int phongNgu = 1,
  int giuong = 1,
  bool wifi = true,
  bool hoBoi = false,
  bool dieuHoa = true,
  bool bep = false,
  bool doXe = false,
  double? diemDanhGia,
  int soLuongDanhGia = 0,
  int soLuotDat = 0,
}) {
  final epoch = DateTime.utc(2026, 1, 1);
  return RoomModel(
    id: id,
    tenPhong: tenPhong,
    khach: khach,
    phongNgu: phongNgu,
    giuong: giuong,
    phongTam: 1,
    moTa: 'Mô tả $tenPhong',
    giaTien: giaTien,
    wifi: wifi,
    hoBoi: hoBoi,
    dieuHoa: dieuHoa,
    bep: bep,
    doXe: doXe,
    viTriId: viTriId,
    hostId: 10,
    loaiHinhId: loaiHinhId,
    createdAt: epoch,
    updatedAt: epoch,
    tenViTri: tenViTri,
    tinhThanh: tinhThanh,
    quocGia: 'Việt Nam',
    tenLoaiHinh: tenLoaiHinh,
    diemDanhGia: diemDanhGia,
    soLuongDanhGia: soLuongDanhGia,
    soLuotDat: soLuotDat,
  );
}

List<LocationModel> _sampleLocations() => [
  LocationModel(
    id: 1,
    tenViTri: 'Vịnh Hạ Long',
    tinhThanh: 'Quảng Ninh',
    quocGia: 'Việt Nam',
    soLuongPhong: 12,
  ),
  LocationModel(
    id: 2,
    tenViTri: 'Mỹ Khê',
    tinhThanh: 'Đà Nẵng',
    quocGia: 'Việt Nam',
    soLuongPhong: 8,
  ),
  LocationModel(
    id: 3,
    tenViTri: 'Trung tâm',
    tinhThanh: 'Đà Lạt',
    quocGia: 'Việt Nam',
    soLuongPhong: 5,
  ),
];

List<RoomModel> _sampleRooms() => [
  _buildRoom(
    id: 101,
    tenPhong: 'Phòng Deluxe Vịnh Hạ Long',
    giaTien: 1850000,
    viTriId: 1,
    loaiHinhId: 4,
    tenViTri: 'Vịnh Hạ Long',
    tinhThanh: 'Quảng Ninh',
    tenLoaiHinh: 'Khách sạn',
    khach: 4,
    hoBoi: true,
    diemDanhGia: 4.9,
    soLuongDanhGia: 24,
    soLuotDat: 4,
  ),
  _buildRoom(
    id: 102,
    tenPhong: 'Biệt thự Sân vườn Mỹ Khê',
    giaTien: 2900000,
    viTriId: 2,
    loaiHinhId: 3,
    tenViTri: 'Mỹ Khê',
    tinhThanh: 'Đà Nẵng',
    tenLoaiHinh: 'Biệt thự',
    khach: 6,
    hoBoi: true,
    bep: true,
    doXe: true,
    diemDanhGia: 4.7,
    soLuongDanhGia: 15,
    soLuotDat: 3,
  ),
  _buildRoom(
    id: 103,
    tenPhong: 'Nhà dân Yên tĩnh Đà Lạt',
    giaTien: 590000,
    viTriId: 3,
    loaiHinhId: 5,
    tenViTri: 'Trung tâm',
    tinhThanh: 'Đà Lạt',
    tenLoaiHinh: 'Homestay',
    khach: 2,
    wifi: true,
    hoBoi: false,
    diemDanhGia: null,
    soLuongDanhGia: 0,
    soLuotDat: 0,
  ),
  _buildRoom(
    id: 104,
    tenPhong: 'Khách sạn Biển Xanh Đà Nẵng',
    giaTien: 950000,
    viTriId: 2,
    loaiHinhId: 4,
    tenViTri: 'Mỹ Khê',
    tinhThanh: 'Đà Nẵng',
    tenLoaiHinh: 'Khách sạn',
    khach: 3,
    hoBoi: false,
    diemDanhGia: 4.5,
    soLuongDanhGia: 9,
    soLuotDat: 2,
  ),
];

List<VipTierModel> _sampleVipTiers() => const [
  VipTierModel(
    id: 1,
    maHang: 'BRONZE',
    tenHang: 'Đồng',
    thuTuCap: 1,
    chiTieuToiThieu: 0,
    soDonToiThieu: 0,
    chiTieuDuyTri: 0,
    soDonDuyTri: 0,
    tyLeGiamGia: 0,
    trangThai: 'ACTIVE',
  ),
  VipTierModel(
    id: 2,
    maHang: 'SILVER',
    tenHang: 'Bạc',
    thuTuCap: 2,
    chiTieuToiThieu: 5000000,
    soDonToiThieu: 2,
    chiTieuDuyTri: 3000000,
    soDonDuyTri: 1,
    tyLeGiamGia: 3,
    giamToiDaMoiDon: 300000,
    trangThai: 'ACTIVE',
  ),
  VipTierModel(
    id: 3,
    maHang: 'GOLD',
    tenHang: 'Vàng',
    thuTuCap: 3,
    chiTieuToiThieu: 15000000,
    soDonToiThieu: 4,
    chiTieuDuyTri: 10000000,
    soDonDuyTri: 3,
    tyLeGiamGia: 5,
    giamToiDaMoiDon: 500000,
    trangThai: 'ACTIVE',
  ),
  VipTierModel(
    id: 5,
    maHang: 'DIAMOND',
    tenHang: 'Diamond',
    thuTuCap: 5,
    chiTieuToiThieu: 70000000,
    soDonToiThieu: 12,
    chiTieuDuyTri: 45000000,
    soDonDuyTri: 8,
    tyLeGiamGia: 12,
    giamToiDaMoiDon: 1500000,
    trangThai: 'ACTIVE',
  ),
];

List<VoucherModel> _sampleVouchers() {
  final start = DateTime.now().subtract(const Duration(days: 5));
  final end = DateTime.now().add(const Duration(days: 180));
  return [
    VoucherModel(
      id: 1,
      maVoucher: 'STAYLY10',
      tenVoucher: 'Ưu đãi chào mừng Stayly',
      loaiGiamGia: 'PERCENT',
      giaTriGiam: 10,
      giamToiDa: 300000,
      donToiThieu: 1000000,
      soLuongDaDung: 0,
      gioiHanMoiKhach: 1,
      kieuPhanPhoi: 'PUBLIC',
      doiTuongApDung: 'ALL_USERS',
      phamViApDung: 'ALL',
      choPhepDungChungVip: true,
      ngayBatDau: start,
      ngayKetThuc: end,
      trangThai: 'ACTIVE',
      daLuu: false,
      duDieuKienVip: true,
      coTheLuu: true,
    ),
    VoucherModel(
      id: 2,
      maVoucher: 'VIPGOLD200K',
      tenVoucher: 'Đặc quyền thành viên Vàng',
      loaiGiamGia: 'FIXED_AMOUNT',
      giaTriGiam: 200000,
      donToiThieu: 2000000,
      soLuongDaDung: 0,
      gioiHanMoiKhach: 1,
      kieuPhanPhoi: 'PUBLIC',
      doiTuongApDung: 'VIP_TIER',
      hangVipToiThieuId: 3,
      hangVipToiThieuTen: 'Vàng',
      phamViApDung: 'ALL',
      choPhepDungChungVip: true,
      ngayBatDau: start,
      ngayKetThuc: end,
      trangThai: 'ACTIVE',
      daLuu: false,
      duDieuKienVip: false,
      coTheLuu: false,
    ),
  ];
}

Future<void> _pumpHomeFrames(WidgetTester tester, [int millis = 350]) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(Duration(milliseconds: millis));
}

Widget _buildHomeHarness({
  required List<RoomModel> rooms,
  required List<LocationModel> locations,
  Size surfaceSize = const Size(390, 844),
  List<RoomSearchQuery>? pushedSearchQueries,
  List<int>? pushedRoomIds,
}) {
  final roomProvider = RoomProvider(
    roomService: _FakeRoomService(
      rooms: rooms,
      businessTypes: const [
        BusinessTypeModel(id: 1, tenLoai: 'Căn hộ'),
        BusinessTypeModel(id: 3, tenLoai: 'Biệt thự'),
        BusinessTypeModel(id: 4, tenLoai: 'Khách sạn'),
        BusinessTypeModel(id: 5, tenLoai: 'Homestay'),
      ],
    ),
  );
  final locationProvider = LocationProvider(
    locationService: _FakeLocationService(locations: locations),
  );
  final favoriteProvider = FavoriteProvider(
    favoriteService: _FakeFavoriteService(),
  );
  final notificationProvider = NotificationProvider(
    notificationService: _FakeNotificationService(),
  );
  final vipProvider = VipProvider(
    vipService: _FakeVipService(tiers: _sampleVipTiers()),
  );
  final voucherProvider = VoucherProvider(
    voucherService: _FakeVoucherService(initialVouchers: _sampleVouchers()),
  );

  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(
        path: '/home',
        builder: (_, _) => MediaQuery(
          data: MediaQueryData(size: surfaceSize),
          child: const HomeScreen(),
        ),
        routes: [
          GoRoute(
            path: 'search-results',
            builder: (context, state) {
              final query = state.extra is RoomSearchQuery
                  ? state.extra as RoomSearchQuery
                  : const RoomSearchQuery();
              pushedSearchQueries?.add(query);
              return Scaffold(
                appBar: AppBar(title: const Text('RESULTS_ROUTE')),
                body: Center(
                  child: Text(
                    'loaiHinh=${query.loaiHinhId};viTri=${query.viTriId};label=${query.locationLabel}',
                  ),
                ),
              );
            },
          ),
          GoRoute(
            path: 'room/:id',
            builder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              pushedRoomIds?.add(id);
              return Scaffold(
                appBar: AppBar(title: const Text('ROOM_DETAIL_ROUTE')),
                body: Center(child: Text('roomId=$id')),
              );
            },
          ),
          GoRoute(
            path: 'vip',
            builder: (_, _) =>
                const Scaffold(body: Center(child: Text('VIP_ROUTE'))),
          ),
          GoRoute(
            path: 'vouchers',
            builder: (_, _) =>
                const Scaffold(body: Center(child: Text('VOUCHERS_ROUTE'))),
          ),
        ],
      ),
    ],
  );

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
      ChangeNotifierProvider<LocationProvider>.value(value: locationProvider),
      ChangeNotifierProvider<RoomProvider>.value(value: roomProvider),
      ChangeNotifierProvider<FavoriteProvider>.value(value: favoriteProvider),
      ChangeNotifierProvider<NotificationProvider>.value(
        value: notificationProvider,
      ),
      ChangeNotifierProvider<VipProvider>.value(value: vipProvider),
      ChangeNotifierProvider<VoucherProvider>.value(value: voucherProvider),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Chuẩn hóa tiền tệ VNĐ & tên loại hình tiếng Việt', () {
    test('formatVnd và formatCompactVnd sử dụng đơn vị VNĐ nhất quán', () {
      expect(formatVnd(1250000), '1.250.000 VNĐ');
      expect(formatVnd(0), '0 VNĐ');
      expect(formatVnd(950000).contains('₫'), isFalse);

      expect(formatCompactVnd(850), '850 VNĐ');
      expect(formatCompactVnd(550000), '550k');
      expect(formatCompactVnd(1200000), '1,2M');
    });

    test('formatAccommodationTypeLabel chuyển đúng sang tiếng Anh', () {
      expect(
        formatAccommodationTypeLabel(rawName: 'Nhà dân', categoryId: 4),
        'Homestay',
      );
      expect(
        formatAccommodationTypeLabel(rawName: 'Nghỉ dưỡng', categoryId: 6),
        'Resort',
      );
      expect(
        formatAccommodationTypeLabel(rawName: 'Khách sạn', categoryId: 1),
        'Hotel',
      );
      expect(formatAccommodationTypeLabel(categoryId: 1), 'Apartment');
      expect(formatAccommodationTypeLabel(), 'Stay');
    });
  });

  group('Thành phần UI Trang chủ Stayly', () {
    testWidgets(
      'HomeFeaturedLocationCard chỉ hiển thị ảnh và tên địa điểm, không phụ đề/huy hiệu',
      (tester) async {
        final location = _sampleLocations().first;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  height: 172,
                  child: HomeFeaturedLocationCard(
                    location: location,
                    isSelected: true,
                    onTap: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Vịnh Hạ Long'), findsOneWidget);
        expect(find.text('Quảng Ninh'), findsNothing);
        expect(find.textContaining('chỗ ở'), findsNothing);
        expect(find.textContaining('12'), findsNothing);
        expect(find.byIcon(Icons.check_rounded), findsNothing);
      },
    );

    testWidgets('HomeCategoryStrip hiển thị SVG và nhãn tiếng Anh chuẩn', (
      tester,
    ) async {
      int? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeCategoryStrip(
              selectedCategoryId: null,
              onSelect: (id) => selected = id,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(StaylySvgIcon), findsWidgets);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Hotel'), findsOneWidget);
      expect(find.text('Apartment'), findsOneWidget);
      expect(find.text('House'), findsOneWidget);
      expect(find.text('Homestay'), findsOneWidget);
      expect(find.text('Nhà dân'), findsNothing);
      expect(find.text('Khách sạn'), findsNothing);

      await tester.tap(find.text('Homestay'));
      await tester.pump();
      expect(selected, 5);
    });

    testWidgets(
      'HomeRoomCard ẩn/hiện nút yêu thích theo showFavoriteButton và dùng VNĐ',
      (tester) async {
        final room = _sampleRooms().first;

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>(
                create: (_) => AuthProvider(),
              ),
              ChangeNotifierProvider<FavoriteProvider>(
                create: (_) =>
                    FavoriteProvider(favoriteService: _FakeFavoriteService()),
              ),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      HomeRoomCard(
                        room: room,
                        categoryLabel: 'Khách sạn',
                        showFavoriteButton: false,
                        isCompactHorizontal: true,
                        onTap: () {},
                      ),
                      HomeRoomCard(
                        room: room,
                        categoryLabel: 'Khách sạn',
                        showFavoriteButton: true,
                        onTap: () {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(FavoriteButton), findsOneWidget);
        expect(find.textContaining('1.850.000 VNĐ'), findsNWidgets(2));
        expect(find.textContaining('₫'), findsNothing);
        expect(find.textContaining('4.9'), findsNWidgets(2));
        expect(find.textContaining('(24)'), findsOneWidget);
      },
    );
  });

  group(
    'HomeScreen tích hợp luồng khám phá, showcase VIP/Voucher, Back to Top & responsive',
    () {
      for (final size in const [
        Size(360, 740),
        Size(412, 915),
        Size(800, 1024),
      ]) {
        testWidgets(
          'HomeScreen hiển thị không overflow trên ${size.width.toInt()}x${size.height.toInt()}',
          (tester) async {
            await tester.binding.setSurfaceSize(size);
            addTearDown(() => tester.binding.setSurfaceSize(null));

            await tester.pumpWidget(
              _buildHomeHarness(
                rooms: _sampleRooms(),
                locations: _sampleLocations(),
                surfaceSize: size,
              ),
            );
            await _pumpHomeFrames(tester);

            expect(tester.takeException(), isNull);
            expect(find.text('Danh Mục Lưu Trú'), findsOneWidget);
            expect(find.text('Điểm nổi bật'), findsOneWidget);
            expect(find.text('Phòng được đề xuất'), findsOneWidget);
            expect(find.text('Xem tất cả'), findsNothing);
            expect(find.text('Gợi ý phổ biến'), findsNothing);

            await tester.dragUntilVisible(
              find.text('Voucher ưu đãi Stayly'),
              find.byType(CustomScrollView).first,
              const Offset(0, -320),
            );
            await _pumpHomeFrames(tester, 150);

            expect(tester.takeException(), isNull);
            expect(find.text('Hạng thành viên VIP'), findsOneWidget);
            expect(find.text('Voucher ưu đãi Stayly'), findsOneWidget);
            expect(find.textContaining('₫'), findsNothing);
          },
        );
      }

      testWidgets(
        'Chạm danh mục mở Kết quả theo loai_hinh_id, chạm điểm nổi bật mở Kết quả theo id_vi_tri',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(390, 844));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          final pushedQueries = <RoomSearchQuery>[];
          await tester.pumpWidget(
            _buildHomeHarness(
              rooms: _sampleRooms(),
              locations: _sampleLocations(),
              pushedSearchQueries: pushedQueries,
            ),
          );
          await _pumpHomeFrames(tester);

          await tester.tap(
            find.descendant(
              of: find.byType(HomeCategoryStrip),
              matching: find.text('Hotel'),
            ),
          );
          await _pumpHomeFrames(tester, 150);
          expect(find.text('RESULTS_ROUTE'), findsOneWidget);
          expect(pushedQueries.last.loaiHinhId, 4);
          expect(pushedQueries.last.viTriId, isNull);

          await tester.pageBack();
          await _pumpHomeFrames(tester, 150);

          await tester.tap(
            find.descendant(
              of: find.byType(HomeFeaturedLocationCard),
              matching: find.text('Vịnh Hạ Long'),
            ),
          );
          await _pumpHomeFrames(tester, 150);
          expect(find.text('RESULTS_ROUTE'), findsOneWidget);
          expect(pushedQueries.last.viTriId, 1);
          expect(pushedQueries.last.loaiHinhId, isNull);
          expect(pushedQueries.last.locationLabel, isNotNull);
        },
      );

      testWidgets(
        'Danh mục lưu trú tiếng Anh, Điểm nổi bật bấm được, Phòng đề xuất vuốt ngang 1 ảnh + lượt đặt, VIP & Voucher hoạt động',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(390, 844));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          final pushedQueries = <RoomSearchQuery>[];
          final pushedRoomIds = <int>[];
          await tester.pumpWidget(
            _buildHomeHarness(
              rooms: _sampleRooms(),
              locations: _sampleLocations(),
              pushedSearchQueries: pushedQueries,
              pushedRoomIds: pushedRoomIds,
            ),
          );
          await _pumpHomeFrames(tester);

          expect(find.byIcon(Icons.tune_rounded), findsNothing);
          expect(find.text('Bộ lọc'), findsNothing);

          final categoryStrip = find.byType(HomeCategoryStrip);
          for (final label in const [
            'Apartment',
            'Villa',
            'Hotel',
            'Homestay',
          ]) {
            expect(
              find.descendant(of: categoryStrip, matching: find.text(label)),
              findsOneWidget,
            );
          }
          expect(
            find.descendant(
              of: categoryStrip,
              matching: find.text('Khách sạn'),
            ),
            findsNothing,
          );
          expect(
            find.descendant(of: categoryStrip, matching: find.text('All')),
            findsNothing,
          );
          expect(
            find.descendant(of: categoryStrip, matching: find.byType(InkWell)),
            findsWidgets,
          );

          final locationCards = find.byType(HomeFeaturedLocationCard);
          expect(locationCards, findsWidgets);
          expect(
            find.descendant(of: locationCards, matching: find.byType(InkWell)),
            findsWidgets,
          );

          final carousel = find.byType(HomeRecommendedCarousel);
          expect(carousel, findsOneWidget);
          expect(
            find.descendant(
              of: carousel,
              matching: find.byType(StaylyHorizontalPhotoStrip),
            ),
            findsNothing,
          );
          expect(find.text('Đạt 4 lượt đặt'), findsOneWidget);
          expect(
            find.descendant(of: carousel, matching: find.text('Hotel')),
            findsWidgets,
          );

          await tester.tap(find.text('Phòng Deluxe Vịnh Hạ Long'));
          await tester.pumpAndSettle();
          expect(find.text('ROOM_DETAIL_ROUTE'), findsOneWidget);
          expect(pushedRoomIds, [101]);

          await tester.pageBack();
          await _pumpHomeFrames(tester, 200);

          await tester.dragUntilVisible(
            find.text('STAYLY10'),
            find.byType(CustomScrollView).first,
            const Offset(0, -320),
          );
          await _pumpHomeFrames(tester, 150);

          expect(find.text('Hạng thành viên VIP'), findsOneWidget);
          expect(find.text('Đồng'), findsOneWidget);
          expect(find.text('Bạc'), findsOneWidget);
          expect(find.text('Voucher ưu đãi Stayly'), findsOneWidget);
          expect(find.text('STAYLY10'), findsOneWidget);

          await tester.tap(find.text('Lưu mã').first);
          await _pumpHomeFrames(tester, 200);
          expect(find.text('Đã lưu'), findsOneWidget);

          await tester.tap(find.text('Xem chi tiết'));
          await tester.pumpAndSettle();
          expect(find.text('VIP_ROUTE'), findsOneWidget);
        },
      );

      testWidgets(
        'Nút Quay lại đầu trang chỉ hiện khi cuộn quá ngưỡng và cuộn mượt về đầu trang',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(390, 844));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          await tester.pumpWidget(
            _buildHomeHarness(
              rooms: _sampleRooms(),
              locations: _sampleLocations(),
            ),
          );
          await _pumpHomeFrames(tester);

          final fabFinder = find.byTooltip('Về đầu trang');
          expect(fabFinder, findsOneWidget);

          AnimatedOpacity getFabOpacity() {
            return tester.widget<AnimatedOpacity>(
              find
                  .ancestor(
                    of: fabFinder,
                    matching: find.byType(AnimatedOpacity),
                  )
                  .first,
            );
          }

          expect(getFabOpacity().opacity, 0.0);

          final scrollView = tester.widget<CustomScrollView>(
            find.byType(CustomScrollView).first,
          );
          final controller = scrollView.controller!;
          expect(controller.offset, 0.0);

          controller.jumpTo(520.0);
          await _pumpHomeFrames(tester, 250);
          expect(getFabOpacity().opacity, 1.0);

          await tester.tap(fabFinder);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump(const Duration(milliseconds: 250));

          expect(controller.offset, 0.0);
          expect(getFabOpacity().opacity, 0.0);
        },
      );

      test(
        'RoomProvider hỗ trợ truy vấn lọc ngày trống, sắp xếp và phân trang loadMoreRooms (TASK 06)',
        () async {
          final rooms = [
            for (var i = 1; i <= 12; i++)
              _buildRoom(
                id: i,
                tenPhong: 'Phòng số $i',
                giaTien: 500000.0 + i * 100000,
                viTriId: 1,
                loaiHinhId: 1,
              ),
          ];
          final fakeService = _FakeRoomService(
            rooms: rooms,
            businessTypes: const [BusinessTypeModel(id: 1, tenLoai: 'Căn hộ')],
            unavailableRoomIdsOnRange: const {2, 4},
          );
          final provider = RoomProvider(roomService: fakeService);

          await provider.fetchRooms(query: const RoomSearchQuery(pageSize: 5));
          expect(provider.rooms.length, 5);
          expect(provider.totalItem, 12);
          expect(provider.hasMore, isTrue);

          await provider.loadMoreRooms();
          expect(provider.rooms.length, 10);
          expect(provider.currentPage, 2);

          await provider.fetchRooms(
            query: RoomSearchQuery(
              checkIn: DateTime(2026, 12, 20),
              checkOut: DateTime(2026, 12, 22),
              tenPhong: 'Phòng số',
              viTriId: 1,
              sort: 'price_desc',
              pageSize: 20,
            ),
          );
          expect(provider.rooms.any((r) => r.id == 2 || r.id == 4), isFalse);
          expect(provider.rooms.first.id, 12);
          expect(fakeService.capturedQueries.last.tenPhong, 'Phòng số');
          expect(fakeService.capturedQueries.last.viTriId, 1);
        },
      );
    },
  );
}
