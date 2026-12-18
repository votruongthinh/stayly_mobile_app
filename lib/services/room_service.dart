import 'dart:async';
import 'dart:convert';

import 'package:app_stayly/core/utils/env.dart';
import 'package:app_stayly/core/utils/json_parse.dart';
import 'package:app_stayly/models/host/host_room_page.dart';
import 'package:app_stayly/models/host/host_room_payload.dart';
import 'package:app_stayly/models/host/host_room_type_payload.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/models/room/room_search_query.dart';
import 'package:app_stayly/services/api_exception.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'auth_service.dart';
import 'profile_service.dart';

const _roomRequestTimeout = Duration(seconds: 15);
const _roomUploadTimeout = Duration(seconds: 30);

class RoomException extends ApiException {
  const RoomException(super.message, {super.statusCode});
}

class RoomImageSelectionResult {
  const RoomImageSelectionResult({
    required this.acceptedFiles,
    required this.acceptedFingerprints,
    this.skippedDuplicateCount = 0,
    this.skippedOversizedCount = 0,
    this.skippedInvalidTypeCount = 0,
    this.skippedOverLimitCount = 0,
  });

  final List<XFile> acceptedFiles;
  final List<String> acceptedFingerprints;
  final int skippedDuplicateCount;
  final int skippedOversizedCount;
  final int skippedInvalidTypeCount;
  final int skippedOverLimitCount;

  bool get hasSkipped =>
      skippedDuplicateCount > 0 ||
      skippedOversizedCount > 0 ||
      skippedInvalidTypeCount > 0 ||
      skippedOverLimitCount > 0;

  String buildSummaryMessage() {
    final reasons = <String>[];
    if (skippedDuplicateCount > 0) {
      reasons.add('$skippedDuplicateCount ảnh trùng lặp');
    }
    if (skippedOversizedCount > 0) {
      reasons.add('$skippedOversizedCount ảnh vượt quá 5 MB');
    }
    if (skippedInvalidTypeCount > 0) {
      reasons.add('$skippedInvalidTypeCount tệp không hợp lệ');
    }
    if (skippedOverLimitCount > 0) {
      reasons.add(
        '$skippedOverLimitCount ảnh vượt giới hạn ${RoomService.maxRoomImages} ảnh/phòng',
      );
    }
    return 'Đã bỏ qua ${reasons.join(', ')}.';
  }
}

class RoomPageResult {
  const RoomPageResult({
    required this.items,
    required this.totalItem,
    required this.totalPage,
    required this.page,
    required this.pageSize,
  });

  final List<RoomModel> items;
  final int totalItem;
  final int totalPage;
  final int page;
  final int pageSize;

  bool get hasMore => page < totalPage;
}

class _PreparedImageUpload {
  const _PreparedImageUpload({
    required this.bytes,
    required this.filename,
    required this.mediaType,
  });

  final List<int> bytes;
  final String filename;
  final http.MediaType mediaType;
}

class RoomService {
  /// Giới hạn số lượng ảnh tối đa mỗi phòng khớp với `MAX_ROOM_IMAGES = 10` ở Backend.
  static const int maxRoomImages = 10;

  /// Giới hạn số lượng ảnh tối đa mỗi hạng phòng khớp với `MAX_ROOM_TYPE_IMAGES = 5` ở Backend.
  static const int maxRoomTypeImages = 5;

  /// Giới hạn dung lượng tối đa mỗi ảnh (`5 MB`) khớp với `MAX_FILE_SIZE` ở Backend.
  static const int maxRoomImageBytes = ProfileService.maxAvatarSizeBytes;

