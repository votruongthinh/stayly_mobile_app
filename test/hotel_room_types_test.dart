import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/services/booking_service.dart';
import 'package:app_stayly/widgets/room/room_booking_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeHotelBookingService extends BookingService {
  _FakeHotelBookingService({required this.availabilityResult});

  RoomAvailabilityResult availabilityResult;

  @override
  Future<RoomAvailabilityResult> getRoomAvailabilityDetail(
    int roomId, {
    int? loaiPhongId,
    DateTime? checkIn,
    DateTime? checkOut,
  }) async {
    return availabilityResult;
  }
}

RoomModel _buildSampleHotel({
  bool withRoomTypes = true,
  bool withRoomTypePhotos = false,
}) {
  return RoomModel.fromJson({
    'id': 401,
    'ten_phong': 'Stayly Grand Ocean Hotel',
    'khach': 4,
    'phong_ngu': 1,
    'giuong': 2,
    'phong_tam': 1,
    'mo_ta': 'Khách sạn 5 sao sát biển',
    'gia_tien': 1000000,
    'vi_tri_id': 1,
    'host_id': 9,
    'loai_hinh_id': 4,
    'LoaiHinhKinhDoanh': {
      'id': 4,
      'ten_loai': 'Khách sạn',
      'ho_tro_loai_phong': true,
    },
    'LoaiPhong': withRoomTypes
        ? [
            {
              'id': 11,
              'ma_phong': 401,
              'ten_loai_phong': 'Standard City View',
              'dien_tich': 28,
              'loai_giuong': '1 giường Queen',
              'so_giuong': 1,
              'so_khach_toi_da': 2,
              'so_luong_phong': 3,
              'gia_tien': 1000000,
              'phu_thu_tre_em': 100000,
              'cho_phep_thu_cung': false,
              'so_thu_cung_toi_da': 0,
              'co_bua_sang': true,
              'co_ban_cong': false,
              'co_bon_tam': false,
              'trang_thai': 'ACTIVE',
              'thu_tu': 1,
            },
            {
              'id': 12,
              'ma_phong': 401,
              'ten_loai_phong': 'Deluxe Ocean View',
              'dien_tich': 42,
              'loai_giuong': '1 giường King',
              'so_giuong': 1,
              'so_khach_toi_da': 4,
              'so_luong_phong': 2,
              'gia_tien': 2000000,
              'phu_thu_tre_em': 150000,
              'cho_phep_thu_cung': true,
              'so_thu_cung_toi_da': 1,
              'phu_thu_thu_cung': 200000,
              'huong_nhin': 'Hướng biển',
              'co_bua_sang': true,
              'co_ban_cong': true,
              'co_bon_tam': true,
              'trang_thai': 'ACTIVE',
              'thu_tu': 2,
              if (withRoomTypePhotos)
                'HinhAnhLoaiPhong': [
                  {
                    'ma_loai_phong': 12,
                    'ma_hinh_anh': 901,
                    'la_anh_dai_dien': false,
                    'thu_tu': 1,
                    'HinhAnh': {
                      'id': 901,
                      'url_anh': 'https://example.com/rt-901.jpg',
                    },
                  },
                  {
                    'ma_loai_phong': 12,
                    'ma_hinh_anh': 902,
                    'la_anh_dai_dien': true,
                    'thu_tu': 2,
                    'HinhAnh': {
                      'id': 902,
                      'url_anh': 'https://example.com/rt-902.jpg',
                    },
                  },
                ],
            },
            {
              'id': 13,
              'ma_phong': 401,
              'ten_loai_phong': 'Presidential Hidden',
              'so_giuong': 2,
              'so_khach_toi_da': 4,
              'so_luong_phong': 1,
              'gia_tien': 5000000,
              'trang_thai': 'INACTIVE',
              'thu_tu': 3,
            },
          ]
        : [],
  });
}

