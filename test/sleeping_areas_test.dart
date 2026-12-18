import 'package:app_stayly/models/host/host_room_payload.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/host/host_room_provider.dart';
import 'package:app_stayly/screens/host/host_sleeping_areas_screen.dart';
import 'package:app_stayly/services/room_service.dart';
import 'package:app_stayly/widgets/room/room_amenities_section.dart';
import 'package:app_stayly/widgets/room/room_info_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

List<Map<String, dynamic>> _familyOfSevenAreas() => [
  {
    'id': 1,
    'ten_khu_vuc': 'Phòng ngủ 1',
    'loai_khu_vuc': 'PHONG_NGU',
    'co_phong_tam_rieng': true,
    'thu_tu': 1,
    'GiuongKhuVuc': [
      {'id': 1, 'loai_giuong': 'KING', 'so_luong': 1},
    ],
  },
  {
    'id': 2,
    'ten_khu_vuc': 'Phòng ngủ 2',
    'loai_khu_vuc': 'PHONG_NGU',
    'co_phong_tam_rieng': false,
    'thu_tu': 2,
    'GiuongKhuVuc': [
      {'id': 2, 'loai_giuong': 'QUEEN', 'so_luong': 1},
    ],
  },
  {
    'id': 3,
    'ten_khu_vuc': 'Phòng ngủ 3',
    'loai_khu_vuc': 'PHONG_NGU',
    'co_phong_tam_rieng': false,
    'thu_tu': 3,
    'GiuongKhuVuc': [
      {'id': 3, 'loai_giuong': 'SINGLE', 'so_luong': 2},
    ],
  },
  {
    'id': 4,
    'ten_khu_vuc': 'Phòng khách',
    'loai_khu_vuc': 'PHONG_KHACH',
    'co_phong_tam_rieng': false,
    'thu_tu': 4,
    'GiuongKhuVuc': [
      {'id': 4, 'loai_giuong': 'SOFA_BED', 'so_luong': 1},
    ],
  },
];

Map<String, dynamic> _roomJson({
  required int loaiHinhId,
  required String tenLoai,
  bool hoTroLoaiPhong = false,
  List<Map<String, dynamic>> areas = const [],
  Map<String, dynamic> extra = const {},
}) => {
  'id': 9,
  'ten_phong': 'Chỗ ở thử nghiệm',
  'khach': 7,
  'phong_ngu': 3,
  'giuong': 5,
  'phong_tam': 2,
  'gia_tien': 3000000,
  'vi_tri_Id': 1,
  'host_id': 3,
  'loai_hinh_id': loaiHinhId,
  'trang_thai': 'approved',
  'createdAt': '2026-01-01T00:00:00.000Z',
  'updatedAt': '2026-01-01T00:00:00.000Z',
  'LoaiHinhKinhDoanh': {
    'id': loaiHinhId,
    'ten_loai': tenLoai,
    'ho_tro_loai_phong': hoTroLoaiPhong,
  },
  'KhuVucNgu': areas,
  ...extra,
};

RoomModel _villa({List<Map<String, dynamic>>? areas}) => RoomModel.fromJson(
  _roomJson(
    loaiHinhId: 3,
    tenLoai: 'Villa',
    areas: areas ?? _familyOfSevenAreas(),
    extra: {
      'dien_tich': '250.00',
      'so_tang': 2,
      'ho_boi': true,
      'ho_boi_rieng': true,
    },
  ),
);

class _FakeRoomService extends RoomService {
  _FakeRoomService(this.room);

  RoomModel room;
  List<SleepingAreaModel>? savedAreas;

  @override
  Future<RoomModel> getRoomById(int roomId) async => room;

