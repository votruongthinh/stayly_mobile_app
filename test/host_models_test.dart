import 'dart:convert';
import 'dart:typed_data';

import 'package:app_stayly/core/utils/local_storage.dart';
import 'package:app_stayly/models/host/host_analytics_model.dart';
import 'package:app_stayly/models/host/host_booking_model.dart';
import 'package:app_stayly/models/host/host_request_model.dart';
import 'package:app_stayly/models/host/host_review_model.dart';
import 'package:app_stayly/models/host/host_room_page.dart';
import 'package:app_stayly/models/host/host_room_payload.dart';
import 'package:app_stayly/providers/host/host_booking_provider.dart';
import 'package:app_stayly/providers/host/host_dashboard_provider.dart';
import 'package:app_stayly/providers/host/host_room_provider.dart';
import 'package:app_stayly/providers/profile/profile_provider.dart';
import 'package:app_stayly/services/room_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';

http.Response _jsonRes(Object data, {int statusCode = 200}) {
  return http.Response(
    jsonEncode({'status': 'success', 'statusCode': statusCode, 'data': data}),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

Map<String, dynamic> _roomJson({
  int id = 10,
  String name = 'Studio view biển',
  String? primaryUrl = 'https://cdn.example.com/1.jpg',
}) {
  return {
    'id': id,
    'ten_phong': name,
    'khach': 2,
    'phong_ngu': 1,
    'giuong': 1,
    'phong_tam': 1,
    'mo_ta': 'Thoáng mát',
    'gia_tien': 900000,
    'may_giat': true,
    'ban_la': false,
    'ti_vi': true,
    'dieu_hoa': true,
    'wifi': true,
    'bep': false,
    'do_xe': false,
    'ho_boi': false,
    'hinh_anh': primaryUrl,
    'vi_tri_Id': 1,
    'host_id': 3,
    'loai_hinh_id': 2,
    'trang_thai': 'approved',
    'createdAt': '2026-01-01T00:00:00.000Z',
    'updatedAt': '2026-01-01T00:00:00.000Z',
    'HinhAnhPhong': primaryUrl == null
        ? []
        : [
            {
              'ma_phong': id,
              'ma_hinh_anh': 101,
              'la_anh_dai_dien': true,
              'thu_tu': 1,
              'HinhAnh': {'id': 101, 'url_anh': primaryUrl},
            },
          ],
  };
}

Map<String, dynamic> _bookingJson({
  int id = 8,
  String status = 'pending',
  String paymentStatus = 'PENDING',
}) {
  return {
    'id': id,
    'ma_phong': 4,
    'ma_nguoi_dat': 12,
    'ngay_den': '2026-12-01T00:00:00.000Z',
    'ngay_di': '2026-12-03T00:00:00.000Z',
    'so_luong_khach': 2,
    'trang_thai': status,
    'Phong': {
      'id': 4,
      'ten_phong': 'Căn hộ ven sông',
      'gia_tien': 750000,
      'vi_tri_Id': 1,
      'host_id': 3,
      'loai_hinh_id': 1,
      'createdAt': '2026-01-01T00:00:00.000Z',
      'updatedAt': '2026-01-01T00:00:00.000Z',
    },
    'NguoiDung': {
      'id': 12,
      'name': 'An',
      'email': 'an@example.com',
      'phone': '0912345678',
      'avatar': null,
    },
    'ThanhToan': [
      {
        'id': 5,
        'dat_phong_id': id,
        'ma_nguoi_dung': 12,
        'so_tien': 1500000,
        'trang_thai': paymentStatus,
      },
    ],
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      accessTokenKey: 'host-access-token',
      refreshTokenKey: 'host-refresh-token',
    });
  });

  group('Host models', () {
    test('parses analytics returned by the Host endpoint', () {
      final analytics = HostAnalyticsModel.fromJson({
        'summary': {
          'totalRevenue': 1500000,
          'revenueToday': 500000,
          'revenueThisWeek': 1000000,
          'revenueThisMonth': 1500000,
          'totalBookings': 3,
          'activeBookings': 2,
          'paidBookings': 2,
        },
        'revenueByDay': [
          {'key': '2026-11-10', 'label': 'T2 10', 'amount': 500000},
        ],
        'revenueByWeek': const [],
        'revenueByMonth': const [],
        'bookingsByBusinessType': [
          {'id': 1, 'label': 'Căn hộ', 'bookings': 3},
        ],
        'bookingsByRoom': [
          {
            'id': 4,
            'label': 'Căn hộ ven sông',
            'image': null,
            'bookings': 3,
            'revenue': 1500000,
          },
        ],
      });

      expect(analytics.summary.totalRevenue, 1500000);
      expect(analytics.revenueByDay.single.amount, 500000);
      expect(analytics.bookingsByRoom.single.id, 4);
    });

    test('parses Host booking with guest, room and payment', () {
      final booking = HostBookingModel.fromJson(
        _bookingJson(status: 'confirmed', paymentStatus: 'PAID'),
      );

      expect(booking.room?.tenPhong, 'Căn hộ ven sông');
      expect(booking.guest?.name, 'An');
      expect(booking.hasPaidPayment, isTrue);
    });

    test('parses host review and room pagination contracts', () {
      final reviews = HostReviewPage.fromJson({
        'totalItem': 1,
        'totalPage': 1,
        'page': 1,
        'pageSize': 10,
        'averageRating': 4.5,
        'items': [
          {
            'id': 2,
            'ma_phong': 4,
            'ma_nguoi_binh_luan': 12,
            'ngay_binh_luan': '2026-11-01T00:00:00.000Z',
            'noi_dung': 'Rất tốt',
            'sao_binh_luan': 5,
            'NguoiDung': {'id': 12, 'name': 'An', 'avatar': null},
            'Phong': {'id': 4, 'ten_phong': 'Căn hộ ven sông'},
          },
        ],
      });
      final rooms = HostRoomPage.fromJson({
        'totalItem': 0,
        'totalPage': 0,
        'page': 1,
        'pageSize': 10,
        'items': const [],
      });

      expect(reviews.averageRating, 4.5);
      expect(reviews.items.single.roomName, 'Căn hộ ven sông');
      expect(rooms.items, isEmpty);
    });

    test(
      'parses HostRequestPage and encodes HostRoomPayload booleans as strings',
      () {
        final page = HostRequestPage.fromJson({
          'totalItem': 1,
          'totalPage': 1,
          'page': 1,
          'pageSize': 10,
          'items': [
            {
              'id': 7,
              'user_id': 3,
              'cccd': '079099000111',
              'so_dien_thoai': '0901234567',
              'ly_do_dang_ky': 'Cho thuê căn hộ dịch vụ',
              'trang_thai': 'approved',
              'ghi_chu_admin': 'Đã xác minh thành công',
              'createdAt': '2026-01-10T00:00:00.000Z',
            },
          ],
        });

        expect(page.items.single.isApproved, isTrue);
        expect(page.items.single.ghiChuAdmin, 'Đã xác minh thành công');

        const payload = HostRoomPayload(
          tenPhong: 'Nhà gỗ Đà Lạt',
          khach: 4,
          phongNgu: 2,
          giuong: 2,
          phongTam: 1,
          moTa: 'Gần trung tâm',
          giaTien: 1200000,
          mayGiat: true,
          banLa: false,
          tiVi: true,
          dieuHoa: false,
          wifi: true,
          bep: true,
          doXe: true,
          hoBoi: false,
          idViTri: 5,
          loaiHinhId: 2,
        );
        final fields = payload.toMultipartFields();
        expect(fields['ten_phong'], 'Nhà gỗ Đà Lạt');
        expect(fields['may_giat'], 'true');
        expect(fields['ban_la'], 'false');
        expect(fields['loai_hinh_id'], '2');
      },
    );
  });

  group('Host Services & Providers (Phase 2)', () {
    test(
      'HostDashboardProvider loads analytics, recent bookings, totalRooms and pending count',
      () async {
        final client = MockClient((request) async {
          final path = request.url.path;
          if (path.endsWith('/bookings/host/analytics')) {
            return _jsonRes({
              'item': {
                'summary': {
                  'totalRevenue': 3000000,
                  'revenueToday': 500000,
                  'revenueThisWeek': 1500000,
                  'revenueThisMonth': 3000000,
                  'totalBookings': 6,
                  'activeBookings': 4,
                  'paidBookings': 3,
                },
                'revenueByDay': const [],
                'revenueByWeek': const [],
                'revenueByMonth': const [],
                'bookingsByBusinessType': const [],
                'bookingsByRoom': const [],
              },
            });
          }
          if (path.endsWith('/bookings/host/calendar')) {
            return _jsonRes({'items': const []});
          }
          if (path.endsWith('/bookings/host') &&
              request.url.queryParameters['trang_thai'] == 'pending') {
            return _jsonRes({
              'totalItem': 2,
              'totalPage': 1,
              'page': 1,
              'pageSize': 100,
              'items': [
                _bookingJson(id: 21, status: 'pending', paymentStatus: 'PAID'),
                _bookingJson(id: 22, status: 'pending'),
              ],
            });
          }
          if (path.endsWith('/bookings/host')) {
            return _jsonRes({
              'totalItem': 6,
              'totalPage': 2,
              'page': 1,
              'pageSize': 5,
              'items': [_bookingJson(id: 21, status: 'pending')],
            });
          }
          if (path.endsWith('/room/my-rooms')) {
            return _jsonRes({
              'totalItem': 4,
              'totalPage': 4,
              'page': 1,
              'pageSize': 1,
              'items': [_roomJson()],
            });
          }
          return http.Response('Not found', 404);
        });

        final provider = HostDashboardProvider();
        await http.runWithClient(() => provider.load(), () => client);

        expect(provider.errorMessage, isNull);
        expect(provider.hasLoaded, isTrue);
        expect(provider.totalRooms, 4);
        expect(provider.pendingBookingsCount, 1);
        expect(provider.awaitingPaymentCount, 1);
        expect(provider.analytics?.summary.totalRevenue, 3000000);
        expect(provider.recentBookings.single.id, 21);
      },
    );

    test(
      'HostRoomProvider & RoomService support create, update, delete and image operations',
      () async {
        String? lastMethod;
        String? lastPath;
        String? lastBody;

        final client = MockClient((request) async {
          lastMethod = request.method;
          lastPath = request.url.path;

          if (request.method == 'POST' && request.url.path.endsWith('/room')) {
            expect(
              request.headers['content-type'],
              contains('multipart/form-data'),
            );
            expect(request.body, contains('name="wifi"'));
            expect(request.body, contains('name="hinh_anh"'));
            return _jsonRes(
              _roomJson(id: 55, name: 'Phòng mới tạo'),
              statusCode: 201,
            );
          }
          if (request.method == 'PATCH' &&
              request.url.path.endsWith('/room/55')) {
            return _jsonRes({
              'message': 'Cập nhật phòng thành công',
              'item': _roomJson(id: 55, name: 'Phòng đã sửa'),
            });
          }
          if (request.method == 'POST' &&
              request.url.path.endsWith('/room/55/images')) {
            return _jsonRes({
              'message': 'OK',
              'totalUploaded': 1,
              'item': _roomJson(id: 55),
            }, statusCode: 201);
          }
          if (request.method == 'PATCH' &&
              request.url.path.endsWith('/room/55/images/order')) {
            lastBody = request.body;
            return _jsonRes({
              'totalItem': 1,
              'items': [
                {
                  'ma_phong': 55,
                  'ma_hinh_anh': 101,
                  'la_anh_dai_dien': true,
                  'thu_tu': 0,
                  'HinhAnh': {
                    'id': 101,
                    'url_anh': 'https://cdn.example.com/1.jpg',
                  },
                },
              ],
            });
          }
          if (request.method == 'PATCH' &&
              request.url.path.endsWith('/room/55/images/101/primary')) {
            return _jsonRes({
              'item': {
                'ma_phong': 55,
                'ma_hinh_anh': 101,
                'la_anh_dai_dien': true,
                'thu_tu': 1,
                'HinhAnh': {
                  'id': 101,
                  'url_anh': 'https://cdn.example.com/1.jpg',
                },
              },
            });
          }
          if (request.method == 'GET' &&
              request.url.path.endsWith('/room/55/images')) {
            return _jsonRes({
              'totalItem': 1,
              'items': [
                {
                  'ma_phong': 55,
                  'ma_hinh_anh': 101,
                  'la_anh_dai_dien': true,
                  'thu_tu': 1,
                  'HinhAnh': {
                    'id': 101,
                    'url_anh': 'https://cdn.example.com/1.jpg',
                  },
                },
              ],
            });
          }
          if (request.method == 'GET' &&
              request.url.path.endsWith('/room/55')) {
            return _jsonRes(_roomJson(id: 55, name: 'Phòng đã sửa'));
          }
          if (request.method == 'DELETE' &&
              request.url.path.endsWith('/room/55/images/101')) {
            return _jsonRes({'message': 'Xóa ảnh thành công'});
          }
          if (request.method == 'DELETE' &&
              request.url.path.endsWith('/room/55')) {
            return _jsonRes({'message': 'xóa phòng thành công'});
          }
          if (request.method == 'DELETE' &&
              request.url.path.endsWith('/room/99')) {
            return http.Response(
              jsonEncode({'message': 'phòng đang có lịch đặt,không thể xóa'}),
              400,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response('Unexpected $lastMethod $lastPath', 404);
        });

        final provider = HostRoomProvider();
        const payload = HostRoomPayload(
          tenPhong: 'Phòng mới tạo',
          khach: 2,
          phongNgu: 1,
          giuong: 1,
          phongTam: 1,
          moTa: 'Sạch đẹp',
          giaTien: 900000,
          mayGiat: true,
          banLa: false,
          tiVi: true,
          dieuHoa: true,
          wifi: true,
          bep: false,
          doXe: false,
          hoBoi: false,
          idViTri: 1,
          loaiHinhId: 2,
        );
        final fakePhoto = XFile.fromData(
          Uint8List.fromList([1, 2, 3, 4]),
          name: 'room.jpg',
          mimeType: 'image/jpeg',
        );

        await http.runWithClient(() async {
          final created = await provider.createRoom(
            payload: payload,
            images: [fakePhoto],
          );
          expect(created?.id, 55);
          expect(provider.rooms.single.tenPhong, 'Phòng mới tạo');

          final updated = await provider.updateRoom(
            roomId: 55,
            payload: payload,
          );
          expect(updated?.tenPhong, 'Phòng đã sửa');

          final reordered = await provider.reorderImages(
            roomId: 55,
            orders: const [RoomImageOrderInput(maHinhAnh: 101, thuTu: 0)],
          );
          expect(reordered, isTrue);
          expect(jsonDecode(lastBody!)['orders'][0]['ma_hinh_anh'], 101);

          expect(
            await provider.setPrimaryImage(roomId: 55, imageId: 101),
            isTrue,
          );
          expect(
            await provider.addRoomImages(roomId: 55, images: [fakePhoto]),
            isTrue,
          );
          expect(
            await provider.deleteRoomImage(roomId: 55, imageId: 101),
            isTrue,
          );
          expect(await provider.deleteRoom(55), isTrue);
          expect(provider.rooms, isEmpty);

          expect(await provider.deleteRoom(99), isFalse);
          expect(
            provider.actionErrorMessage,
            'phòng đang có lịch đặt,không thể xóa',
          );
        }, () => client);
      },
    );

    test(
      'HostBookingProvider confirm & cancel updates booking state',
      () async {
        final client = MockClient((request) async {
          if (request.url.path.endsWith('/bookings/host') &&
              request.method == 'GET') {
            return _jsonRes({
              'totalItem': 1,
              'totalPage': 1,
              'page': 1,
              'pageSize': 10,
              'items': [_bookingJson(id: 8, status: 'pending')],
            });
          }
          if (request.url.path.endsWith('/bookings/host/confirm/8') &&
              request.method == 'PATCH') {
            return _jsonRes({'item': _bookingJson(id: 8, status: 'confirmed')});
          }
          if (request.url.path.endsWith('/bookings/host/cancel/8') &&
              request.method == 'PATCH') {
            return _jsonRes({'item': _bookingJson(id: 8, status: 'cancelled')});
          }
          return http.Response('Not found', 404);
        });

        final provider = HostBookingProvider();
        await http.runWithClient(() async {
          await provider.fetchBookings();
          expect(provider.bookings.single.isPending, isTrue);

          expect(await provider.confirmBooking(8), isTrue);
          expect(provider.bookings.single.status, 'confirmed');

          expect(await provider.cancelBooking(8), isTrue);
          expect(provider.bookings.single.isCancelled, isTrue);
        }, () => client);
      },
    );

    test(
      'ProfileProvider.fetchMyHostRequests parses GET /api/host/my-requests',
      () async {
        final client = MockClient((request) async {
          if (request.url.path.endsWith('/host/my-requests')) {
            return _jsonRes({
              'totalItem': 1,
              'totalPage': 1,
              'page': 1,
              'pageSize': 20,
              'items': [
                {
                  'id': 3,
                  'user_id': 9,
                  'cccd': '079099000999',
                  'so_dien_thoai': '0988777666',
                  'ly_do_dang_ky': 'Quản lý villa',
                  'trang_thai': 'approved',
                  'ghi_chu_admin': 'Hợp lệ',
                },
              ],
            });
          }
          return http.Response('Not found', 404);
        });

        final provider = ProfileProvider();
        await http.runWithClient(
          () => provider.fetchMyHostRequests(),
          () => client,
        );

        expect(provider.hostRequestErrorMessage, isNull);
        expect(provider.hostRequests.single.isApproved, isTrue);
        expect(provider.hostRequests.single.soDienThoai, '0988777666');
      },
    );

    test(
      'RoomService.getBusinessTypes parses GET /api/room/business-types',
      () async {
        final client = MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.path.endsWith('/room/business-types')) {
            return _jsonRes({
              'message': 'Lấy danh sách loại hình kinh doanh thành công',
              'items': [
                {'id': 1, 'ten_loai': 'Homestay'},
                {'id': 2, 'ten_loai': 'Biệt thự'},
                {'id': 0, 'ten_loai': 'Bản ghi lỗi'},
              ],
            });
          }
          return http.Response('Not found', 404);
        });

        final items = await http.runWithClient(
          () => RoomService().getBusinessTypes(),
          () => client,
        );

        expect(items, hasLength(2));
        expect(items[0].id, 1);
        expect(items[0].tenLoai, 'Homestay');
        expect(items[1].id, 2);
        expect(items[1].tenLoai, 'Biệt thự');
      },
    );

    test(
      'HostBookingModel normalizes guest avatar and calculates displayAmount across PAID/PENDING/unpaid',
      () {
        final unpaidEstimated = HostBookingModel.fromJson({
          ..._bookingJson(id: 10),
          'ngay_den': '2026-12-01T14:00:00',
          'ngay_di': '2026-12-01T18:00:00',
          'createdAt': '2026-11-30T09:15:00',
          'NguoiDung': {
            'id': 12,
            'name': 'Minh Khoa',
            'email': 'khoa@example.com',
            'avatar': '   ',
          },
          'ThanhToan': const [],
        });

        expect(unpaidEstimated.guest?.avatar, isNull);
        expect(unpaidEstimated.nights, 1);
        expect(unpaidEstimated.displayAmount, 750000);
        expect(unpaidEstimated.amountLabel, 'Tạm tính');
        expect(unpaidEstimated.createdAt, isNotNull);

        final pendingBooking = HostBookingModel.fromJson(
          _bookingJson(id: 11, paymentStatus: 'PENDING'),
        );
        expect(pendingBooking.displayAmount, 1500000);
        expect(pendingBooking.amountLabel, 'Chờ thanh toán');

        final paidBooking = HostBookingModel.fromJson({
          ..._bookingJson(id: 12, paymentStatus: 'PAID'),
          'NguoiDung': {
            'id': 12,
            'name': 'Lan Anh',
            'email': 'lan@example.com',
            'avatar': 'https://example.com/avatar.jpg',
          },
        });
        expect(paidBooking.guest?.avatar, 'https://example.com/avatar.jpg');
        expect(paidBooking.displayAmount, 1500000);
        expect(paidBooking.amountLabel, 'Đã thanh toán');
      },
    );

    test(
      'HostRoomPayload serializes pet policy and HostBookingModel parses breakdown',
      () {
        const payload = HostRoomPayload(
          tenPhong: 'Villa Thú Cưng',
          khach: 6,
          phongNgu: 2,
          giuong: 3,
          phongTam: 2,
          moTa: 'Rộng rãi cho gia đình và thú cưng',
          giaTien: 1200000,
          mayGiat: true,
          banLa: false,
          tiVi: true,
          dieuHoa: true,
          wifi: true,
          bep: true,
          doXe: true,
          hoBoi: false,
          choPhepThuCung: true,
          soThuCungToiDa: 2,
          idViTri: 1,
          loaiHinhId: 2,
        );

        final fields = payload.toMultipartFields();
        expect(fields['cho_phep_thu_cung'], 'true');
        expect(fields['so_thu_cung_toi_da'], '2');

        final hostBooking = HostBookingModel.fromJson({
          ..._bookingJson(id: 22),
          'so_luong_khach': 4,
          'so_nguoi_lon': 2,
          'so_tre_em': 2,
          'so_thu_cung': 1,
          'gia_don_vi': 900000,
          'tong_tien': 1800000,
          'TreEmDatPhong': [
            {'id': 1, 'tuoi': 0},
            {'id': 2, 'tuoi': 8},
          ],
        });

        expect(hostBooking.adultsCount, 2);
        expect(hostBooking.childrenCount, 2);
        expect(hostBooking.petsCount, 1);
        expect(hostBooking.childAges, [0, 8]);
        expect(hostBooking.unitPrice, 900000);
        expect(hostBooking.totalAmount, 1800000);
        expect(hostBooking.checkIn.isUtc, isFalse);
        expect(hostBooking.guestSummaryText, contains('1 thú cưng'));
      },
    );
  });
}
