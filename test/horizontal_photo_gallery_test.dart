import 'package:app_stayly/models/favorite/favorite_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/widgets/common/stayly_horizontal_photo_strip.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:app_stayly/widgets/favorite/favorite_card.dart';
import 'package:app_stayly/widgets/home/home_room_card.dart';
import 'package:app_stayly/widgets/host/host_room_card.dart';
import 'package:app_stayly/widgets/room/room_image_gallery.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

RoomModel _buildSampleHotelRoom({
  int id = 22,
  String name = 'Hyatt Centric Faneuil Hall Boston',
  int roomImageCount = 4,
  int roomTypeImageCount = 5,
}) {
  final roomImages = List<Map<String, dynamic>>.generate(
    roomImageCount,
    (index) => {
      'id': index + 1,
      'thu_tu': index + 1,
      'HinhAnh': {
        'id': index + 1,
        'url_anh': 'https://example.com/room_${id}_$index.jpg',
      },
    },
  );

  final roomTypeImages = List<Map<String, dynamic>>.generate(
    roomTypeImageCount,
    (index) => {
      'id': 100 + index,
      'thu_tu': index + 1,
      'HinhAnh': {
        'id': 100 + index,
        'url_anh': index == 0 && roomImageCount > 0
            ? 'https://example.com/room_${id}_0.jpg'
            : 'https://example.com/room_type_${id}_$index.jpg',
      },
    },
  );

  return RoomModel.fromJson({
    'id': id,
    'ten_phong': name,
    'khach': 4,
    'phong_ngu': 2,
    'giuong': 2,
    'phong_tam': 2,
    'gia_tien': 1850000,
    'wifi': true,
    'dieu_hoa': true,
    'ho_boi': true,
    'loai_hinh_id': 2,
    'trang_thai': 'approved',
    'hinh_anh': roomImageCount > 0
        ? 'https://example.com/room_${id}_0.jpg'
        : null,
    'ViTri': {
      'id': 1,
      'ten_vi_tri': 'Quận 1',
      'tinh_thanh': 'TP. Hồ Chí Minh',
      'quoc_gia': 'Việt Nam',
    },
    'LoaiHinhKinhDoanh': {
      'id': 2,
      'ten_loai': 'Khách sạn',
      'ho_tro_loai_phong': true,
    },
    'BinhLuan': [
      {'sao_binh_luan': 5, 'isDeleted': false},
      {'sao_binh_luan': 5, 'isDeleted': false},
      {'sao_binh_luan': 4, 'isDeleted': false},
    ],
    'HinhAnhPhong': roomImages,
    'LoaiPhong': [
      {
        'id': 10,
        'phong_id': id,
        'ten_loai_phong': 'Deluxe King',
        'gia_tien': 1850000,
        'so_luong_phong': 5,
        'so_khach_toi_da': 2,
        'so_giuong': 1,
        'co_bua_sang': true,
        'trang_thai': 'ACTIVE',
        'HinhAnhLoaiPhong': roomTypeImages,
      },
      {
        'id': 11,
        'phong_id': id,
        'ten_loai_phong': 'Inactive Suite',
        'gia_tien': 3200000,
        'so_luong_phong': 1,
        'so_khach_toi_da': 4,
        'so_giuong': 2,
        'trang_thai': 'INACTIVE',
        'HinhAnhLoaiPhong': [
          {
            'id': 200,
            'thu_tu': 1,
            'HinhAnh': {
              'id': 200,
              'url_anh': 'https://example.com/inactive_room_type.jpg',
            },
          },
        ],
      },
    ],
  });
}

