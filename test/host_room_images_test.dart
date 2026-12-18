import 'dart:convert';
import 'dart:typed_data';

import 'package:app_stayly/core/utils/local_storage.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/host/host_room_provider.dart';
import 'package:app_stayly/providers/location/location_provider.dart';
import 'package:app_stayly/screens/host/host_room_form_screen.dart';
import 'package:app_stayly/screens/host/host_room_images_screen.dart';
import 'package:app_stayly/screens/host/host_room_types_screen.dart';
import 'package:app_stayly/services/room_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

http.Response _okJson(Object data, {int statusCode = 200}) {
  return http.Response(
    jsonEncode({'status': 'success', 'statusCode': statusCode, 'data': data}),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

List<Map<String, dynamic>> _sampleImages({int count = 2}) {
  return List.generate(count, (index) {
    final imageId = 101 + index;
    return {
      'ma_phong': 9,
      'ma_hinh_anh': imageId,
      'la_anh_dai_dien': index == 0,
      'thu_tu': index + 1,
      'url_anh': 'https://example.com/room-$imageId.jpg',
    };
  });
}

Map<String, dynamic> _sampleRoom({List<Map<String, dynamic>>? images}) {
  final roomImages = images ?? _sampleImages();
  return {
    'id': 9,
    'ten_phong': 'Căn hộ View Sông',
    'khach': 2,
    'phong_ngu': 1,
    'giuong': 1,
    'phong_tam': 1,
    'mo_ta': 'Gần trung tâm',
    'gia_tien': 1200000,
    'may_giat': true,
    'ban_la': false,
    'ti_vi': true,
    'dieu_hoa': true,
    'wifi': true,
    'bep': true,
    'do_xe': false,
    'ho_boi': false,
    'hinh_anh': roomImages.isNotEmpty ? roomImages.first['url_anh'] : null,
    'vi_tri_Id': 1,
    'host_id': 3,
    'loai_hinh_id': 1,
    'trang_thai': 'approved',
    'ViTri': {
      'id': 1,
      'ten_vi_tri': 'Quận 1',
      'tinh_thanh': 'TP.HCM',
      'quoc_gia': 'Việt Nam',
    },
    'LoaiHinhKinhDoanh': {'id': 1, 'ten_loai': 'Căn hộ'},
    'HinhAnhPhong': roomImages,
    'createdAt': '2026-01-01T00:00:00.000Z',
    'updatedAt': '2026-01-01T00:00:00.000Z',
  };
}

Map<String, dynamic> _sampleRoomType({
  List<int> imageIds = const [901, 902],
  int primaryId = 901,
}) {
  return {
    'id': 12,
    'ma_phong': 9,
    'ten_loai_phong': 'Deluxe',
    'gia_tien': 2000000,
    'so_luong_phong': 2,
    'hinh_anh': 'https://example.com/rt-$primaryId.jpg',
    'trang_thai': 'ACTIVE',
    'HinhAnhLoaiPhong': [
      for (final id in imageIds)
        {
          'ma_loai_phong': 12,
          'ma_hinh_anh': id,
          'la_anh_dai_dien': id == primaryId,
          'thu_tu': id - 900,
          'HinhAnh': {'id': id, 'url_anh': 'https://example.com/rt-$id.jpg'},
        },
    ],
  };
}

Map<String, dynamic> _sampleHotel({Map<String, dynamic>? roomType}) {
  return {
    ..._sampleRoom(),
    'loai_hinh_id': 4,
    'LoaiHinhKinhDoanh': {
      'id': 4,
      'ten_loai': 'Khách sạn',
      'ho_tro_loai_phong': true,
    },
    'LoaiPhong': [roomType ?? _sampleRoomType()],
  };
}

http.Response? _refreshTokenResponse(String path) {
  if (!path.endsWith('/auth/refresh-token')) return null;
  return _okJson({
    'accessToken': 'new-access',
    'refreshToken': 'new-refresh',
    'user': {
      'id': 3,
      'name': 'Minh Host',
      'email': 'host@stayly.vn',
      'roleId': 3,
      'avatar': null,
    },
  }, statusCode: 201);
}

Future<AuthProvider> _createSignedInHostAuth(
  WidgetTester tester,
  MockClient client,
) async {
  FlutterSecureStorage.setMockInitialValues({
    accessTokenKey: 'old-access',
    refreshTokenKey: 'old-refresh',
    onboardingCompleteKey: 'true',
  });
  final auth = http.runWithClient(() => AuthProvider(), () => client);
  for (var i = 0; i < 60 && auth.isInitializing; i++) {
    await tester.pump(const Duration(milliseconds: 10));
  }
  return auth;
}

Future<void> _pumpSettledFrames(WidgetTester tester) async {
  for (var i = 0; i < 16; i++) {
    await tester.pump(const Duration(milliseconds: 25));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RoomService image duplicate, capacity & size validation', () {
    test(
      'computeImageFingerprint produces deterministic SHA-256 and distinguishes different bytes',
      () {
        final a1 = RoomService.computeImageFingerprint([1, 2, 3, 4, 5]);
        final a2 = RoomService.computeImageFingerprint([1, 2, 3, 4, 5]);
        final b = RoomService.computeImageFingerprint([1, 2, 3, 4, 6]);

        expect(a1.length, 64);
        expect(a1, equals(a2));
        expect(a1, isNot(equals(b)));
      },
    );

    test(
      'filterSelectableImages skips duplicates, oversized (>5MB), and over-limit files',
      () async {
        final sampleBytesA = Uint8List.fromList([10, 20, 30, 40]);
        final sampleBytesB = Uint8List.fromList([50, 60, 70, 80]);
        final sampleBytesC = Uint8List.fromList([90, 91, 92, 93]);
        final sampleBytesD = Uint8List.fromList([11, 22, 33, 44]);
        final oversizedBytes = Uint8List(RoomService.maxRoomImageBytes + 1);

        final existingFingerprint = RoomService.computeImageFingerprint(
          sampleBytesD,
        );

        final candidates = [
          XFile.fromData(
            sampleBytesA,
            name: 'photo_a_1.jpg',
            mimeType: 'image/jpeg',
          ),
          XFile.fromData(
            sampleBytesA,
            name: 'photo_a_duplicate.png',
            mimeType: 'image/png',
          ),
          XFile.fromData(
            sampleBytesD,
            name: 'already_selected.jpg',
            mimeType: 'image/jpeg',
          ),
          XFile.fromData(
            oversizedBytes,
            name: 'too_big.jpg',
            mimeType: 'image/jpeg',
          ),
          XFile.fromData(
            sampleBytesB,
            name: 'photo_b.webp',
            mimeType: 'image/webp',
          ),
          XFile.fromData(
            sampleBytesC,
            name: 'over_limit.jpg',
            mimeType: 'image/jpeg',
          ),
        ];

        final result = await RoomService.filterSelectableImages(
          candidates: candidates,
          availableSlots: 2,
          existingFingerprints: {existingFingerprint},
        );

        expect(result.acceptedFiles.length, 2);
        expect(
          result.acceptedFiles.map((f) => f.mimeType).toList(),
          equals(['image/jpeg', 'image/webp']),
        );
        expect(result.acceptedFingerprints.length, 2);
        expect(result.skippedDuplicateCount, 2);
        expect(result.skippedOversizedCount, 1);
        expect(result.skippedOverLimitCount, 1);
        expect(result.hasSkipped, isTrue);

        final summary = result.buildSummaryMessage();
        expect(summary, contains('ảnh trùng lặp'));
        expect(summary, contains('vượt quá 5 MB'));
        expect(summary, contains('10 ảnh/phòng'));
      },
    );
  });

  testWidgets(
    'HostRoomFormScreen edit mode hiển thị ảnh hiện có, hạn mức 2/10, đặt ảnh chính và xóa ảnh',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var imagesState = _sampleImages(count: 2);
      var setPrimaryCalled = false;
      var deleteCalled = false;

      final client = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/auth/refresh-token')) {
          return _okJson({
            'accessToken': 'new-access',
            'refreshToken': 'new-refresh',
            'user': {
              'id': 3,
              'name': 'Minh Host',
              'email': 'host@stayly.vn',
              'roleId': 3,
              'avatar': null,
            },
          }, statusCode: 201);
        }
        if (path.endsWith('/room/business-types')) {
          return _okJson({
            'items': [
              {'id': 1, 'ten_loai': 'Căn hộ'},
            ],
          });
        }
        if (path.contains('/locations')) {
          return _okJson({
            'items': [
              {
                'id': 1,
                'ten_vi_tri': 'Quận 1',
                'tinh_thanh': 'TP.HCM',
                'quoc_gia': 'Việt Nam',
              },
            ],
          });
        }
        if (request.method == 'PATCH' &&
            path.endsWith('/room/9/images/102/primary')) {
          setPrimaryCalled = true;
          imagesState = imagesState
              .map(
                (img) => {...img, 'la_anh_dai_dien': img['ma_hinh_anh'] == 102},
              )
              .toList();
          return _okJson({'items': imagesState});
        }
        if (request.method == 'DELETE' && path.endsWith('/room/9/images/102')) {
          deleteCalled = true;
          imagesState = imagesState
              .where((img) => img['ma_hinh_anh'] != 102)
              .toList();
          return _okJson({'items': imagesState});
        }
        if (path.endsWith('/room/9/images')) {
          return _okJson({
            'totalItem': imagesState.length,
            'items': imagesState,
          });
        }
        if (path.endsWith('/room/9')) {
          return _okJson(_sampleRoom(images: imagesState));
        }
        return http.Response('Not found: ${request.method} $path', 404);
      });

      final auth = await _createSignedInHostAuth(tester, client);
      final roomProvider = HostRoomProvider();
      final locationProvider = LocationProvider();

      await http.runWithClient(() async {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<HostRoomProvider>.value(
                value: roomProvider,
              ),
              ChangeNotifierProvider<LocationProvider>.value(
                value: locationProvider,
              ),
            ],
            child: const MaterialApp(home: HostRoomFormScreen(roomId: 9)),
          ),
        );
        await _pumpSettledFrames(tester);

        expect(find.text('Chỉnh sửa phòng'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Hình ảnh phòng (2/10)'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Hình ảnh phòng (2/10)'), findsOneWidget);
        expect(find.text('Ảnh hiện có của phòng'), findsOneWidget);
        expect(find.text('Quản lý thứ tự →'), findsOneWidget);
        expect(
          find.text(
            'Hiện có 2 ảnh • Ảnh mới: 0 • Còn thêm được 8 ảnh (tối đa 10 ảnh/phòng, <= 5 MB/ảnh).',
          ),
          findsOneWidget,
        );
        expect(find.text('Ảnh chính'), findsOneWidget);
        expect(find.text('Đặt ảnh chính'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Đặt ảnh chính'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pump();
        await tester.tap(find.text('Đặt ảnh chính'));
        await _pumpSettledFrames(tester);
        expect(setPrimaryCalled, isTrue);

        final deleteIcons = find.byIcon(Icons.delete_outline_rounded);
        expect(deleteIcons, findsNWidgets(2));
        await tester.tap(deleteIcons.last);
        await _pumpSettledFrames(tester);
        expect(find.text('Xóa ảnh'), findsOneWidget);
        await tester.tap(find.text('Xóa ảnh'));
        await _pumpSettledFrames(tester);

        expect(deleteCalled, isTrue);
        expect(find.text('Hình ảnh phòng (1/10)'), findsOneWidget);
        expect(
          find.text(
            'Hiện có 1 ảnh • Ảnh mới: 0 • Còn thêm được 9 ảnh (tối đa 10 ảnh/phòng, <= 5 MB/ảnh).',
          ),
          findsOneWidget,
        );
      }, () => client);
    },
  );

  testWidgets(
    'HostRoomImagesScreen hiển thị tổng số ảnh 10/10 và chặn thêm khi đạt giới hạn',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fullImages = _sampleImages(count: 10);

      final client = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/auth/refresh-token')) {
          return _okJson({
            'accessToken': 'new-access',
            'refreshToken': 'new-refresh',
            'user': {
              'id': 3,
              'name': 'Minh Host',
              'email': 'host@stayly.vn',
              'roleId': 3,
              'avatar': null,
            },
          }, statusCode: 201);
        }
        if (path.endsWith('/room/9/images')) {
          return _okJson({'totalItem': fullImages.length, 'items': fullImages});
        }
        if (path.endsWith('/room/9')) {
          return _okJson(_sampleRoom(images: fullImages));
        }
        return http.Response('Not found: $path', 404);
      });

      final auth = await _createSignedInHostAuth(tester, client);
      final roomProvider = HostRoomProvider();

      await http.runWithClient(() async {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<HostRoomProvider>.value(
                value: roomProvider,
              ),
            ],
            child: const MaterialApp(home: HostRoomImagesScreen(roomId: 9)),
          ),
        );
        await _pumpSettledFrames(tester);

        expect(find.text('Quản lý hình ảnh'), findsOneWidget);
        expect(
          find.text('Tổng số ảnh: 10/10 • Còn thêm được 0 ảnh (<= 5 MB/ảnh)'),
          findsOneWidget,
        );
      }, () => client);
    },
  );

  testWidgets(
    'HostRoomProvider.setPrimaryRoomTypeImage gọi PATCH ảnh đại diện hạng phòng rồi tải lại hạng phòng',
    (tester) async {
      var primaryId = 901;
      String? patchedPath;
      Map<String, dynamic> roomType() => {
        'id': 12,
        'ma_phong': 9,
        'ten_loai_phong': 'Deluxe',
        'gia_tien': 2000000,
        'hinh_anh': 'https://example.com/rt-$primaryId.jpg',
        'trang_thai': 'ACTIVE',
        'HinhAnhLoaiPhong': [
          for (final id in [901, 902])
            {
              'ma_loai_phong': 12,
              'ma_hinh_anh': id,
              'la_anh_dai_dien': id == primaryId,
              'thu_tu': id - 900,
              'HinhAnh': {
                'id': id,
                'url_anh': 'https://example.com/rt-$id.jpg',
              },
            },
        ],
      };

      final client = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/auth/refresh-token')) {
          return _okJson({
            'accessToken': 'new-access',
            'refreshToken': 'new-refresh',
            'user': {
              'id': 3,
              'name': 'Minh Host',
              'email': 'host@stayly.vn',
              'roleId': 3,
              'avatar': null,
            },
          }, statusCode: 201);
        }
        if (request.method == 'PATCH' &&
            path.endsWith('/room/9/room-types/12/images/902/primary')) {
          patchedPath = path;
          primaryId = 902;
          return _okJson({
            'message': 'Đặt ảnh đại diện cho hạng phòng thành công',
            'item': (roomType()['HinhAnhLoaiPhong'] as List)[1],
          });
        }
        if (path.endsWith('/room/9/room-types/manage')) {
          expect(request.headers['Authorization'], startsWith('Bearer '));
          return _okJson({
            'items': [roomType()],
          });
        }
        if (path.endsWith('/room/9')) {
          return _okJson(_sampleRoom());
        }
        return http.Response('Not found: ${request.method} $path', 404);
      });

      await _createSignedInHostAuth(tester, client);
      final provider = HostRoomProvider();

      await http.runWithClient(() async {
        final ok = await provider.setPrimaryRoomTypeImage(
          roomId: 9,
          roomTypeId: 12,
          imageId: 902,
        );
        expect(ok, isTrue, reason: provider.actionErrorMessage);
      }, () => client);

      expect(patchedPath, isNotNull);
      final updated = provider.roomTypes.single;
      expect(updated.anhDaiDien, 'https://example.com/rt-902.jpg');
      expect(updated.danhSachHinhAnh.first, 'https://example.com/rt-902.jpg');
    },
  );

  testWidgets(
    'Form hạng phòng: xóa ảnh phải xác nhận, và sau khi xóa ảnh đại diện thì sao vàng chuyển sang ảnh kế tiếp',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var roomType = _sampleRoomType();
      var deleteCalled = false;

      final client = MockClient((request) async {
        final path = request.url.path;
        final refresh = _refreshTokenResponse(path);
        if (refresh != null) return refresh;
        if (request.method == 'DELETE' &&
            path.endsWith('/room/9/room-types/12/images/901')) {
          deleteCalled = true;
          roomType = _sampleRoomType(imageIds: const [902], primaryId: 902);
          return _okJson({'message': 'Xóa hình ảnh hạng phòng thành công'});
        }
        if (path.endsWith('/room/9/room-types/manage')) {
          return _okJson({
            'ho_tro_loai_phong': true,
            'items': [roomType],
          });
        }
        if (path.endsWith('/room/9')) {
          return _okJson(_sampleHotel(roomType: roomType));
        }
        return http.Response('Not found: ${request.method} $path', 404);
      });

      final auth = await _createSignedInHostAuth(tester, client);
      final roomProvider = HostRoomProvider();

      await http.runWithClient(() async {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<HostRoomProvider>.value(
                value: roomProvider,
              ),
            ],
            child: const MaterialApp(home: HostRoomTypesScreen(roomId: 9)),
          ),
        );
        await _pumpSettledFrames(tester);

        await tester.tap(find.text('Chỉnh sửa').first);
        await _pumpSettledFrames(tester);

        final deleteButtons = find.byTooltip('Xóa ảnh');
        await tester.ensureVisible(deleteButtons.first);
        await tester.pump();
        expect(find.byIcon(Icons.star_rounded), findsOneWidget);
        expect(find.byIcon(Icons.star_border_rounded), findsOneWidget);

        await tester.tap(deleteButtons.first);
        await _pumpSettledFrames(tester);
        expect(find.text('Xóa ảnh hạng phòng'), findsOneWidget);
        await tester.tap(find.text('Hủy'));
        await _pumpSettledFrames(tester);
        expect(deleteCalled, isFalse);

        await tester.tap(deleteButtons.first);
        await _pumpSettledFrames(tester);
        await tester.tap(find.widgetWithText(FilledButton, 'Xóa ảnh'));
        await _pumpSettledFrames(tester);

        expect(deleteCalled, isTrue);
        expect(find.byTooltip('Xóa ảnh'), findsOneWidget);
        expect(find.byIcon(Icons.star_rounded), findsOneWidget);
        expect(find.byIcon(Icons.star_border_rounded), findsNothing);
      }, () => client);
    },
  );

  testWidgets(
    'Form khách sạn: đổi sang loại hình không hỗ trợ hạng phòng phải xác nhận trước khi lưu',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var patchCalled = false;
      final client = MockClient((request) async {
        final path = request.url.path;
        final refresh = _refreshTokenResponse(path);
        if (refresh != null) return refresh;
        if (path.endsWith('/room/business-types')) {
          return _okJson({
            'items': [
              {'id': 1, 'ten_loai': 'Căn hộ', 'ho_tro_loai_phong': false},
              {'id': 4, 'ten_loai': 'Khách sạn', 'ho_tro_loai_phong': true},
            ],
          });
        }
        if (path.contains('/locations')) {
          return _okJson({
            'items': [
              {
                'id': 1,
                'ten_vi_tri': 'Quận 1',
                'tinh_thanh': 'TP.HCM',
                'quoc_gia': 'Việt Nam',
              },
            ],
          });
        }
        if (request.method == 'PATCH' && path.endsWith('/room/9')) {
          patchCalled = true;
          return _okJson({
            'message': 'Cập nhật phòng thành công',
            'item': _sampleRoom(),
          });
        }
        if (path.endsWith('/room/9/images')) {
          return _okJson({'items': _sampleImages()});
        }
        if (path.endsWith('/room/9/room-types/manage')) {
          return _okJson({
            'items': [_sampleRoomType()],
          });
        }
        if (path.endsWith('/room/9')) {
          return _okJson(_sampleHotel());
        }
        return http.Response('Not found: ${request.method} $path', 404);
      });

      final auth = await _createSignedInHostAuth(tester, client);
      final roomProvider = HostRoomProvider();
      final locationProvider = LocationProvider();

      await http.runWithClient(() async {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<HostRoomProvider>.value(
                value: roomProvider,
              ),
              ChangeNotifierProvider<LocationProvider>.value(
                value: locationProvider,
              ),
            ],
            child: MaterialApp.router(
              routerConfig: GoRouter(
                initialLocation: '/edit',
                routes: [
                  GoRoute(
                    path: '/',
                    builder: (_, _) => const SizedBox.shrink(),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (_, _) => const HostRoomFormScreen(roomId: 9),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
        await _pumpSettledFrames(tester);

        final dropdown = find.widgetWithText(
          DropdownButtonFormField<int>,
          'Loại hình kinh doanh *',
        );
        await tester.ensureVisible(dropdown);
        await tester.pump();
        await tester.tap(dropdown);
        await _pumpSettledFrames(tester);
        await tester.tap(find.text('Apartment').last);
        await _pumpSettledFrames(tester);

        // Căn hộ có thêm mục "Không gian & đặc điểm" nên nút lưu nằm ngoài vùng ListView đã dựng.
        final saveButton = find.text('Lưu thay đổi');
        await tester.scrollUntilVisible(
          saveButton,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pump();
        await tester.tap(saveButton);
        await _pumpSettledFrames(tester);

        expect(find.text('Đổi loại hình kinh doanh?'), findsOneWidget);
        await tester.tap(find.text('Hủy'));
        await _pumpSettledFrames(tester);
        expect(patchCalled, isFalse);

        await tester.tap(saveButton);
        await _pumpSettledFrames(tester);
        await tester.tap(find.text('Đổi và xóa hạng phòng'));
        await _pumpSettledFrames(tester);
        expect(patchCalled, isTrue);
      }, () => client);
    },
  );
}