  static String computeImageFingerprint(List<int> bytes) {
    const k = <int>[
      0x428a2f98,
      0x71374491,
      0xb5c0fbcf,
      0xe9b5dba5,
      0x3956c25b,
      0x59f111f1,
      0x923f82a4,
      0xab1c5ed5,
      0xd807aa98,
      0x12835b01,
      0x243185be,
      0x550c7dc3,
      0x72be5d74,
      0x80deb1fe,
      0x9bdc06a7,
      0xc19bf174,
      0xe49b69c1,
      0xefbe4786,
      0x0fc19dc6,
      0x240ca1cc,
      0x2de92c6f,
      0x4a7484aa,
      0x5cb0a9dc,
      0x76f988da,
      0x983e5152,
      0xa831c66d,
      0xb00327c8,
      0xbf597fc7,
      0xc6e00bf3,
      0xd5a79147,
      0x06ca6351,
      0x14292967,
      0x27b70a85,
      0x2e1b2138,
      0x4d2c6dfc,
      0x53380d13,
      0x650a7354,
      0x766a0abb,
      0x81c2c92e,
      0x92722c85,
      0xa2bfe8a1,
      0xa81a664b,
      0xc24b8b70,
      0xc76c51a3,
      0xd192e819,
      0xd6990624,
      0xf40e3585,
      0x106aa070,
      0x19a4c116,
      0x1e376c08,
      0x2748774c,
      0x34b0bcb5,
      0x391c0cb3,
      0x4ed8aa4a,
      0x5b9cca4f,
      0x682e6ff3,
      0x748f82ee,
      0x78a5636f,
      0x84c87814,
      0x8cc70208,
      0x90befffa,
      0xa4506ceb,
      0xbef9a3f7,
      0xc67178f2,
    ];
    final h = <int>[
      0x6a09e667,
      0xbb67ae85,
      0x3c6ef372,
      0xa54ff53a,
      0x510e527f,
      0x9b05688c,
      0x1f83d9ab,
      0x5be0cd19,
    ];

    final bitLength = bytes.length * 8;
    final paddedLength = ((bytes.length + 9 + 63) ~/ 64) * 64;
    final padded = List<int>.filled(paddedLength, 0);
    for (var i = 0; i < bytes.length; i++) {
      padded[i] = bytes[i] & 0xff;
    }
    padded[bytes.length] = 0x80;
    for (var i = 0; i < 8; i++) {
      padded[paddedLength - 1 - i] = (bitLength >> (i * 8)) & 0xff;
    }

    int rotr(int x, int n) =>
        ((x & 0xffffffff) >> n) | ((x << (32 - n)) & 0xffffffff);

    final w = List<int>.filled(64, 0);
    for (var offset = 0; offset < paddedLength; offset += 64) {
      for (var i = 0; i < 16; i++) {
        final idx = offset + i * 4;
        w[i] =
            ((padded[idx] & 0xff) << 24) |
            ((padded[idx + 1] & 0xff) << 16) |
            ((padded[idx + 2] & 0xff) << 8) |
            (padded[idx + 3] & 0xff);
      }
      for (var i = 16; i < 64; i++) {
        final s0 =
            rotr(w[i - 15], 7) ^
            rotr(w[i - 15], 18) ^
            ((w[i - 15] & 0xffffffff) >> 3);
        final s1 =
            rotr(w[i - 2], 17) ^
            rotr(w[i - 2], 19) ^
            ((w[i - 2] & 0xffffffff) >> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
      }

      var a = h[0], b = h[1], c = h[2], d = h[3];
      var e = h[4], f = h[5], g = h[6], hh = h[7];

      for (var i = 0; i < 64; i++) {
        final s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
        final ch = (e & f) ^ ((~e) & g);
        final temp1 = (hh + s1 + ch + k[i] + w[i]) & 0xffffffff;
        final s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (s0 + maj) & 0xffffffff;

        hh = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xffffffff;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xffffffff;
      }

      h[0] = (h[0] + a) & 0xffffffff;
      h[1] = (h[1] + b) & 0xffffffff;
      h[2] = (h[2] + c) & 0xffffffff;
      h[3] = (h[3] + d) & 0xffffffff;
      h[4] = (h[4] + e) & 0xffffffff;
      h[5] = (h[5] + f) & 0xffffffff;
      h[6] = (h[6] + g) & 0xffffffff;
      h[7] = (h[7] + hh) & 0xffffffff;
    }

    return h.map((v) => v.toRadixString(16).padLeft(8, '0')).join();
  }

  static Future<RoomImageSelectionResult> filterSelectableImages({
    required List<XFile> candidates,
    required int availableSlots,
    Set<String> existingFingerprints = const {},
  }) async {
    final acceptedFiles = <XFile>[];
    final acceptedFingerprints = <String>[];
    final seenFingerprints = <String>{...existingFingerprints};
    var skippedDuplicateCount = 0;
    var skippedOversizedCount = 0;
    var skippedInvalidTypeCount = 0;
    var skippedOverLimitCount = 0;

    for (final file in candidates) {
      final List<int> bytes;
      try {
        bytes = await file.readAsBytes();
      } catch (_) {
        skippedInvalidTypeCount++;
        continue;
      }

      if (bytes.isEmpty) {
        skippedInvalidTypeCount++;
        continue;
      }

      if (bytes.length > maxRoomImageBytes) {
        skippedOversizedCount++;
        continue;
      }

      try {
        await ProfileService.validateAvatarFile(file);
      } on ProfileException catch (error) {
        if (error.message.contains('5MB')) {
          skippedOversizedCount++;
        } else {
          skippedInvalidTypeCount++;
        }
        continue;
      }

      final fingerprint = computeImageFingerprint(bytes);
      if (!seenFingerprints.add(fingerprint)) {
        skippedDuplicateCount++;
        continue;
      }

      if (acceptedFiles.length >= availableSlots) {
        skippedOverLimitCount++;
        continue;
      }

      acceptedFiles.add(file);
      acceptedFingerprints.add(fingerprint);
    }

    return RoomImageSelectionResult(
      acceptedFiles: acceptedFiles,
      acceptedFingerprints: acceptedFingerprints,
      skippedDuplicateCount: skippedDuplicateCount,
      skippedOversizedCount: skippedOversizedCount,
      skippedInvalidTypeCount: skippedInvalidTypeCount,
      skippedOverLimitCount: skippedOverLimitCount,
    );
  }

  Future<List<BusinessTypeModel>> getBusinessTypes() async {
    return _runRoomRequest(
      fallbackError: 'Không thể tải danh sách loại hình kinh doanh.',
      action: () async {
        final uri = Uri.parse('$baseUrl/room/business-types');
        final response = await http
            .get(uri, headers: const {'Content-Type': 'application/json'})
            .timeout(_roomRequestTimeout);
        final decoded = _decodeOrThrow(
          response,
          fallbackError: 'Không thể tải danh sách loại hình kinh doanh.',
        );
        final data = _extractDataMap(decoded);
        final rawItems = data['items'];
        if (rawItems is! List) {
          throw const FormatException('Invalid business types payload');
        }
        return rawItems
            .whereType<Map<String, dynamic>>()
            .map(BusinessTypeModel.fromJson)
            .where((item) => item.id > 0)
            .toList(growable: false);
      },
    );
  }

  Future<HostRoomPage> getMyRooms({
    int page = 1,
    int pageSize = 10,
    String? tenPhong,
    String? trangThai,
  }) async {
    return _runRoomRequest(
      fallbackError: 'Không thể tải danh sách phòng của Host.',
      action: () async {
        final normalizedStatus = trangThai?.trim().toLowerCase();
        final uri = Uri.parse('$baseUrl/room/my-rooms').replace(
          queryParameters: {
            'page': page.toString(),
            'pageSize': pageSize.toString(),
            if (tenPhong != null && tenPhong.trim().isNotEmpty)
              'ten_phong': tenPhong.trim(),
            if (normalizedStatus != null &&
                normalizedStatus.isNotEmpty &&
                normalizedStatus != 'all')
              'trang_thai': normalizedStatus,
          },
        );
        final response = await AuthService.authorizedSend(
          (headers) => http.get(uri, headers: headers),
        ).timeout(_roomRequestTimeout);
        final decoded = _decodeOrThrow(
          response,
          fallbackError: 'Không thể tải danh sách phòng của Host.',
        );
        return HostRoomPage.fromJson(_extractDataMap(decoded));
      },
    );
  }

  Future<HostRoomPage> getAdminRooms({
    int page = 1,
    int pageSize = 10,
    String? tenPhong,
    String? trangThai,
    int? viTriId,
    int? loaiHinhId,
  }) async {
    return _runRoomRequest(
      fallbackError: 'Không thể tải danh sách phòng quản trị.',
      action: () async {
        final normalizedStatus = trangThai?.trim().toLowerCase();
        final uri = Uri.parse('$baseUrl/room/admin').replace(
          queryParameters: {
            'page': page.toString(),
            'pageSize': pageSize.toString(),
            if (tenPhong != null && tenPhong.trim().isNotEmpty)
              'ten_phong': tenPhong.trim(),
            if (normalizedStatus != null &&
                normalizedStatus.isNotEmpty &&
                normalizedStatus != 'all')
              'trang_thai': normalizedStatus,
            if (viTriId != null) 'vi_tri_id': viTriId.toString(),
            if (loaiHinhId != null) 'loai_hinh_id': loaiHinhId.toString(),
          },
        );
        final response = await AuthService.authorizedSend(
          (headers) => http.get(uri, headers: headers),
        ).timeout(_roomRequestTimeout);
        final decoded = _decodeOrThrow(
          response,
          fallbackError: 'Không thể tải danh sách phòng quản trị.',
        );
        return HostRoomPage.fromJson(_extractDataMap(decoded));
      },
    );
  }

  Future<RoomModel> getAdminRoomById(int roomId) async {
    return _runRoomRequest(
      fallbackError: 'Không thể tải chi tiết phòng quản trị.',
      action: () async {
        final uri = Uri.parse('$baseUrl/room/admin/$roomId');
        final response = await AuthService.authorizedSend(
          (headers) => http.get(uri, headers: headers),
        ).timeout(_roomRequestTimeout);
        final decoded = _decodeOrThrow(
          response,
          fallbackError: 'Không thể tải chi tiết phòng quản trị.',
        );
        return RoomModel.fromJson(_extractSingleRoomItem(decoded));
      },
    );
  }

  Future<String> approveRoomByAdmin(int roomId) async {
    return _runRoomRequest(
      fallbackError: 'Không thể duyệt phòng.',
      action: () async {
        final uri = Uri.parse('$baseUrl/room/admin/approve/$roomId');
        final response = await AuthService.authorizedSend(
          (headers) => http.patch(uri, headers: headers),
        ).timeout(_roomRequestTimeout);
        final decoded = _decodeOrThrow(
          response,
          fallbackError: 'Không thể duyệt phòng.',
        );
        if (decoded is Map<String, dynamic>) {
          final data = decoded['data'];
          final nested = data is Map<String, dynamic> ? data['message'] : null;
          final msg = nested ?? decoded['message'];
          if (msg is String && msg.trim().isNotEmpty) {
            return msg.trim();
          }
        }
        return 'Duyệt phòng thành công.';
      },
    );
  }

  Future<RoomModel> createRoom({
    required HostRoomPayload payload,
    List<XFile> images = const [],
  }) async {
    final preparedImages = await _prepareUploadImages(images);
    return _runRoomRequest(
      fallbackError: 'Không thể tạo phòng mới.',
      action: () async {
        final uri = Uri.parse('$baseUrl/room');
        final timeout = preparedImages.isEmpty
            ? _roomRequestTimeout
            : _roomUploadTimeout;
        final response = await AuthService.authorizedMultipartSend(() async {
          final request = http.MultipartRequest('POST', uri)
            ..fields.addAll(payload.toMultipartFields());
          await _attachPreparedImages(request, preparedImages);
          return request;
        }).timeout(timeout);
        final decoded = _decodeOrThrow(
          response,
          fallbackError: 'Không thể tạo phòng mới.',
        );
        return RoomModel.fromJson(_extractSingleRoomItem(decoded));
      },
    );
  }

  Future<RoomModel> updateRoom({
    required int roomId,
    required HostRoomPayload payload,
    List<XFile> newImages = const [],
  }) async {
    final preparedImages = await _prepareUploadImages(newImages);
    return _runRoomRequest(
      fallbackError: 'Không thể cập nhật thông tin phòng.',
      action: () async {
        final uri = Uri.parse('$baseUrl/room/$roomId');
        final timeout = preparedImages.isEmpty
            ? _roomRequestTimeout
            : _roomUploadTimeout;
        final response = await AuthService.authorizedMultipartSend(() async {
          final request = http.MultipartRequest('PATCH', uri)
            ..fields.addAll(payload.toMultipartFields());
          await _attachPreparedImages(request, preparedImages);
          return request;
        }).timeout(timeout);
        final decoded = _decodeOrThrow(
          response,
          fallbackError: 'Không thể cập nhật thông tin phòng.',
        );
        return RoomModel.fromJson(_extractSingleRoomItem(decoded));
      },
    );
  }

  Future<void> deleteRoom(int roomId) async {
    await _runRoomRequest<void>(
      fallbackError: 'Không thể xóa phòng.',
      action: () async {
        final uri = Uri.parse('$baseUrl/room/$roomId');
        final response = await AuthService.authorizedSend(
          (headers) => http.delete(uri, headers: headers),
        ).timeout(_roomRequestTimeout);
        _decodeOrThrow(response, fallbackError: 'Không thể xóa phòng.');
      },
    );
  }

  Future<List<RoomImageModel>> getRoomImages(int roomId) async {
    return _runRoomRequest(
      fallbackError: 'Không thể tải danh sách hình ảnh phòng.',
      action: () async {
        final uri = Uri.parse('$baseUrl/room/$roomId/images');
        final response = await http
            .get(uri, headers: const {'Content-Type': 'application/json'})
            .timeout(_roomRequestTimeout);
        final decoded = _decodeOrThrow(
          response,
          fallbackError: 'Không thể tải danh sách hình ảnh phòng.',
        );
        return _extractRoomImageList(decoded);
      },
    );
  }

  Future<List<RoomImageModel>> addRoomImages({
    required int roomId,
    required List<XFile> images,
  }) async {
    if (images.isEmpty) {
      throw const RoomException('Vui lòng chọn ít nhất 1 hình ảnh.');
    }
    final preparedImages = await _prepareUploadImages(images);
    return _runRoomRequest(
      fallbackError: 'Không thể tải thêm hình ảnh cho phòng.',
      action: () async {
        final uri = Uri.parse('$baseUrl/room/$roomId/images');
        final response = await AuthService.authorizedMultipartSend(() async {
          final request = http.MultipartRequest('POST', uri);
          await _attachPreparedImages(request, preparedImages);
          return request;
        }).timeout(_roomUploadTimeout);
        final decoded = _decodeOrThrow(
          response,
          fallbackError: 'Không thể tải thêm hình ảnh cho phòng.',
        );
        final parsed = _extractRoomImageList(
          decoded,
          allowEmptyItemImages: true,
        );
        if (parsed.isNotEmpty) return parsed;
        return getRoomImages(roomId);
      },
    );
  }

  Future<RoomImageModel> setPrimaryRoomImage({
    required int roomId,
    required int imageId,
  }) async {
    return _runRoomRequest(
      fallbackError: 'Không thể đặt ảnh đại diện cho phòng.',
      action: () async {
        final uri = Uri.parse('$baseUrl/room/$roomId/images/$imageId/primary');
        final response = await AuthService.authorizedSend(
          (headers) => http.patch(uri, headers: headers),
        ).timeout(_roomRequestTimeout);
        final decoded = _decodeOrThrow(
          response,
          fallbackError: 'Không thể đặt ảnh đại diện cho phòng.',
        );
        final data = _extractDataMap(decoded);
        final item = data['item'];
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Missing updated primary image');
        }
        return RoomImageModel.fromJson(item);
      },
    );
  }