  @override
  Future<List<SleepingAreaModel>> replaceSleepingAreas({
    required int roomId,
    required List<SleepingAreaModel> areas,
  }) async {
    savedAreas = areas;
    return areas;
  }
}

Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  group('Model – thông tin chỗ ở & bố trí giường', () {
    test('RoomModel đọc diện tích, số tầng, hồ bơi riêng và KhuVucNgu', () {
      final room = _villa();

      expect(room.dienTich, 250);
      expect(room.soTang, 2);
      expect(room.viTriTang, isNull);
      expect(room.hoBoiRieng, isTrue);
      expect(room.chuNhaOCung, isFalse);
      expect(room.khuVucNgu, hasLength(4));
      expect(room.khuVucNgu.first.tenKhuVuc, 'Phòng ngủ 1');
      expect(room.khuVucNgu.first.coPhongTamRieng, isTrue);
      expect(room.khuVucNgu.first.giuong.single.label, '1 giường King');
      expect(room.khuVucNgu.first.giuong.single.sizeLabel, '180×200 cm');
      expect(room.khuVucNgu[2].giuong.single.label, '2 giường đơn');
      expect(room.suggestedCapacity, 7);
    });

    test('dữ liệu cũ không có field mới vẫn parse an toàn', () {
      final room = RoomModel.fromJson(
        _roomJson(loaiHinhId: 1, tenLoai: 'Apartment'),
      );
      expect(room.dienTich, isNull);
      expect(room.hoBoiRieng, isFalse);
      expect(room.khuVucNgu, isEmpty);
      expect(room.suggestedCapacity, 0);
    });

    test('RoomTypeModel.phongTamRieng mặc định true, đọc được false', () {
      final base = {
        'id': 1,
        'ten_loai_phong': 'Phòng Hoa Mai',
        'gia_tien': 500000,
      };
      expect(RoomTypeModel.fromJson(base).phongTamRieng, isTrue);
      expect(
        RoomTypeModel.fromJson({...base, 'phong_tam_rieng': 0}).phongTamRieng,
        isFalse,
      );
    });

    test('SleepingAreaModel.toJson khớp body PUT /room/:id/sleeping-areas', () {
      final area = _villa().khuVucNgu.first;
      expect(area.toJson(), {
        'ten_khu_vuc': 'Phòng ngủ 1',
        'loai_khu_vuc': 'PHONG_NGU',
        'co_phong_tam_rieng': true,
        'giuong': [
          {'loai_giuong': 'KING', 'so_luong': 1},
        ],
      });
    });

    test(
      'HostRoomPayload gửi field mới; giá trị trống gửi chuỗi rỗng để xóa',
      () {
        const payload = HostRoomPayload(
          tenPhong: 'Villa',
          khach: 7,
          phongNgu: 3,
          giuong: 5,
          phongTam: 2,
          moTa: 'Mô tả',
          giaTien: 3000000,
          mayGiat: true,
          banLa: false,
          tiVi: true,
          dieuHoa: true,
          wifi: true,
          bep: true,
          doXe: true,
          hoBoi: true,
          idViTri: 1,
          loaiHinhId: 3,
          dienTich: 250.5,
          soTang: 2,
          hoBoiRieng: true,
        );
        final fields = payload.toMultipartFields();
        expect(fields['dien_tich'], '250.5');
        expect(fields['so_tang'], '2');
        expect(fields['vi_tri_tang'], '');
        expect(fields['ho_boi_rieng'], 'true');
        expect(fields['chu_nha_o_cung'], 'false');
      },
    );
  });

  group('Trang chi tiết – hiển thị theo loại hình', () {
    testWidgets(
      'Villa: nhãn toàn căn, bố trí giường từng phòng, hồ bơi riêng',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 4000);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _host(RoomInfoSection(room: _villa(), isLoadingHost: false)),
        );

        expect(find.text('Toàn bộ biệt thự · 2 tầng · 250 m²'), findsOneWidget);
        expect(find.text('Phòng ngủ 1'), findsOneWidget);
        expect(find.text('1 giường King · 180×200 cm'), findsOneWidget);
        expect(find.text('Phòng tắm riêng'), findsOneWidget);
        expect(find.text('Phòng khách'), findsOneWidget);
        expect(find.text('1 sofa giường'), findsOneWidget);
        expect(find.text('Hồ bơi riêng'), findsOneWidget);
      },
    );

    testWidgets('Apartment: hiển thị tầng của căn và hồ bơi dùng chung', (
      tester,
    ) async {
      final apartment = RoomModel.fromJson(
        _roomJson(
          loaiHinhId: 1,
          tenLoai: 'Apartment',
          extra: {'dien_tich': 65, 'vi_tri_tang': 12, 'ho_boi': true},
        ),
      );
      await tester.pumpWidget(
        _host(RoomInfoSection(room: apartment, isLoadingHost: false)),
      );

      expect(find.text('Toàn bộ căn hộ · Tầng 12 · 65 m²'), findsOneWidget);
      expect(find.text('Hồ bơi dùng chung'), findsOneWidget);
    });

    testWidgets('Homestay: nêu rõ chủ nhà sống cùng', (tester) async {
      final homestay = RoomModel.fromJson(
        _roomJson(
          loaiHinhId: 5,
          tenLoai: 'Homestay',
          extra: {'chu_nha_o_cung': true},
        ),
      );
      await tester.pumpWidget(
        _host(RoomInfoSection(room: homestay, isLoadingHost: false)),
      );

      expect(find.text('Chủ nhà sống cùng'), findsOneWidget);
    });

    testWidgets(
      'không có dữ liệu thì không hiện câu khẳng định không có căn cứ',
      (tester) async {
        final room = RoomModel.fromJson(
          _roomJson(
            loaiHinhId: 2,
            tenLoai: 'House',
            extra: {'giuong': 0, 'khach': null},
          ),
        );
        await tester.pumpWidget(
          _host(RoomInfoSection(room: room, isLoadingHost: false)),
        );

        expect(find.text('Trang bị giường tiêu chuẩn'), findsNothing);
        expect(find.text('Tiện nghi vệ sinh khép kín'), findsNothing);
        expect(find.text('3 phòng ngủ'), findsWidgets);
      },
    );

    testWidgets('mục tiện nghi ghi rõ hồ bơi riêng', (tester) async {
      await tester.pumpWidget(_host(RoomAmenitiesSection(room: _villa())));
      expect(find.text('Hồ bơi riêng'), findsOneWidget);
    });
  });

  group('Host – màn Sắp xếp chỗ ngủ', () {
    Future<(_FakeRoomService, HostRoomProvider)> pumpScreen(
      WidgetTester tester,
      RoomModel room,
    ) async {
      tester.view.physicalSize = const Size(1080, 6000);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final service = _FakeRoomService(room);
      final provider = HostRoomProvider(roomService: service);
      await tester.pumpWidget(
        ChangeNotifierProvider<HostRoomProvider>.value(
          value: provider,
          child: const MaterialApp(home: HostSleepingAreasScreen(roomId: 9)),
        ),
      );
      await _pumpFrames(tester);
      return (service, provider);
    }

    testWidgets(
      'nạp cấu hình gia đình 7 người: sức chứa gợi ý 7, không cảnh báo',
      (tester) async {
        await pumpScreen(tester, _villa());

        expect(
          find.text('Sức chứa gợi ý theo giường: 7 khách'),
          findsOneWidget,
        );
        expect(find.textContaining('nhiều hơn'), findsNothing);
      },
    );

    testWidgets(
      'thêm phòng ngủ 1 giường King: gợi ý 2, cảnh báo vì đã khai 7 khách, lưu đúng body',
      (tester) async {
        final (service, _) = await pumpScreen(tester, _villa(areas: const []));

        await tester.tap(find.text('Thêm phòng ngủ'));
        await tester.pump();
        await tester.tap(find.byTooltip('Thêm giường King').first);
        await tester.pump();

        expect(
          find.text('Sức chứa gợi ý theo giường: 2 khách'),
          findsOneWidget,
        );
        expect(find.textContaining('nhiều hơn'), findsOneWidget);

        await tester.tap(find.text('Lưu bố trí chỗ ngủ'));
        await _pumpFrames(tester);

        expect(service.savedAreas, isNotNull);
        expect(service.savedAreas!.single.toJson(), {
          'ten_khu_vuc': 'Phòng ngủ 1',
          'loai_khu_vuc': 'PHONG_NGU',
          'co_phong_tam_rieng': false,
          'giuong': [
            {'loai_giuong': 'KING', 'so_luong': 1},
          ],
        });
      },
    );

    testWidgets('khu vực chưa có giường thì không gọi API', (tester) async {
      final (service, _) = await pumpScreen(tester, _villa(areas: const []));

      await tester.tap(find.text('Thêm phòng ngủ'));
      await tester.pump();
      await tester.tap(find.text('Lưu bố trí chỗ ngủ'));
      await _pumpFrames(tester);

      expect(service.savedAreas, isNull);
      expect(find.textContaining('ít nhất 1 giường'), findsOneWidget);
    });
  });

  group('D5 – tiện ích & không gian mở rộng', () {
    test('RoomModel và HostRoomPayload đọc/gửi 9 cờ mới', () {
      final room = RoomModel.fromJson(
        _roomJson(
          loaiHinhId: 3,
          tenLoai: 'Villa',
          extra: {'tu_lanh': 1, 'bbq': true, 'san_vuon': 'true'},
        ),
      );
      expect(room.tuLanh, isTrue);
      expect(room.bbq, isTrue);
      expect(room.sanVuon, isTrue);
      expect(room.phongAn, isFalse);

      const payload = HostRoomPayload(
        tenPhong: 'Villa',
        khach: 7,
        phongNgu: 3,
        giuong: 5,
        phongTam: 2,
        moTa: 'Mô tả',
        giaTien: 3000000,
        mayGiat: false,
        banLa: false,
        tiVi: false,
        dieuHoa: false,
        wifi: false,
        bep: false,
        doXe: false,
        hoBoi: false,
        idViTri: 1,
        loaiHinhId: 3,
        tuLanh: true,
        sanVuon: true,
      );
      final fields = payload.toMultipartFields();
      expect(fields['tu_lanh'], 'true');
      expect(fields['san_vuon'], 'true');
      expect(fields['bbq'], 'false');
      expect(fields['tien_ich_tre_em'], 'false');
    });

    testWidgets(
      'mục tiện nghi hiện tiện ích mới và không gian của căn nguyên căn',
      (tester) async {
        final villa = RoomModel.fromJson(
          _roomJson(
            loaiHinhId: 3,
            tenLoai: 'Villa',
            extra: {'tu_lanh': true, 'bbq': true, 'san_vuon': true},
          ),
        );
        await tester.pumpWidget(_host(RoomAmenitiesSection(room: villa)));

        expect(find.text('Tủ lạnh'), findsOneWidget);
        expect(find.text('Khu nướng BBQ'), findsOneWidget);
        expect(find.text('Sân vườn'), findsOneWidget);
      },
    );

    testWidgets('khách sạn không hiện các mục không gian của căn nguyên căn', (
      tester,
    ) async {
      final hotel = RoomModel.fromJson(
        _roomJson(
          loaiHinhId: 4,
          tenLoai: 'Hotel',
          hoTroLoaiPhong: true,
          extra: {'tu_lanh': true, 'san_vuon': true},
        ),
      );
      await tester.pumpWidget(_host(RoomAmenitiesSection(room: hotel)));

      expect(find.text('Tủ lạnh'), findsOneWidget);
      expect(find.text('Sân vườn'), findsNothing);
    });
  });

  group('H3 – khách sạn không hiện kết cấu cấp cơ sở', () {
    testWidgets('không hiện số phòng ngủ/giường/phòng tắm của cả khách sạn', (
      tester,
    ) async {
      final hotel = RoomModel.fromJson(
        _roomJson(
          loaiHinhId: 4,
          tenLoai: 'Hotel',
          hoTroLoaiPhong: true,
          extra: {
            'LoaiPhong': [
              {
                'id': 21,
                'ma_phong': 9,
                'ten_loai_phong': 'Deluxe',
                'so_khach_toi_da': 3,
                'so_luong_phong': 4,
                'gia_tien': 900000,
                'trang_thai': 'ACTIVE',
              },
            ],
          },
        ),
      );
      await tester.pumpWidget(
        _host(RoomInfoSection(room: hotel, isLoadingHost: false)),
      );

      expect(find.text('Nơi bạn sẽ ngủ nghỉ'), findsNothing);
      expect(find.textContaining('phòng ngủ'), findsNothing);
      expect(find.textContaining('1 hạng phòng'), findsOneWidget);
    });
  });
}
