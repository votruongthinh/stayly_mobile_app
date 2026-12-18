import 'package:app_stayly/core/config/stayly_map_config.dart';
import 'package:app_stayly/core/utils/geohash.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/room/room_provider.dart';
import 'package:app_stayly/screens/map/room_map_screen.dart';
import 'package:app_stayly/services/room_service.dart';
import 'package:app_stayly/widgets/room/room_location_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';

RoomModel _room(int id, {Object? lat, Object? lng}) => RoomModel.fromJson({
  'id': id,
  'ten_phong': 'Phòng $id',
  'gia_tien': '500000',
  'vi_do': ?lat,
  'kinh_do': ?lng,
});

class _FakeRoomService extends RoomService {
  final List<({int? viTriId, double? minPrice, int? page, int? pageSize})>
  calls = [];
  late Future<RoomPageResult> Function(int? viTriId) handler;

  @override
  Future<RoomPageResult> searchRoomsPage(
    RoomSearchQuery query, {
    int? page,
    int? pageSize,
  }) {
    calls.add((
      viTriId: query.viTriId,
      minPrice: query.minPrice,
      page: page,
      pageSize: pageSize,
    ));
    return handler(query.viTriId);
  }
}

RoomPageResult _page(List<RoomModel> items) => RoomPageResult(
  items: items,
  totalItem: items.length,
  totalPage: 1,
  page: 1,
  pageSize: 100,
);