void main() {
  group('RoomModel.danhSachHinhAnhTrinhBay & layout block logic', () {
    test(
      'combines room photos with active hotel room-type photos and deduplicates',
      () {
        final room = _buildSampleHotelRoom(
          roomImageCount: 4,
          roomTypeImageCount: 5,
        );

        expect(room.danhSachHinhAnh.length, 4);
        expect(room.danhSachHinhAnhTrinhBay.length, 8);
        expect(
          room.danhSachHinhAnhTrinhBay.toSet().length,
          room.danhSachHinhAnhTrinhBay.length,
        );
        expect(
          room.danhSachHinhAnhTrinhBay,
          isNot(contains('https://example.com/inactive_room_type.jpg')),
        );
      },
    );

    test(
      'buildHorizontalPhotoLayoutBlocks builds expected columns for 0..9 photos',
      () {
        expect(buildHorizontalPhotoLayoutBlocks(0), isEmpty);

        final single = buildHorizontalPhotoLayoutBlocks(1);
        expect(single.length, 1);
        expect(single.first.type, PhotoStripBlockType.fullSingle);

        final peek3 = buildHorizontalPhotoLayoutBlocks(3);
        expect(peek3.length, 3);
        expect(
          peek3.every((b) => b.type == PhotoStripBlockType.peekSingle),
          isTrue,
        );

        final bento4 = buildHorizontalPhotoLayoutBlocks(4);
        expect(bento4.map((b) => b.type).toList(), [
          PhotoStripBlockType.hero,
          PhotoStripBlockType.bentoPair,
          PhotoStripBlockType.trailingSingle,
        ]);
        expect(bento4[1].topFlex, 44);
        expect(bento4[1].bottomFlex, 56);
        expect(bento4[2].primaryIndex, 3);

        final bento6 = buildHorizontalPhotoLayoutBlocks(6);
        expect(bento6.map((b) => b.type).toList(), [
          PhotoStripBlockType.hero,
          PhotoStripBlockType.bentoPair,
          PhotoStripBlockType.bentoPair,
          PhotoStripBlockType.trailingSingle,
        ]);
        expect(bento6[1].topFlex, 44);
        expect(bento6[2].topFlex, 56);
        expect(bento6[3].primaryIndex, 5);

        final bento9 = buildHorizontalPhotoLayoutBlocks(9);
        expect(bento9.map((b) => b.type).toList(), [
          PhotoStripBlockType.hero,
          PhotoStripBlockType.bentoPair,
          PhotoStripBlockType.bentoPair,
          PhotoStripBlockType.bentoPair,
          PhotoStripBlockType.bentoPair,
        ]);
        expect(bento9.last.secondaryIndex, 8);

        final peekForced = buildHorizontalPhotoLayoutBlocks(
          6,
          enableBentoMosaic: false,
        );
        expect(peekForced.length, 6);
        expect(
          peekForced.every((b) => b.type == PhotoStripBlockType.peekSingle),
          isTrue,
        );
      },
    );

    test('formatStaylyRatingLabel maps 5-star scores to Vietnamese tiers', () {
      expect(formatStaylyRatingLabel(4.9), 'Tuyệt vời');
      expect(formatStaylyRatingLabel(4.2), 'Rất tốt');
      expect(formatStaylyRatingLabel(3.6), 'Tốt');
      expect(formatStaylyRatingLabel(3.0), 'Khá tốt');
    });
  });

  testWidgets('P3-1 – StaylyNetworkImage giới hạn kích thước giải mã theo ô '
      'hiển thị', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            StaylyNetworkImage(
              imageUrl: 'https://example.com/a.jpg',
              width: 62,
              height: 62,
            ),
            SizedBox(
              width: 100,
              child: StaylyNetworkImage(
                imageUrl: 'https://example.com/b.jpg',
                width: double.infinity,
                height: 50,
              ),
            ),
          ],
        ),
      ),
    );

    final images = tester
        .widgetList<CachedNetworkImage>(find.byType(CachedNetworkImage))
        .toList();
    final dpr = tester.view.devicePixelRatio;
    expect(images[0].memCacheWidth, (62 * dpr * 2).round());
    expect(images[1].memCacheWidth, isNull);
  });

  group('StaylyHorizontalPhotoStrip widget behavior', () {
    testWidgets('renders placeholder for 0 photos and full hero for 1 photo', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                StaylyHorizontalPhotoStrip(
                  images: [],
                  roomTitle: 'Empty Room',
                  height: 180,
                ),
                StaylyHorizontalPhotoStrip(
                  images: ['https://example.com/single.jpg'],
                  roomTitle: 'Single Room',
                  height: 180,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Chưa có hình ảnh'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('photo_strip_tile_Single Room_0')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('photo_strip_scroll_Single Room')),
        findsNothing,
      );
    });

    testWidgets(
      'scrolls left-to-right across 6 photos while keeping price pill pinned and opens fullscreen viewer',
      (tester) async {
        final images = List<String>.generate(
          6,
          (i) => 'https://example.com/bento_$i.jpg',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => SizedBox(
                  width: 390,
                  child: StaylyHorizontalPhotoStrip(
                    images: images,
                    roomTitle: 'Villa Bo Fifa',
                    height: 220,
                    bottomRightOverlay: const StaylyFloatingPricePill(
                      priceText: '1.850.000 VNĐ',
                      unitLabel: '/ đêm',
                    ),
                    onOpenGallery: (idx) => showRoomImageViewer(
                      context,
                      images: images,
                      title: 'Villa Bo Fifa',
                      initialIndex: idx,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final scrollFinder = find.byKey(
          const ValueKey('photo_strip_scroll_Villa Bo Fifa'),
        );
        expect(scrollFinder, findsOneWidget);

        final pricePillFinder = find.byType(StaylyFloatingPricePill);
        expect(pricePillFinder, findsOneWidget);
        expect(find.textContaining('1.850.000 VNĐ'), findsOneWidget);

        final priceBefore = tester.getTopLeft(pricePillFinder);

        await tester.drag(scrollFinder, const Offset(-320, 0));
        await tester.pump(const Duration(milliseconds: 350));

        final priceAfter = tester.getTopLeft(pricePillFinder);
        expect(priceAfter, equals(priceBefore));

        expect(find.text('6 ảnh'), findsOneWidget);
        await tester.tap(find.text('6 ảnh'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Villa Bo Fifa'), findsOneWidget);
        expect(find.textContaining('/ 6'), findsOneWidget);
      },
    );
  });

  group(
    'All room surfaces render without overflow on narrow & tablet viewports',
    () {
      for (final size in const [
        Size(360, 740),
        Size(390, 844),
        Size(768, 1024),
      ]) {
        testWidgets(
          'HomeRoomCard, FavoriteCard, HostRoomCard, RoomImageGallery clean at ${size.width.toInt()}x${size.height.toInt()}',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            });

            final room = _buildSampleHotelRoom();
            final favorite = FavoriteModel(
              id: 1,
              maNguoiDung: 7,
              maPhong: room.id,
              phong: room,
            );

            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      HomeRoomCard(
                        room: room,
                        categoryLabel: 'Khách sạn',
                        onTap: () {},
                        showFavoriteButton: false,
                        showAmenities: true,
                        showDetailButton: true,
                        nightsCount: 2,
                      ),
                      const SizedBox(height: 16),
                      FavoriteCard(favorite: favorite, onTap: () {}),
                      const SizedBox(height: 16),
                      HostRoomCard(
                        room: room,
                        onTap: () {},
                        onEditTap: () {},
                        onImagesTap: () {},
                      ),
                      const SizedBox(height: 16),
                      RoomImageGallery(
                        images: room.danhSachHinhAnhTrinhBay,
                        roomTitle: room.tenPhong,
                        height: 220,
                        horizontalPadding: 0,
                      ),
                    ],
                  ),
                ),
              ),
            );
            await tester.pump();

            expect(tester.takeException(), isNull);
            expect(find.textContaining('₫'), findsNothing);
            expect(find.text('Có bữa sáng'), findsOneWidget);
            expect(find.text('8 ảnh'), findsWidgets);
          },
        );
      }
    },
  );
}
