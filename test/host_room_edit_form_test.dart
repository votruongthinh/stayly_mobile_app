import 'dart:async';

import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/host/host_room_provider.dart';
import 'package:app_stayly/screens/host/host_room_form_screen.dart';
import 'package:app_stayly/services/room_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

RoomModel _room(
  int id, {
  String name = 'Phòng',
  int loaiHinhId = 1,
  bool hotel = false,
  List<Map<String, dynamic>> roomTypes = const [],
}) => RoomModel.fromJson({
  'id': id,
  'ten_phong': name,
  'khach': 4,
  'phong_ngu': 2,
  'giuong': 2,
  'phong_tam': 1,
  'mo_ta': 'Mô tả $name',
  'gia_tien': 900000,
  'vi_tri_Id': 7,
  'host_id': 3,
  'loai_hinh_id': loaiHinhId,
  'trang_thai': 'approved',
  'createdAt': '2026-01-01T00:00:00.000Z',
  'updatedAt': '2026-01-01T00:00:00.000Z',
  'ViTri': {'id': 7, 'ten_vi_tri': 'Hội An', 'tinh_thanh': 'Quảng Nam'},
  'LoaiHinhKinhDoanh': {
    'id': loaiHinhId,
    'ten_loai': hotel ? 'Hotel' : 'Apartment',
    'ho_tro_loai_phong': hotel,
  },
  'LoaiPhong': roomTypes,
});

Map<String, dynamic> _roomType(
  int id, {
  required int qty,
  required int guests,
}) => {
  'id': id,
  'ma_phong': 9,
  'ten_loai_phong': 'Hạng $id',
  'so_khach_toi_da': guests,
  'so_luong_phong': qty,
  'gia_tien': 800000,
  'trang_thai': 'ACTIVE',
};

/// Service giả: mỗi phòng trả về qua một Completer để điều khiển thứ tự phản hồi.
class _FakeRoomService extends RoomService {
  final Map<int, Completer<RoomModel>> pending = {};
  final Map<int, RoomModel> rooms = {};
  final Set<int> failing = {};

  @override
  Future<RoomModel> getRoomById(int roomId) {
    if (failing.contains(roomId)) {
      return Future.error(const RoomException('Lỗi máy chủ'));
    }
    if (rooms.containsKey(roomId)) return Future.value(rooms[roomId]!);
    return (pending[roomId] ??= Completer<RoomModel>()).future;
  }

  @override
  Future<List<RoomTypeModel>> getRoomTypes(
    int roomId, {
    bool includeInactive = false,
  }) async => rooms[roomId]?.loaiPhongs ?? const [];

  @override
  Future<List<BusinessTypeModel>> getBusinessTypes() async => const [
    BusinessTypeModel(id: 1, tenLoai: 'Apartment'),
    BusinessTypeModel(id: 4, tenLoai: 'Hotel', hoTroLoaiPhong: true),
  ];
}

Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

Future<void> _pumpForm(
  WidgetTester tester,
  HostRoomProvider provider, {
  int roomId = 9,
}) async {
  tester.view.physicalSize = const Size(1080, 7000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ChangeNotifierProvider<HostRoomProvider>.value(
      value: provider,
      child: MaterialApp(home: HostRoomFormScreen(roomId: roomId)),
    ),
  );
  await _pumpFrames(tester);
}

void main() {
  group('E1 – tải chi tiết phòng theo đúng roomId', () {
    test('phản hồi cũ trả về muộn không ghi đè phòng đang mở', () async {
      final service = _FakeRoomService();
      final provider = HostRoomProvider(roomService: service);

      final first = provider.fetchRoomDetail(1);
      final second = provider.fetchRoomDetail(2);
      service.pending[2]!.complete(_room(2, name: 'Phòng B'));
      await second;
      service.pending[1]!.complete(_room(1, name: 'Phòng A'));
      await first;

      expect(provider.selectedRoom?.id, 2);
      expect(provider.selectedRoom?.tenPhong, 'Phòng B');
      expect(provider.isLoadingDetail, isFalse);
    });

    test('gọi lại cùng phòng khi đang tải thì chờ chung một lần tải', () async {
      final service = _FakeRoomService();
      final provider = HostRoomProvider(roomService: service);

      final a = provider.fetchRoomDetail(5);
      final b = provider.fetchRoomDetail(5);
      service.pending[5]!.complete(_room(5, name: 'Phòng E'));
      await Future.wait([a, b]);

      expect(provider.selectedRoom?.tenPhong, 'Phòng E');
    });

    test('tải lỗi thì không giữ lại phòng khác làm selectedRoom', () async {
      final service = _FakeRoomService()
        ..rooms[1] = _room(1, name: 'Phòng A')
        ..failing.add(2);
      final provider = HostRoomProvider(roomService: service);

      await provider.fetchRoomDetail(1);
      await provider.fetchRoomDetail(2);

      expect(provider.selectedRoom, isNull);
      expect(provider.detailErrorMessage, 'Lỗi máy chủ');
    });
  });

  group('E2/E3 – form chỉnh sửa không hiện dữ liệu sai', () {
    testWidgets('tải lỗi: hiện thông báo + Thử lại, không hiện form trắng', (
      tester,
    ) async {
      final service = _FakeRoomService()
        ..rooms[1] = _room(1, name: 'Phòng A')
        ..failing.add(9);
      final provider = HostRoomProvider(roomService: service);
      await provider.fetchRoomDetail(1);

      await _pumpForm(tester, provider);

      expect(find.text('Phòng A'), findsNothing);
      expect(find.text('Lưu thay đổi'), findsNothing);
      expect(find.text('Thử lại'), findsOneWidget);
      expect(find.textContaining('Lỗi máy chủ'), findsOneWidget);
    });

    testWidgets('tải thành công: điền đúng tên phòng và giữ địa điểm hiện tại', (
      tester,
    ) async {
      final service = _FakeRoomService()..rooms[9] = _room(9, name: 'Căn hộ C');
      final provider = HostRoomProvider(roomService: service);

      await _pumpForm(tester, provider);

      expect(find.text('Căn hộ C'), findsOneWidget);
      expect(find.text('Hội An, Quảng Nam'), findsOneWidget);
    });
  });

  group('H1 – sức chứa của chỗ nghỉ đặt theo hạng phòng', () {
    testWidgets(
      'khách sạn: thay ô Số khách/Phòng ngủ/Giường bằng tóm tắt hạng phòng',
      (tester) async {
        final service = _FakeRoomService()
          ..rooms[9] = _room(
            9,
            name: 'Khách sạn K',
            loaiHinhId: 4,
            hotel: true,
            roomTypes: [
              _roomType(21, qty: 4, guests: 2),
              _roomType(22, qty: 2, guests: 4),
            ],
          );
        final provider = HostRoomProvider(roomService: service);

        await _pumpForm(tester, provider);

        expect(find.text('Số khách *'), findsNothing);
        expect(find.text('Phòng ngủ *'), findsNothing);
        expect(
          find.text('2 hạng phòng · 6 phòng · tối đa 4 khách/phòng'),
          findsOneWidget,
        );
      },
    );

    testWidgets('căn hộ: vẫn nhập Số khách/Phòng ngủ như cũ', (tester) async {
      final service = _FakeRoomService()..rooms[9] = _room(9, name: 'Căn hộ C');
      final provider = HostRoomProvider(roomService: service);

      await _pumpForm(tester, provider);

      expect(find.text('Số khách *'), findsOneWidget);
      expect(find.text('Phòng ngủ *'), findsOneWidget);
    });
  });
}