void main() {
  group('encodeGeohash', () {
    test('khớp giá trị chuẩn của thuật toán geohash', () {
      expect(encodeGeohash(57.64911, 10.40744, 11), 'u4pruydqqvj');
      expect(encodeGeohash(0, 0, 5), 's0000');
      expect(encodeGeohash(-90, -180, 3), '000');
    });

    test(
      'hai điểm gần nhau chung tiền tố, hai thành phố khác nhau thì không',
      () {
        final daLat1 = encodeGeohash(11.9404, 108.4583, 6);
        final daLat2 = encodeGeohash(11.9410, 108.4590, 6);
        final hcm = encodeGeohash(10.7769, 106.7009, 6);
        expect(daLat1.substring(0, 5), daLat2.substring(0, 5));
        expect(daLat1.substring(0, 3), isNot(hcm.substring(0, 3)));
      },
    );
  });

  test('geohashPrecisionForZoom tăng theo mức zoom', () {
    expect(geohashPrecisionForZoom(5.5), 3);
    expect(geohashPrecisionForZoom(8), 4);
    expect(geohashPrecisionForZoom(12), 5);
    expect(geohashPrecisionForZoom(14), 6);
    expect(geohashPrecisionForZoom(15), 7);
    expect(geohashPrecisionForZoom(18), 7);
  });

  group('clusterRoomsByGeohash', () {
    final rooms = [
      _room(1, lat: '11.94040000', lng: '108.45830000'),
      _room(2, lat: 11.9410, lng: 108.4590),
      _room(3, lat: 10.7769, lng: 106.7009),
      _room(4),
    ];

    test('zoom xa gom phòng cùng thành phố, bỏ qua phòng không có tọa độ', () {
      final clusters = clusterRoomsByGeohash(rooms, 4);
      expect(clusters, hasLength(2));
      final daLat = clusters.firstWhere((c) => c.rooms.length == 2);
      expect(daLat.rooms.map((r) => r.id), [1, 2]);
      expect(daLat.latitude, closeTo((11.9404 + 11.9410) / 2, 1e-9));
      expect(daLat.longitude, closeTo((108.4583 + 108.4590) / 2, 1e-9));
      expect(clusters.firstWhere((c) => c.isSingle).rooms.single.id, 3);
    });

    test('zoom gần tách từng phòng, phòng trùng một điểm vẫn chung cụm', () {
      expect(clusterRoomsByGeohash(rooms, 7), hasLength(3));
      final stacked = clusterRoomsByGeohash([
        _room(5, lat: 12.2388, lng: 109.1967),
        _room(6, lat: 12.2388, lng: 109.1967),
      ], 7);
      expect(stacked.single.rooms, hasLength(2));
    });
  });

  group('RoomProvider.fetchMapRooms', () {
    late _FakeRoomService service;
    late RoomProvider provider;

    setUp(() {
      service = _FakeRoomService();
      provider = RoomProvider(roomService: service);
    });

    test(
      'dùng đúng bộ lọc tìm kiếm, pageSize 100, không đụng danh sách Home',
      () async {
        service.handler = (_) async =>
            _page([_room(1, lat: 11.94, lng: 108.45)]);

        await provider.fetchMapRooms(
          const RoomSearchQuery(viTriId: 3, minPrice: 300000, pageSize: 10),
        );

        expect(service.calls.single, (
          viTriId: 3,
          minPrice: 300000.0,
          page: 1,
          pageSize: 100,
        ));
        expect(provider.mapRooms.single.id, 1);
        expect(provider.hasLoadedMap, isTrue);
        expect(provider.isLoadingMap, isFalse);
        expect(provider.rooms, isEmpty);
        expect(provider.hasLoaded, isFalse);
      },
    );

    test('cùng bộ lọc không gọi lại, forceRefresh thì gọi lại', () async {
      service.handler = (_) async => _page(const []);
      const query = RoomSearchQuery(viTriId: 3);

      await provider.fetchMapRooms(query);
      await provider.fetchMapRooms(query);
      expect(service.calls, hasLength(1));

      await provider.fetchMapRooms(query, forceRefresh: true);
      expect(service.calls, hasLength(2));
    });

    test('đổi bộ lọc thì kết quả trễ của lần tìm cũ bị bỏ qua', () async {
      final responses = <int?, Future<RoomPageResult>>{
        1: Future.delayed(
          const Duration(milliseconds: 20),
          () => _page([_room(10, lat: 21.02, lng: 105.85)]),
        ),
        2: Future.value(_page([_room(20, lat: 16.05, lng: 108.20)])),
      };
      service.handler = (viTriId) => responses[viTriId]!;

      final first = provider.fetchMapRooms(const RoomSearchQuery(viTriId: 1));
      await provider.fetchMapRooms(const RoomSearchQuery(viTriId: 2));
      await first;

      expect(provider.mapRooms.single.id, 20);
      expect(provider.isLoadingMap, isFalse);
    });

    test('lỗi API hiện thông báo tiếng Việt', () async {
      service.handler = (_) async =>
          throw const RoomException('Mất kết nối máy chủ.');

      await provider.fetchMapRooms(const RoomSearchQuery());

      expect(provider.mapErrorMessage, 'Mất kết nối máy chủ.');
      expect(provider.isLoadingMap, isFalse);
      expect(provider.hasLoadedMap, isFalse);
    });
  });

  group('Cấu hình bản đồ đa nguồn & nghiệp vụ tọa độ / giá Khách sạn', () {
    test(
      'StaylyMapConfig không dùng tile.openstreetmap.org, CARTO hay com.example và có fallbackUrl + evictErrorTileStrategy',
      () {
        for (final style in StaylyMapLayerStyle.values) {
          expect(style.urlTemplate, isNot(contains('tile.openstreetmap.org')));
          expect(style.urlTemplate, isNot(contains('cartocdn.com')));
          expect(style.fallbackUrl, isNot(contains('tile.openstreetmap.org')));
          expect(style.fallbackUrl, isNot(contains('cartocdn.com')));
          expect(style.fallbackUrl, isNot(equals(style.urlTemplate)));

          final layer = buildStaylyTileLayer(style: style);
          expect(layer.urlTemplate, style.urlTemplate);
          expect(layer.fallbackUrl, style.fallbackUrl);
          expect(
            layer.evictErrorTileStrategy,
            isNot(EvictErrorTileStrategy.none),
          );
          expect(
            layer.tileProvider.headers['User-Agent'],
            contains('vn.stayly.app'),
          );
          expect(
            layer.tileProvider.headers['User-Agent'],
            isNot(contains('com.example')),
          );
        }
      },
    );

    test(
      'RoomModel phân biệt tọa độ chính xác vs ước lượng từ ViTri và tính giá hiệu lực của Khách sạn',
      () {
        final exactRoom = RoomModel.fromJson({
          'id': 4,
          'ten_phong': 'Golden Palace Premier',
          'gia_tien': 1500000,
          'vi_do': 10.215,
          'kinh_do': 103.959,
          'ViTri': {
            'id': 8,
            'ten_vi_tri': 'Phú Quốc',
            'tinh_thanh': 'Kiên Giang',
            'vi_do_trung_tam': 10.2167,
            'kinh_do_trung_tam': 103.96,
          },
        });
        expect(exactRoom.hasCoordinates, isTrue);
        expect(exactRoom.hasExactCoordinates, isTrue);

        final areaOnlyRoom = RoomModel.fromJson({
          'id': 25,
          'ten_phong': 'Phòng mới chưa ghim tọa độ',
          'gia_tien': 900000,
          'vi_do': null,
          'kinh_do': null,
          'ViTri': {
            'id': 8,
            'ten_vi_tri': 'Phú Quốc',
            'tinh_thanh': 'Kiên Giang',
            'vi_do_trung_tam': 10.2167,
            'kinh_do_trung_tam': 103.96,
          },
        });
        expect(areaOnlyRoom.hasCoordinates, isTrue);
        expect(areaOnlyRoom.hasExactCoordinates, isFalse);

        final hotel = RoomModel.fromJson({
          'id': 22,
          'ten_phong': 'Hyatt Boston',
          'gia_tien': 1000000,
          'loai_hinh_id': 4,
          'LoaiHinhKinhDoanh': {
            'id': 4,
            'ten_loai': 'Hotel',
            'ho_tro_loai_phong': true,
          },
          'LoaiPhong': [
            {
              'id': 1,
              'ma_phong': 22,
              'ten_loai_phong': 'Deluxe Twin',
              'gia_tien': 2600000,
              'trang_thai': 'ACTIVE',
            },
            {
              'id': 2,
              'ma_phong': 22,
              'ten_loai_phong': 'Standard',
              'gia_tien': 1200000,
              'trang_thai': 'ACTIVE',
            },
            {
              'id': 3,
              'ma_phong': 22,
              'ten_loai_phong': 'Old Closed Room',
              'gia_tien': 500000,
              'trang_thai': 'INACTIVE',
            },
          ],
        });
        expect(hotel.effectiveNightlyPrice, 1200000);
      },
    );

    testWidgets(
      'StaylyRoomMapView hiển thị giá hạng phòng Khách sạn, nút điều khiển bản đồ và xử lý 2 phòng trùng tọa độ không lỗi',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 740));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final hotelRoom = RoomModel.fromJson({
          'id': 22,
          'ten_phong': 'Hyatt Boston',
          'gia_tien': 1000000,
          'loai_hinh_id': 4,
          'vi_do': 10.215,
          'kinh_do': 103.959,
          'LoaiHinhKinhDoanh': {
            'id': 4,
            'ten_loai': 'Hotel',
            'ho_tro_loai_phong': true,
          },
          'LoaiPhong': [
            {
              'id': 11,
              'ma_phong': 22,
              'ten_loai_phong': 'Standard',
              'gia_tien': 1200000,
              'trang_thai': 'ACTIVE',
            },
          ],
        });

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StaylyRoomMapView(
                rooms: [hotelRoom],
                isLoading: false,
                hasLoaded: true,
                onOpenRoom: (_) {},
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        expect(tester.takeException(), isNull);
        expect(find.text('1,2M'), findsOneWidget);
        expect(find.byTooltip('Phóng to bản đồ'), findsOneWidget);
        expect(find.byTooltip('Thu nhỏ bản đồ'), findsOneWidget);
        expect(find.byTooltip('Căn giữa các phòng'), findsOneWidget);
        expect(find.byIcon(Icons.layers_outlined), findsOneWidget);

        await tester.tap(find.byIcon(Icons.layers_outlined));
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(find.byTooltip('Phóng to bản đồ'));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(find.byTooltip('Thu nhỏ bản đồ'));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(find.byTooltip('Căn giữa các phòng'));
        await tester.pump(const Duration(milliseconds: 150));
        expect(tester.takeException(), isNull);

        final stacked1 = _room(50, lat: 10.2167, lng: 103.96);
        final stacked2 = _room(51, lat: 10.2167, lng: 103.96);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StaylyRoomMapView(
                rooms: [stacked1, stacked2],
                isLoading: false,
                hasLoaded: true,
                onOpenRoom: (_) {},
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        expect(tester.takeException(), isNull);
        expect(find.text('2'), findsOneWidget);

        await tester.tap(find.text('2'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('2 chỗ ở tại khu vực này'), findsOneWidget);
      },
    );

    testWidgets(
      'RoomLocationSection ghi chú vị trí ước lượng khi phòng chưa có tọa độ riêng',
      (tester) async {
        final areaRoom = RoomModel.fromJson({
          'id': 30,
          'ten_phong': 'Phòng khu vực Phú Quốc',
          'gia_tien': 1200000,
          'vi_do': null,
          'kinh_do': null,
          'ViTri': {
            'id': 8,
            'ten_vi_tri': 'Phú Quốc',
            'tinh_thanh': 'Kiên Giang',
            'quoc_gia': 'Việt Nam',
            'vi_do_trung_tam': 10.2167,
            'kinh_do_trung_tam': 103.96,
          },
        });

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: RoomLocationSection(room: areaRoom),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        expect(tester.takeException(), isNull);
        expect(
          find.text('Vị trí hiển thị ước lượng theo khu vực.'),
          findsOneWidget,
        );
      },
    );
  });
}