  Future<List<RoomImageModel>> updateRoomImagesOrder({
    required int roomId,
    required List<RoomImageOrderInput> orders,
  }) async {
    if (orders.isEmpty) {
      throw const RoomException('Danh sách thứ tự ảnh không được rỗng.');
    }
    return _runRoomRequest(
      fallbackError: 'Không thể cập nhật thứ tự ảnh phòng.',
      action: () async {
        final uri = Uri.parse('$baseUrl/room/$roomId/images/order');
        final payload = jsonEncode({
          'orders': orders.map((e) => e.toJson()).toList(),
        });
        final response = await AuthService.authorizedSend(
          (headers) => http.patch(uri, headers: headers, body: payload),
        ).timeout(_roomRequestTimeout);
        final decoded = _decodeOrThrow(
          response,
          fallbackError: 'Không thể cập nhật thứ tự ảnh phòng.',
        );
        return _extractRoomImageList(decoded);
      },
    );
  }

  Future<List<SleepingAreaModel>> replaceSleepingAreas({
    required int roomId,
    required List<SleepingAreaModel> areas,
  }) async {
    return _runRoomRequest(
      fallbackError: 'Không thể lưu bố trí chỗ ngủ.',
      action: () async {
        final uri = Uri.parse('$baseUrl/room/$roomId/sleeping-areas');
        final payload = jsonEncode({
          'khu_vuc': areas.map((area) => area.toJson()).toList(),
        });
        final response = await AuthService.authorizedSend(
          (headers) => http.put(uri, headers: headers, body: payload),
        ).timeout(_roomRequestTimeout);
        final decoded = _decodeOrThrow(
          response,
          fallbackError: 'Không thể lưu bố trí chỗ ngủ.',
        );
        return SleepingAreaModel.listFromJson(
          _extractDataMap(decoded)['items'],
        );
      },
    );
  }