void main() {
  group('Hotel Room Types — Models & BookingProvider', () {
    test('RoomModel parses ho_tro_loai_phong and filters activeLoaiPhongs', () {
      final hotel = _buildSampleHotel();
      expect(hotel.isHotel, isTrue);
      expect(hotel.loaiPhongs.length, 3);
      expect(hotel.activeLoaiPhongs.length, 2);
      expect(hotel.hasActiveRoomTypes, isTrue);
      expect(hotel.activeLoaiPhongs.first.tenLoaiPhong, 'Standard City View');
      expect(hotel.activeLoaiPhongs.last.tenLoaiPhong, 'Deluxe Ocean View');
      expect(hotel.activeLoaiPhongs.last.choPhepThuCung, isTrue);
    });

    test(
      'ảnh đại diện luôn đứng đầu danh sách ảnh (khách sạn và hạng phòng)',
      () {
        final hotel = RoomModel.fromJson({
          'id': 7,
          'ten_phong': 'Hotel A',
          'gia_tien': 1,
          'HinhAnhPhong': [
            {
              'ma_hinh_anh': 1,
              'la_anh_dai_dien': false,
              'thu_tu': 1,
              'url_anh': 'u1',
            },
            {
              'ma_hinh_anh': 2,
              'la_anh_dai_dien': false,
              'thu_tu': 2,
              'url_anh': 'u2',
            },
            {
              'ma_hinh_anh': 3,
              'la_anh_dai_dien': true,
              'thu_tu': 3,
              'url_anh': 'u3',
            },
          ],
        });
        expect(hotel.anhDaiDien, 'u3');
        expect(hotel.danhSachHinhAnh, ['u3', 'u1', 'u2']);

        final deluxe = _buildSampleHotel(
          withRoomTypePhotos: true,
        ).loaiPhongs.firstWhere((t) => t.id == 12);
        expect(deluxe.anhDaiDien, 'https://example.com/rt-902.jpg');
        expect(deluxe.danhSachHinhAnh, [
          'https://example.com/rt-902.jpg',
          'https://example.com/rt-901.jpg',
        ]);
      },
    );

    test('BookingModel parses room type snapshot & multi-room quantity', () {
      final booking = BookingModel.fromJson({
        'id': 901,
        'ma_phong': 401,
        'loai_phong_id': 12,
        'ten_loai_phong_snapshot': 'Deluxe Ocean View',
        'so_luong_phong_dat': 2,
        'ngay_den': '2026-12-20T07:00:00.000Z',
        'ngay_di': '2026-12-22T05:00:00.000Z',
        'so_luong_khach': 4,
        'so_nguoi_lon': 4,
        'gia_don_vi': 2000000,
        'tien_phong': 8000000,
        'tong_tien': 8000000,
        'trang_thai': 'confirmed',
      });

      expect(booking.loaiPhongId, 12);
      expect(booking.tenLoaiPhongSnapshot, 'Deluxe Ocean View');
      expect(booking.soLuongPhongDat, 2);
      expect(booking.roomTypeSummaryText, 'Deluxe Ocean View • 2 phòng');
    });

    test(
      'BookingProvider selects room type, scales capacity & pricing, and builds draft',
      () async {
        final hotel = _buildSampleHotel();
        final fakeService = _FakeHotelBookingService(
          availabilityResult: const RoomAvailabilityResult(
            isHotel: true,
            roomTypesAvailability: [
              RoomTypeAvailabilityModel(
                loaiPhongId: 11,
                tenLoaiPhong: 'Standard City View',
                soLuongPhong: 3,
                occupiedRooms: 1,
                remainingRooms: 2,
                hasDateRange: true,
                giaTien: 1000000,
                soKhachToiDa: 2,
              ),
              RoomTypeAvailabilityModel(
                loaiPhongId: 12,
                tenLoaiPhong: 'Deluxe Ocean View',
                soLuongPhong: 2,
                occupiedRooms: 0,
                remainingRooms: 2,
                hasDateRange: true,
                giaTien: 2000000,
                soKhachToiDa: 4,
              ),
            ],
          ),
        );

        final provider = BookingProvider(bookingService: fakeService);
        provider.initForRoom(hotel, forceRefresh: true);
        await Future<void>.delayed(Duration.zero);

        expect(provider.isHotelRoom, isTrue);
        expect(provider.selectedRoomType?.id, 11);
        expect(provider.effectiveNightlyPrice(hotel), 1000000);
        expect(provider.effectiveMaxGuests(hotel), 2);
        expect(provider.maxSelectableRoomQuantity, 2);

        provider.selectRoomType(hotel.activeLoaiPhongs[1], room: hotel);
        expect(provider.selectedRoomType?.id, 12);
        expect(provider.effectiveNightlyPrice(hotel), 2000000);
        expect(provider.effectiveMaxGuests(hotel), 4);
        expect(provider.effectivePetsAllowed(hotel), isTrue);

        provider.setRoomQuantity(2, room: hotel);
        expect(provider.roomQuantity, 2);
        expect(provider.effectiveMaxGuests(hotel), 8);
        expect(provider.effectiveMaxPets(hotel), 2);

        final now = DateTime.now();
        final checkIn = DateTime(now.year, now.month, now.day + 10);
        final checkOut = DateTime(now.year, now.month, now.day + 12);
        expect(provider.setDateRange(checkIn, checkOut), isNull);

        final breakdown = provider.calculateEstimatedBreakdown(hotel);
        expect(breakdown.roomSubtotal, 8000000);
        expect(breakdown.total, 8000000);

        final draft = provider.buildDraftForRoom(hotel);
        expect(draft, isNotNull);
        expect(draft!.roomTypeId, 12);
        expect(draft.roomQuantity, 2);
        expect(draft.roomTypeSummaryText, 'Deluxe Ocean View • 2 phòng');

        final json = draft.toJson();
        expect(json['loai_phong_id'], 12);
        expect(json['so_luong_phong_dat'], 2);
      },
    );

    test(
      'draft dùng ảnh khách sạn cho thẻ chỗ nghỉ, không lấy ảnh hạng phòng',
      () async {
        final hotel = _buildSampleHotel(withRoomTypePhotos: true);
        final provider = BookingProvider(
          bookingService: _FakeHotelBookingService(
            availabilityResult: const RoomAvailabilityResult(isHotel: true),
          ),
        );
        provider.initForRoom(hotel, forceRefresh: true);
        await Future<void>.delayed(Duration.zero);
        provider.selectRoomType(hotel.activeLoaiPhongs[1], room: hotel);
        expect(provider.selectedRoomType?.anhDaiDien, isNotNull);

        final now = DateTime.now();
        provider.setDateRange(
          DateTime(now.year, now.month, now.day + 10),
          DateTime(now.year, now.month, now.day + 12),
        );
        final draft = provider.buildDraftForRoom(hotel)!;

        expect(draft.roomImageUrl, hotel.anhDaiDien);
        expect(
          draft.roomImageUrl,
          isNot(provider.selectedRoomType?.anhDaiDien),
        );
      },
    );

    test('BookingProvider rejects hotel with 0 active room types', () {
      final emptyHotel = _buildSampleHotel(withRoomTypes: false);
      final provider = BookingProvider(
        bookingService: _FakeHotelBookingService(
          availabilityResult: const RoomAvailabilityResult(isHotel: true),
        ),
      );
      provider.initForRoom(emptyHotel);
      final now = DateTime.now();
      provider.setDateRange(
        DateTime(now.year, now.month, now.day + 5),
        DateTime(now.year, now.month, now.day + 7),
      );

      final validationError = provider.validateSelection(room: emptyHotel);
      expect(validationError, isNotNull);
      expect(provider.buildDraftForRoom(emptyHotel), isNull);
    });

    test(
      'BookingProvider.markDatesAsBooked keeps multi-room hotel calendar open when rooms remain, and blocks when last room is booked',
      () async {
        final hotel = _buildSampleHotel();
        final fakeService = _FakeHotelBookingService(
          availabilityResult: const RoomAvailabilityResult(
            isHotel: true,
            roomTypesAvailability: [
              RoomTypeAvailabilityModel(
                loaiPhongId: 11,
                tenLoaiPhong: 'Standard City View',
                soLuongPhong: 3,
                occupiedRooms: 0,
                remainingRooms: 3,
                hasDateRange: true,
                giaTien: 1000000,
                soKhachToiDa: 2,
              ),
            ],
          ),
        );

        final provider = BookingProvider(bookingService: fakeService);
        provider.initForRoom(hotel, forceRefresh: true);
        await Future<void>.delayed(Duration.zero);

        final checkIn = DateTime(2026, 12, 20, 14, 0);
        final checkOut = DateTime(2026, 12, 22, 12, 0);
        provider.setDateRange(checkIn, checkOut);
        await Future<void>.delayed(Duration.zero);

        provider.markDatesAsBooked(checkIn, checkOut, clearSelection: true);
        expect(provider.unavailableRanges, isEmpty);
        expect(provider.checkIn, isNull);
        expect(provider.checkOut, isNull);

        fakeService.availabilityResult = const RoomAvailabilityResult(
          isHotel: true,
          roomTypesAvailability: [
            RoomTypeAvailabilityModel(
              loaiPhongId: 11,
              tenLoaiPhong: 'Standard City View',
              soLuongPhong: 3,
              occupiedRooms: 2,
              remainingRooms: 1,
              hasDateRange: true,
              giaTien: 1000000,
              soKhachToiDa: 2,
            ),
          ],
        );
        await provider.fetchRoomAvailability(hotel.id, forceRefresh: true);
        provider.markDatesAsBooked(checkIn, checkOut, clearSelection: true);
        expect(provider.unavailableRanges.length, 1);
      },
    );
  });

  group('Hotel Room Types — RoomBookingSection Widget', () {
    testWidgets(
      'displays room types, switches selection, and steps room quantity',
      (tester) async {
        final hotel = _buildSampleHotel();
        final provider = BookingProvider(
          bookingService: _FakeHotelBookingService(
            availabilityResult: const RoomAvailabilityResult(
              isHotel: true,
              roomTypesAvailability: [
                RoomTypeAvailabilityModel(
                  loaiPhongId: 11,
                  tenLoaiPhong: 'Standard City View',
                  soLuongPhong: 3,
                  occupiedRooms: 0,
                  remainingRooms: 3,
                  hasDateRange: true,
                  giaTien: 1000000,
                  soKhachToiDa: 2,
                ),
                RoomTypeAvailabilityModel(
                  loaiPhongId: 12,
                  tenLoaiPhong: 'Deluxe Ocean View',
                  soLuongPhong: 2,
                  occupiedRooms: 0,
                  remainingRooms: 2,
                  hasDateRange: true,
                  giaTien: 2000000,
                  soKhachToiDa: 4,
                ),
              ],
            ),
          ),
        );
        provider.initForRoom(hotel, forceRefresh: true);

        await tester.pumpWidget(
          MaterialApp(
            home: ChangeNotifierProvider<BookingProvider>.value(
              value: provider,
              child: Scaffold(
                body: SingleChildScrollView(
                  child: RoomBookingSection(room: hotel),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('2 hạng phòng đang mở bán'), findsOneWidget);
        expect(find.text('Standard City View'), findsWidgets);
        expect(find.text('Deluxe Ocean View'), findsOneWidget);
        expect(find.text('Còn 3/3 phòng'), findsOneWidget);
        expect(find.text('Còn 2/2 phòng'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('hotel_room_type_card_12')));
        await tester.pumpAndSettle();
        expect(provider.selectedRoomType?.id, 12);

        await tester.tap(find.byTooltip('Tăng số lượng phòng'));
        await tester.pumpAndSettle();
        expect(provider.roomQuantity, 2);
        expect(provider.effectiveMaxGuests(hotel), 8);
      },
    );

    testWidgets('chạm ảnh hạng phòng mở thư viện ảnh toàn màn hình của hạng đó', (
      tester,
    ) async {
      // Ảnh mạng có vòng xoay chờ tải chạy mãi nên dùng pump theo khung hình thay pumpAndSettle.
      Future<void> pumpFrames() async {
        for (var i = 0; i < 16; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      final hotel = _buildSampleHotel(withRoomTypePhotos: true);
      final provider = BookingProvider(
        bookingService: _FakeHotelBookingService(
          availabilityResult: const RoomAvailabilityResult(isHotel: true),
        ),
      );
      provider.initForRoom(hotel, forceRefresh: true);

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<BookingProvider>.value(
            value: provider,
            child: Scaffold(
              body: SingleChildScrollView(
                child: RoomBookingSection(room: hotel),
              ),
            ),
          ),
        ),
      );
      await pumpFrames();

      expect(find.byKey(const ValueKey('room_type_photos_11')), findsNothing);
      expect(find.text('2 ảnh'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('room_type_photos_12')));
      await pumpFrames();

      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.byTooltip('Đóng thư viện ảnh'), findsOneWidget);
      expect(provider.selectedRoomType?.id, isNot(12));
    });

    testWidgets(
      'locks the room type for others (Đang có người giữ, còn 0) while 1 of 5 hotel rooms is held',
      (tester) async {
        final hotel = _buildSampleHotel();
        final futureExpiry = DateTime.now().add(const Duration(minutes: 5));
        final checkIn = DateTime.now().add(const Duration(days: 2));
        final checkOut = DateTime.now().add(const Duration(days: 3));

        final parsedAvail = RoomTypeAvailabilityModel.fromJson({
          'loai_phong_id': 11,
          'ten_loai_phong': 'Standard City View',
          'so_luong_phong': 5,
          'occupied_rooms': 1,
          'remaining_rooms': 0,
          'booked_rooms': 0,
          'holding_rooms': 1,
          'active_holding_rooms': 1,
          'earliest_hold_expires_at': futureExpiry.toUtc().toIso8601String(),
          'has_date_range': true,
          'gia_tien': 1000000,
          'so_khach_toi_da': 2,
          'unavailableRanges': const [],
          'occupancySegments': [
            {
              'ngay_den': checkIn.toUtc().toIso8601String(),
              'ngay_di': checkOut.toUtc().toIso8601String(),
              'booked_rooms': 0,
              'holding_rooms': 1,
              'occupied_rooms': 1,
              'remaining_rooms': 0,
              'hold_expires_at': futureExpiry.toUtc().toIso8601String(),
            },
          ],
        });

        expect(parsedAvail.holdingRooms, 1);
        expect(parsedAvail.activeHoldingRooms, 1);
        expect(parsedAvail.occupancySegments, hasLength(1));

        final provider = BookingProvider(
          bookingService: _FakeHotelBookingService(
            availabilityResult: RoomAvailabilityResult(
              isHotel: true,
              roomTypesAvailability: [parsedAvail],
            ),
          ),
        );
        provider.initForRoom(hotel, forceRefresh: true);

        await tester.pumpWidget(
          MaterialApp(
            home: ChangeNotifierProvider<BookingProvider>.value(
              value: provider,
              child: Scaffold(
                body: SingleChildScrollView(
                  child: RoomBookingSection(room: hotel),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Còn 4/5 phòng'), findsNothing);
        expect(find.text('Đang có người giữ'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('hotel_room_type_hold_pill_11')),
          findsOneWidget,
        );
        expect(find.textContaining('Đang giữ tạm 1 phòng'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('hotel_partial_occupancy_summary')),
          findsOneWidget,
        );
        expect(find.textContaining('Giữ 1/5'), findsOneWidget);
        expect(find.textContaining('(còn 0)'), findsOneWidget);
      },
    );
  });
}