  Future<void> deleteRoomImage({
    required int roomId,
    required int imageId,
  }) async {
    await _runRoomRequest<void>(
      fallbackError: 'Không thể xóa hình ảnh khỏi phòng.',
      action: () async {
        final uri = Uri.parse('$baseUrl/room/$roomId/images/$imageId');
        final response = await AuthService.authorizedSend(
          (headers) => http.delete(uri, headers: headers),
        ).timeout(_roomRequestTimeout);
        _decodeOrThrow(
          response,
          fallbackError: 'Không thể xóa hình ảnh khỏi phòng.',
        );
      },
    );
  }

  /// Lấy danh sách hạng phòng của khách sạn.
  /// - Khách: `GET /api/room/:id/room-types` (công khai, chỉ hạng đang mở bán).
  /// - Host/Admin (`includeInactive`): `GET /api/room/:id/room-types/manage` (cần đăng nhập, kể cả hạng tạm ngưng).
  Future<List<RoomTypeModel>> getRoomTypes(
    int roomId, {
    bool includeInactive = false,
  }) async {
    return _runRoomRequest(
      fallbackError: 'Không thể tải danh sách hạng phòng.',
      action: () async {
        final http.Response response;
        if (includeInactive) {
          final uri = Uri.parse('$baseUrl/room/$roomId/room-types/manage');
          response = await AuthService.authorizedSend(
            (headers) => http.get(uri, headers: headers),
          ).timeout(_roomRequestTimeout);
        } else {
          final uri = Uri.parse('$baseUrl/room/$roomId/room-types');
          response = await http
              .get(uri, headers: const {'Content-Type': 'application/json'})
              .timeout(_roomRequestTimeout);
        }
        final decoded = _decodeOrThrow(
          response,
          fallbackError: 'Không thể tải danh sách hạng phòng.',
        );
        final data = _extractDataMap(decoded);
        final rawItems = data['items'];
        if (rawItems is! List) return const [];
        return rawItems
            .whereType<Map<String, dynamic>>()
            .map(RoomTypeModel.fromJson)
            .where((item) => item.id > 0)
            .toList(growable: false);
      },
    );
  }

  Future<RoomTypeModel> createRoomType({
    required int roomId,
    required HostRoomTypePayload payload,
    List<XFile> images = const [],
  }) async {
    if (images.length > maxRoomTypeImages) {
      throw const RoomException(
        'Mỗi hạng phòng tối đa $maxRoomTypeImages hình ảnh.',
      );
    }
    final preparedImages = await _prepareUploadImages(images);
    return _runRoomRequest(
      fallbackError: 'Không thể tạo hạng phòng mới.',
      action: () async {
        final uri = Uri.parse('$baseUrl/room/$roomId/room-types');
        final timeout = preparedImages.isEmpty
            ? _roomRequestTimeout
            : _roomUploadTimeout;
        final response = await AuthService.authorizedMultipartSend(() async {
          final request = http.MultipartRequest('POST', uri)
            ..fields.addAll(payload.toMultipartFields());
          await _attachPreparedImages(request, preparedImages);
          return request;
        }).timeout(timeout);
        final decoded = _decodeOrThrow(
          response,
          fallbackError: 'Không thể tạo hạng phòng mới.',
        );
        final data = _extractDataMap(decoded);
        final item = data['item'];
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Invalid created room type payload');
        }
        return RoomTypeModel.fromJson(item);
      },
    );
  }

  Future<RoomTypeModel> updateRoomType({
    required int roomId,
    required int roomTypeId,
    required HostRoomTypePayload payload,
    List<XFile> newImages = const [],
  }) async {
    if (newImages.length > maxRoomTypeImages) {
      throw const RoomException(
        'Mỗi hạng phòng tối đa $maxRoomTypeImages hình ảnh.',
      );
    }
    final preparedImages = await _prepareUploadImages(newImages);
    return _runRoomRequest(
      fallbackError: 'Không thể cập nhật hạng phòng.',
      action: () async {
        final uri = Uri.parse('$baseUrl/room/$roomId/room-types/$roomTypeId');
        final timeout = preparedImages.isEmpty
            ? _roomRequestTimeout
            : _roomUploadTimeout;
        final response = await AuthService.authorizedMultipartSend(() async {
          final request = http.MultipartRequest('PATCH', uri)
            ..fields.addAll(payload.toMultipartFields());
          await _attachPreparedImages(request, preparedImages);
          return request;
        }).timeout(timeout);
        final decoded = _decodeOrThrow(
          response,
          fallbackError: 'Không thể cập nhật hạng phòng.',
        );
        final data = _extractDataMap(decoded);
        final item = data['item'];
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Invalid updated room type payload');
        }
        return RoomTypeModel.fromJson(item);
      },
    );
  }

  Future<void> deleteRoomType({
    required int roomId,
    required int roomTypeId,
  }) async {
    await _runRoomRequest<void>(
      fallbackError: 'Không thể xóa hạng phòng.',
      action: () async {
        final uri = Uri.parse('$baseUrl/room/$roomId/room-types/$roomTypeId');
        final response = await AuthService.authorizedSend(
          (headers) => http.delete(uri, headers: headers),
        ).timeout(_roomRequestTimeout);
        _decodeOrThrow(response, fallbackError: 'Không thể xóa hạng phòng.');
      },
    );
  }

  Future<void> setPrimaryRoomTypeImage({
    required int roomId,
    required int roomTypeId,
    required int imageId,
  }) async {
    await _runRoomRequest<void>(
      fallbackError: 'Không thể đặt ảnh đại diện cho hạng phòng.',
      action: () async {
        final uri = Uri.parse(
          '$baseUrl/room/$roomId/room-types/$roomTypeId/images/$imageId/primary',
        );
        final response = await AuthService.authorizedSend(
          (headers) => http.patch(uri, headers: headers),
        ).timeout(_roomRequestTimeout);
        _decodeOrThrow(
          response,
          fallbackError: 'Không thể đặt ảnh đại diện cho hạng phòng.',
        );
      },
    );
  }

  Future<void> deleteRoomTypeImage({
    required int roomId,
    required int roomTypeId,
    required int imageId,
  }) async {
    await _runRoomRequest<void>(
      fallbackError: 'Không thể xóa ảnh hạng phòng.',
      action: () async {
        final uri = Uri.parse(
          '$baseUrl/room/$roomId/room-types/$roomTypeId/images/$imageId',
        );
        final response = await AuthService.authorizedSend(
          (headers) => http.delete(uri, headers: headers),
        ).timeout(_roomRequestTimeout);
        _decodeOrThrow(
          response,
          fallbackError: 'Không thể xóa ảnh hạng phòng.',
        );
      },
    );
  }

  Future<List<RoomModel>> getFeaturedHomeRooms({int limit = 6}) async {
    final safeLimit = limit.clamp(1, 12);
    try {
      final uri = Uri.parse(
        '$baseUrl/room/featured-home',
      ).replace(queryParameters: {'limit': safeLimit.toString()});
      final res = await http
          .get(uri, headers: const {'Content-Type': 'application/json'})
          .timeout(_roomRequestTimeout);
      final bodyText = utf8.decode(res.bodyBytes);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(bodyText);
        final rawItems = _extractRoomItems(decoded);
        return rawItems
            .whereType<Map<String, dynamic>>()
            .map(RoomModel.fromJson)
            .toList(growable: false);
      }

      throw RoomException(
        _extractErrorMessage(
          bodyText,
          fallback: 'Không thể tải danh sách phòng đề xuất.',
        ),
        statusCode: res.statusCode,
      );
    } on RoomException {
      rethrow;
    } on TimeoutException {
      throw const RoomException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const RoomException(
        'Dữ liệu phòng đề xuất từ máy chủ không hợp lệ.',
      );
    } on http.ClientException {
      throw const RoomException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra mạng.',
      );
    } catch (_) {
      throw const RoomException('Đã xảy ra lỗi khi tải phòng đề xuất.');
    }
  }

  Future<RoomPageResult> searchRoomsPage(
    RoomSearchQuery query, {
    int? page,
    int? pageSize,
  }) async {
    final effectivePageSize = pageSize ?? query.pageSize;
    try {
      String dateOnly(DateTime d) =>
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

      final tenPhong = query.tenPhong?.trim() ?? '';
      final sort = query.sort?.trim() ?? '';
      final checkIn = query.checkIn;
      final checkOut = query.checkOut;
      final queryParams = <String, String>{
        if (page != null && page >= 1) 'page': page.toString(),
        if (effectivePageSize >= 1) 'pageSize': effectivePageSize.toString(),
        if (tenPhong.isNotEmpty) 'ten_phong': tenPhong,
        if (query.loaiHinhId != null)
          'loai_hinh_id': query.loaiHinhId.toString(),
        if (query.viTriId != null) 'id_vi_tri': query.viTriId.toString(),
        if (query.minPrice != null)
          'minPrice': query.minPrice!.round().toString(),
        if (query.maxPrice != null)
          'maxPrice': query.maxPrice!.round().toString(),
        if (query.minGuests != null) 'khach': query.minGuests.toString(),
        if (query.roomCount > 1) 'so_phong': query.roomCount.toString(),
        if (query.phongNgu != null) 'phong_ngu': query.phongNgu.toString(),
        if (query.phongTam != null) 'phong_tam': query.phongTam.toString(),
        if (query.giuong != null) 'giuong': query.giuong.toString(),
        if (query.petsOnly) 'cho_phep_thu_cung': 'true',
        if ((query.minPets ?? 0) > 0) 'so_thu_cung': query.minPets.toString(),
        if (checkIn != null && checkOut != null) ...{
          'checkIn': dateOnly(checkIn),
          'checkOut': dateOnly(checkOut),
        },
        if (sort.isNotEmpty) 'sort': sort,
        if (query.wifiOnly) 'wifi': 'true',
        if (query.poolOnly) 'ho_boi': 'true',
        if (query.acOnly) 'dieu_hoa': 'true',
        if (query.kitchenOnly) 'bep': 'true',
        if (query.parkingOnly) 'do_xe': 'true',
        if (query.tvOnly) 'ti_vi': 'true',
        if (query.ironOnly) 'ban_la': 'true',
        if (query.washerOnly) 'may_giat': 'true',
        if (query.fridgeOnly) 'tu_lanh': 'true',
        if (query.cookwareOnly) 'dung_cu_nau_an': 'true',
        if (query.bbqOnly) 'bbq': 'true',
        if (query.kidsPlayOnly) 'khu_vui_choi_tre_em': 'true',
        if (query.babyGearOnly) 'tien_ich_tre_em': 'true',
      };
      final baseUri = Uri.parse('$baseUrl/room');
      final uri = queryParams.isNotEmpty
          ? baseUri.replace(queryParameters: queryParams)
          : baseUri;

      final res = await http
          .get(uri, headers: const {'Content-Type': 'application/json'})
          .timeout(_roomRequestTimeout);

      final bodyText = utf8.decode(res.bodyBytes);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(bodyText);
        final rawItems = _extractRoomItems(decoded);
        final items = rawItems
            .whereType<Map<String, dynamic>>()
            .map(RoomModel.fromJson)
            .toList(growable: false);

        var totalItem = items.length;
        var totalPage = 1;
        var currentPage = page ?? 1;
        var currentPageSize = effectivePageSize;

        if (decoded is Map<String, dynamic>) {
          final data = decoded['data'] is Map<String, dynamic>
              ? decoded['data'] as Map<String, dynamic>
              : decoded;
          totalItem = parseJsonInt(data['totalItem']) ?? items.length;
          totalPage = parseJsonInt(data['totalPage']) ?? 1;
          currentPage = parseJsonInt(data['page']) ?? currentPage;
          currentPageSize = parseJsonInt(data['pageSize']) ?? currentPageSize;
        }

        return RoomPageResult(
          items: items,
          totalItem: totalItem,
          totalPage: totalPage,
          page: currentPage,
          pageSize: currentPageSize,
        );
      }

      throw RoomException(
        _extractErrorMessage(bodyText),
        statusCode: res.statusCode,
      );
    } on RoomException {
      rethrow;
    } on TimeoutException {
      throw const RoomException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const RoomException('Dữ liệu phòng từ máy chủ không hợp lệ.');
    } on http.ClientException {
      throw const RoomException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra mạng.',
      );
    } catch (_) {
      throw const RoomException('Đã xảy ra lỗi khi tải danh sách phòng.');
    }
  }

  Future<RoomModel> getRoomById(int roomId) async {
    try {
      final uri = Uri.parse('$baseUrl/room/$roomId');
      final res = await http
          .get(uri, headers: const {'Content-Type': 'application/json'})
          .timeout(_roomRequestTimeout);

      final bodyText = utf8.decode(res.bodyBytes);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(bodyText);
        final item = _extractSingleRoomItem(decoded);
        return RoomModel.fromJson(item);
      }

      throw RoomException(
        _extractErrorMessage(
          bodyText,
          fallback: 'Không thể tải thông tin chi tiết phòng.',
        ),
        statusCode: res.statusCode,
      );
    } on RoomException {
      rethrow;
    } on TimeoutException {
      throw const RoomException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const RoomException('Dữ liệu chi tiết phòng không hợp lệ.');
    } on http.ClientException {
      throw const RoomException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra mạng.',
      );
    } catch (_) {
      throw const RoomException('Đã xảy ra lỗi khi tải chi tiết phòng.');
    }
  }

  Future<T> _runRoomRequest<T>({
    required String fallbackError,
    required Future<T> Function() action,
  }) async {
    try {
      return await action();
    } on RoomException {
      rethrow;
    } on AuthException catch (error) {
      throw RoomException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const RoomException('Kết nối đến máy chủ quá thời gian chờ.');
    } on FormatException {
      throw const RoomException('Dữ liệu phòng Host không hợp lệ.');
    } on http.ClientException {
      throw const RoomException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw RoomException(fallbackError);
    }
  }

  dynamic _decodeOrThrow(
    http.Response response, {
    required String fallbackError,
  }) {
    final bodyText = utf8.decode(response.bodyBytes);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw RoomException(
        _extractErrorMessage(bodyText, fallback: fallbackError),
        statusCode: response.statusCode,
      );
    }
    if (bodyText.trim().isEmpty) return const <String, dynamic>{};
    return jsonDecode(bodyText);
  }

  Future<List<_PreparedImageUpload>> _prepareUploadImages(
    List<XFile> images,
  ) async {
    if (images.isEmpty) return const [];
    if (images.length > maxRoomImages) {
      throw const RoomException(
        'Số lượng ảnh tối đa cho mỗi phòng là $maxRoomImages.',
      );
    }

    final prepared = <_PreparedImageUpload>[];
    final seenFingerprints = <String>{};
    for (var i = 0; i < images.length; i++) {
      final image = images[i];
      final http.MediaType mediaType;
      try {
        mediaType = await ProfileService.validateAvatarFile(image);
      } on ProfileException catch (error) {
        throw RoomException(error.message);
      }

      final List<int> bytes;
      try {
        bytes = await image.readAsBytes();
      } catch (_) {
        throw const RoomException(
          'Không thể đọc dữ liệu ảnh đã chọn. Vui lòng thử lại.',
        );
      }
      if (bytes.isEmpty) {
        throw const RoomException('Tệp ảnh rỗng hoặc không hợp lệ.');
      }
      if (bytes.length > maxRoomImageBytes) {
        throw const RoomException(
          'Dung lượng ảnh vượt quá giới hạn 5MB. Vui lòng chọn ảnh nhỏ hơn 5MB.',
        );
      }

      final fingerprint = computeImageFingerprint(bytes);
      if (!seenFingerprints.add(fingerprint)) {
        throw const RoomException(
          'Danh sách tải lên có hình ảnh bị trùng lặp. Vui lòng bỏ chọn ảnh giống nhau.',
        );
      }

      final filename = _resolveImageFileName(
        fileName: image.name,
        filePath: image.path,
        subtype: mediaType.subtype,
        index: i,
      );
      prepared.add(
        _PreparedImageUpload(
          bytes: bytes,
          filename: filename,
          mediaType: mediaType,
        ),
      );
    }
    return prepared;
  }

  Future<void> _attachPreparedImages(
    http.MultipartRequest request,
    List<_PreparedImageUpload> images,
  ) async {
    for (final image in images) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'hinh_anh',
          image.bytes,
          filename: image.filename,
          contentType: image.mediaType,
        ),
      );
    }
  }

  String _resolveImageFileName({
    required String fileName,
    required String filePath,
    required String subtype,
    required int index,
  }) {
    final normalizedName = fileName.trim();
    if (normalizedName.isNotEmpty && normalizedName.contains('.')) {
      return normalizedName;
    }
    final segments = filePath.replaceAll('\\', '/').split('/');
    final last = segments.isNotEmpty ? segments.last.trim() : '';
    if (last.isNotEmpty && last.contains('.')) return last;
    final ext = subtype == 'jpeg' ? 'jpg' : subtype;
    return 'room_${DateTime.now().millisecondsSinceEpoch}_$index.$ext';
  }

  List<RoomImageModel> _extractRoomImageList(
    dynamic decoded, {
    bool allowEmptyItemImages = false,
  }) {
    final data = _extractDataMap(decoded);
    final rawItems = data['items'];
    if (rawItems is List) {
      return rawItems
          .whereType<Map<String, dynamic>>()
          .map(RoomImageModel.fromJson)
          .toList(growable: false);
    }
    final item = data['item'];
    if (item is Map<String, dynamic> && item['HinhAnhPhong'] is List) {
      return (item['HinhAnhPhong'] as List)
          .whereType<Map<String, dynamic>>()
          .map(RoomImageModel.fromJson)
          .toList(growable: false);
    }
    if (allowEmptyItemImages) return const [];
    throw const FormatException('Invalid room images payload');
  }

  List<dynamic> _extractRoomItems(dynamic decoded) {
    if (decoded is List) {
      return decoded;
    }
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'];
      if (data is Map<String, dynamic> && data['items'] is List) {
        return data['items'] as List<dynamic>;
      }
      if (data is List) {
        return data;
      }
      if (decoded['items'] is List) {
        return decoded['items'] as List<dynamic>;
      }
    }
    throw const FormatException('Invalid room list payload');
  }

  Map<String, dynamic> _extractSingleRoomItem(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'];
      if (data is Map<String, dynamic>) {
        if (data['item'] is Map<String, dynamic>) {
          return data['item'] as Map<String, dynamic>;
        }
        if (data['id'] != null) {
          return data;
        }
      }
      if (decoded['item'] is Map<String, dynamic>) {
        return decoded['item'] as Map<String, dynamic>;
      }
      if (decoded['id'] != null) {
        return decoded;
      }
    }
    throw const FormatException('Invalid room detail payload');
  }

  String _extractErrorMessage(
    String body, {
    String fallback = 'Không thể tải danh sách phòng từ máy chủ.',
  }) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final msg = decoded['message'];
        if (msg is String && msg.isNotEmpty) return msg;
        if (msg is List && msg.isNotEmpty) return msg.first.toString();
      }
    } catch (_) {}
    return fallback;
  }
}

Map<String, dynamic> _extractDataMap(dynamic decoded) {
  if (decoded is Map<String, dynamic>) {
    final data = decoded['data'];
    if (data is Map<String, dynamic>) return data;
    if (decoded['items'] is List ||
        decoded['item'] is Map<String, dynamic> ||
        decoded['id'] != null) {
      return decoded;
    }
  }
  throw const FormatException('Payload không hợp lệ.');
}
