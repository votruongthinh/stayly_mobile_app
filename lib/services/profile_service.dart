import 'dart:async';
import 'dart:convert';

import 'package:app_stayly/core/utils/env.dart';
import 'package:app_stayly/models/admin/admin_models.dart';
import 'package:app_stayly/models/host/host_request_model.dart';
import 'package:app_stayly/models/profile/profile_model.dart';
import 'package:app_stayly/services/api_exception.dart';
import 'package:app_stayly/services/auth_service.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

const _profileRequestTimeout = Duration(seconds: 15);
const _avatarUploadTimeout = Duration(seconds: 30);

class ProfileException extends ApiException {
  const ProfileException(super.message, {super.statusCode});
}

class AvatarUploadResult {
  const AvatarUploadResult({
    required this.id,
    required this.name,
    required this.email,
    required this.avatarUrl,
    this.message,
  });

  final int id;
  final String name;
  final String email;
  final String avatarUrl;
  final String? message;
}

class ProfileService {
  /// Giới hạn dung lượng tối đa 5MB khớp với `MAX_FILE_SIZE` trong `cloud.config.ts` của Backend.
  static const int maxAvatarSizeBytes = 5 * 1024 * 1024;

  static const Map<String, String> _supportedExtensionToSubtype = {
    'jpg': 'jpeg',
    'jpeg': 'jpeg',
    'png': 'png',
    'webp': 'webp',
    'gif': 'gif',
    'heic': 'heic',
    'heif': 'heif',
    'bmp': 'bmp',
    'avif': 'avif',
  };

  static Future<http.MediaType> validateAvatarFile(XFile file) async {
    final mediaType = _resolveImageMediaType(
      fileName: file.name,
      filePath: file.path,
      explicitMimeType: file.mimeType,
    );
    if (mediaType == null) {
      throw const ProfileException(
        'Định dạng tệp không hợp lệ. Vui lòng chọn ảnh (JPG, PNG, WEBP, GIF, HEIC).',
      );
    }

    final int length;
    try {
      length = await file.length();
    } catch (_) {
      throw const ProfileException(
        'Không thể đọc thông tin tệp ảnh đã chọn. Vui lòng thử lại.',
      );
    }

    if (length <= 0) {
      throw const ProfileException(
        'Tệp ảnh rỗng hoặc không hợp lệ. Vui lòng chọn ảnh khác.',
      );
    }

    if (length > maxAvatarSizeBytes) {
      throw const ProfileException(
        'Dung lượng ảnh vượt quá giới hạn 5MB. Vui lòng chọn ảnh nhỏ hơn 5MB.',
      );
    }

    return mediaType;
  }

  Future<XFile> fetchPresetAvatarFile(String imageUrl) async {
    final uri = Uri.tryParse(imageUrl.trim());
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw const ProfileException('Đường dẫn ảnh mẫu không hợp lệ.');
    }

    try {
      final response = await http.get(uri).timeout(_profileRequestTimeout);
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
        throw const ProfileException(
          'Không thể tải ảnh mẫu. Vui lòng thử lại.',
        );
      }
      if (response.bodyBytes.length > maxAvatarSizeBytes) {
        throw const ProfileException(
          'Dung lượng ảnh vượt quá giới hạn 5MB cho phép.',
        );
      }

      return XFile.fromData(
        response.bodyBytes,
        name: 'preset_avatar_${DateTime.now().millisecondsSinceEpoch}.jpg',
        mimeType: 'image/jpeg',
      );
    } on ProfileException {
      rethrow;
    } on TimeoutException {
      throw const ProfileException(
        'Tải ảnh mẫu quá thời gian chờ. Vui lòng thử lại.',
      );
    } on http.ClientException {
      throw const ProfileException(
        'Không thể tải ảnh mẫu. Vui lòng kiểm tra kết nối mạng.',
      );
    } catch (_) {
      throw const ProfileException('Không thể xử lý ảnh mẫu đã chọn.');
    }
  }

  Future<UserProfileModel> getMyProfile() async {
    try {
      final uri = Uri.parse('$baseUrl/users/me');
      final response = await AuthService.authorizedSend(
        (headers) => http.get(uri, headers: headers),
      ).timeout(_profileRequestTimeout);

      final bodyText = utf8.decode(response.bodyBytes);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ProfileException(
          _extractErrorMessage(
            bodyText,
            fallback: 'Không thể tải thông tin hồ sơ cá nhân.',
          ),
          statusCode: response.statusCode,
        );
      }

      final decoded = jsonDecode(bodyText);
      final userMap = _extractUserMap(decoded);
      return UserProfileModel.fromJson(userMap);
    } on ProfileException {
      rethrow;
    } on AuthException catch (error) {
      throw ProfileException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const ProfileException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const ProfileException('Dữ liệu hồ sơ từ máy chủ không hợp lệ.');
    } on http.ClientException {
      throw const ProfileException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra kết nối mạng.',
      );
    } catch (_) {
      throw const ProfileException(
        'Đã xảy ra lỗi khi tải thông tin hồ sơ cá nhân.',
      );
    }
  }

  Future<HostRequestPage> getMyHostRequests({
    int page = 1,
    int pageSize = 10,
    String? status,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/host/my-requests').replace(
        queryParameters: {
          'page': page.toString(),
          'pageSize': pageSize.toString(),
          if (status != null && status.trim().isNotEmpty)
            'trang_thai': status.trim(),
        },
      );
      final response = await AuthService.authorizedSend(
        (headers) => http.get(uri, headers: headers),
      ).timeout(_profileRequestTimeout);

      final bodyText = utf8.decode(response.bodyBytes);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ProfileException(
          _extractErrorMessage(
            bodyText,
            fallback: 'Không thể tải trạng thái đăng ký Host.',
          ),
          statusCode: response.statusCode,
        );
      }

      final dataMap = _extractDataContainer(jsonDecode(bodyText));
      if (dataMap == null) {
        throw const FormatException('Missing host request payload');
      }
      return HostRequestPage.fromJson(dataMap);
    } on ProfileException {
      rethrow;
    } on AuthException catch (error) {
      throw ProfileException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const ProfileException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const ProfileException(
        'Dữ liệu yêu cầu Host từ máy chủ không hợp lệ.',
      );
    } on http.ClientException {
      throw const ProfileException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra kết nối mạng.',
      );
    } catch (_) {
      throw const ProfileException(
        'Đã xảy ra lỗi khi tải trạng thái đăng ký Host.',
      );
    }
  }

  Future<HostRequestModel> createHostRequest({
    required String cccd,
    required String soDienThoai,
    required String lyDoDangKy,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/host');
      final response = await AuthService.authorizedSend(
        (headers) => http.post(
          uri,
          headers: headers,
          body: jsonEncode({
            'cccd': cccd.trim(),
            'so_dien_thoai': soDienThoai.trim(),
            'ly_do_dang_ky': lyDoDangKy.trim(),
          }),
        ),
      ).timeout(_profileRequestTimeout);

      final bodyText = utf8.decode(response.bodyBytes);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ProfileException(
          _extractErrorMessage(
            bodyText,
            fallback: 'Không thể gửi yêu cầu đăng ký Host.',
          ),
          statusCode: response.statusCode,
        );
      }

      final dataMap = _extractDataContainer(jsonDecode(bodyText));
      final item = dataMap?['item'] is Map<String, dynamic>
          ? dataMap!['item'] as Map<String, dynamic>
          : dataMap;
      if (item == null) {
        throw const FormatException('Missing host request item');
      }
      return HostRequestModel.fromJson(item);
    } on ProfileException {
      rethrow;
    } on AuthException catch (error) {
      throw ProfileException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const ProfileException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const ProfileException(
        'Dữ liệu phản hồi đăng ký Host từ máy chủ không hợp lệ.',
      );
    } on http.ClientException {
      throw const ProfileException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra kết nối mạng.',
      );
    } catch (_) {
      throw const ProfileException(
        'Đã xảy ra lỗi khi gửi yêu cầu đăng ký Host.',
      );
    }
  }

  Future<UserProfileModel> updateMyProfile(UpdateProfileRequest request) async {
    final payload = request.toJson();
    if (payload.isEmpty) {
      throw const ProfileException('Không có thông tin thay đổi để cập nhật.');
    }

    try {
      final uri = Uri.parse('$baseUrl/users/me');
      final response = await AuthService.authorizedSend(
        (headers) =>
            http.patch(uri, headers: headers, body: jsonEncode(payload)),
      ).timeout(_profileRequestTimeout);

      final bodyText = utf8.decode(response.bodyBytes);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ProfileException(
          _extractErrorMessage(
            bodyText,
            fallback: 'Không thể cập nhật thông tin cá nhân.',
          ),
          statusCode: response.statusCode,
        );
      }

      final decoded = jsonDecode(bodyText);
      final userMap = _extractUserMap(decoded);
      return UserProfileModel.fromJson(userMap);
    } on ProfileException {
      rethrow;
    } on AuthException catch (error) {
      throw ProfileException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const ProfileException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const ProfileException(
        'Phản hồi cập nhật hồ sơ từ máy chủ không hợp lệ.',
      );
    } on http.ClientException {
      throw const ProfileException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra kết nối mạng.',
      );
    } catch (_) {
      throw const ProfileException(
        'Đã xảy ra lỗi khi cập nhật thông tin cá nhân.',
      );
    }
  }

  Future<AvatarUploadResult> uploadAvatar(XFile imageFile) async {
    final mediaType = await validateAvatarFile(imageFile);

    final List<int> bytes;
    try {
      bytes = await imageFile.readAsBytes();
    } catch (_) {
      throw const ProfileException(
        'Không thể đọc dữ liệu ảnh đã chọn. Vui lòng thử lại.',
      );
    }

    if (bytes.isEmpty) {
      throw const ProfileException(
        'Tệp ảnh rỗng hoặc không hợp lệ. Vui lòng chọn ảnh khác.',
      );
    }
    if (bytes.length > maxAvatarSizeBytes) {
      throw const ProfileException(
        'Dung lượng ảnh vượt quá giới hạn 5MB. Vui lòng chọn ảnh nhỏ hơn 5MB.',
      );
    }

    final fileName = _resolveUploadFileName(
      fileName: imageFile.name,
      filePath: imageFile.path,
      subtype: mediaType.subtype,
    );

    try {
      final uri = Uri.parse('$baseUrl/users/upload-avatar');
      final response = await AuthService.authorizedMultipartSend(() async {
        final request = http.MultipartRequest('POST', uri);
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            bytes,
            filename: fileName,
            contentType: mediaType,
          ),
        );
        return request;
      }).timeout(_avatarUploadTimeout);

      final bodyText = utf8.decode(response.bodyBytes);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ProfileException(
          _extractErrorMessage(
            bodyText,
            fallback: 'Không thể tải lên ảnh đại diện.',
          ),
          statusCode: response.statusCode,
        );
      }

      final decoded = jsonDecode(bodyText);
      final dataMap = _extractDataContainer(decoded);
      final userMap = _extractUserMap(decoded);

      final avatarUrl = (userMap['avatar'] as String?)?.trim() ?? '';
      if (avatarUrl.isEmpty) {
        throw const ProfileException(
          'Máy chủ không trả về đường dẫn ảnh đại diện mới.',
        );
      }

      final idValue = userMap['id'];
      final userId = idValue is int
          ? idValue
          : (idValue is num ? idValue.toInt() : 0);

      return AvatarUploadResult(
        id: userId,
        name: (userMap['name'] as String?)?.trim() ?? '',
        email: (userMap['email'] as String?)?.trim() ?? '',
        avatarUrl: avatarUrl,
        message: dataMap?['message'] as String?,
      );
    } on ProfileException {
      rethrow;
    } on AuthException catch (error) {
      throw ProfileException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const ProfileException(
        'Tải ảnh lên quá thời gian chờ. Vui lòng kiểm tra mạng và thử lại.',
      );
    } on FormatException {
      throw const ProfileException('Phản hồi tải ảnh từ máy chủ không hợp lệ.');
    } on http.ClientException {
      throw const ProfileException(
        'Không thể kết nối đến máy chủ khi tải ảnh lên.',
      );
    } catch (_) {
      throw const ProfileException('Đã xảy ra lỗi khi tải lên ảnh đại diện.');
    }
  }

  static http.MediaType? _resolveImageMediaType({
    required String fileName,
    required String filePath,
    String? explicitMimeType,
  }) {
    if (explicitMimeType != null && explicitMimeType.trim().isNotEmpty) {
      final normalized = explicitMimeType.trim().toLowerCase();
      if (!normalized.startsWith('image/')) {
        return null;
      }
      final parts = normalized.split('/');
      if (parts.length == 2 && parts[1].isNotEmpty) {
        final subtype = parts[1].split(';').first.trim();
        if (_supportedExtensionToSubtype.containsValue(subtype) ||
            subtype == 'jpg') {
          return http.MediaType('image', subtype == 'jpg' ? 'jpeg' : subtype);
        }
      }
      return null;
    }

    final ext = _extractExtension(fileName) ?? _extractExtension(filePath);
    if (ext == null) return null;

    final subtype = _supportedExtensionToSubtype[ext];
    if (subtype == null) return null;

    return http.MediaType('image', subtype);
  }

  static String? _extractExtension(String source) {
    final trimmed = source.trim();
    if (trimmed.isEmpty) return null;

    final withoutQuery = trimmed.split('?').first.split('#').first;
    final lastDot = withoutQuery.lastIndexOf('.');
    if (lastDot < 0 || lastDot == withoutQuery.length - 1) {
      return null;
    }
    return withoutQuery.substring(lastDot + 1).toLowerCase();
  }

  static String _resolveUploadFileName({
    required String fileName,
    required String filePath,
    required String subtype,
  }) {
    final normalizedName = fileName.trim();
    if (normalizedName.isNotEmpty && normalizedName.contains('.')) {
      return normalizedName;
    }
    final pathSegments = filePath.replaceAll('\\', '/').split('/');
    final lastSegment = pathSegments.isNotEmpty ? pathSegments.last.trim() : '';
    if (lastSegment.isNotEmpty && lastSegment.contains('.')) {
      return lastSegment;
    }
    final ext = subtype == 'jpeg' ? 'jpg' : subtype;
    return 'avatar_${DateTime.now().millisecondsSinceEpoch}.$ext';
  }

  static Map<String, dynamic>? _extractDataContainer(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'];
      if (data is Map<String, dynamic>) {
        return data;
      }
      return decoded;
    }
    return null;
  }

  static Map<String, dynamic> _extractUserMap(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'];
      if (data is Map<String, dynamic>) {
        final user = data['user'];
        if (user is Map<String, dynamic>) {
          return user;
        }
        if (data.containsKey('id') && data.containsKey('email')) {
          return data;
        }
      }
      final directUser = decoded['user'];
      if (directUser is Map<String, dynamic>) {
        return directUser;
      }
      if (decoded.containsKey('id') && decoded.containsKey('email')) {
        return decoded;
      }
    }
    throw const FormatException('Missing user object in response');
  }

  static String _extractErrorMessage(
    String responseBody, {
    required String fallback,
  }) {
    if (responseBody.trim().isEmpty) return fallback;

    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is Map<String, dynamic>) {
        final rawMessage = decoded['message'];
        if (rawMessage is String && rawMessage.trim().isNotEmpty) {
          return _localizeBackendMessage(rawMessage.trim());
        }
        if (rawMessage is List) {
          final messages = rawMessage
              .whereType<String>()
              .map((item) => _localizeBackendMessage(item.trim()))
              .where((item) => item.isNotEmpty)
              .toList();
          if (messages.isNotEmpty) {
            return messages.join('\n');
          }
        }
      }
    } on FormatException {
      // Giữ thông báo mặc định khi phản hồi lỗi không phải JSON.
    }

    return fallback;
  }

  static String _localizeBackendMessage(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('file too large')) {
      return 'Dung lượng ảnh vượt quá giới hạn 5MB cho phép.';
    }
    if (lower == 'chi nhan file hinh anh' ||
        lower == 'file is required' ||
        lower.contains('unexpected field')) {
      return 'Tệp tải lên không hợp lệ. Vui lòng chọn một tệp hình ảnh.';
    }
    return message;
  }

  Future<AdminUserPage> getAdminUsers({
    int page = 1,
    int pageSize = 10,
    String? search,
    int? roleId,
  }) async {
    return _runAdminRequest(
      fallbackError: 'Không thể tải danh sách người dùng.',
      invalidFormatError: 'Dữ liệu danh sách người dùng không hợp lệ.',
      action: () async {
        final uri = Uri.parse('$baseUrl/users/search').replace(
          queryParameters: {
            'page': page.toString(),
            'pageSize': pageSize.toString(),
            if (search != null && search.trim().isNotEmpty)
              'search': search.trim(),
            if (roleId != null) 'roleId': roleId.toString(),
          },
        );
        final response = await AuthService.authorizedSend(
          (headers) => http.get(uri, headers: headers),
        ).timeout(_profileRequestTimeout);
        final decoded = _decodeAdminOrThrow(
          response,
          fallbackError: 'Không thể tải danh sách người dùng.',
        );
        final dataMap = _extractDataContainer(decoded);
        if (dataMap == null) throw const FormatException();
        return AdminUserPage.fromJson(dataMap);
      },
    );
  }

  Future<UserProfileModel> createAdminUser({
    required String name,
    required String email,
    required String password,
    required String phone,
    required DateTime birthDay,
    required bool gender,
    required int roleId,
  }) async {
    return _runAdminRequest(
      fallbackError: 'Không thể tạo tài khoản người dùng.',
      invalidFormatError: 'Phản hồi tạo tài khoản không hợp lệ.',
      action: () async {
        final uri = Uri.parse('$baseUrl/users');
        final response = await AuthService.authorizedSend(
          (headers) => http.post(
            uri,
            headers: headers,
            body: jsonEncode({
              'name': name.trim(),
              'email': email.trim(),
              'pass_word': password,
              'phone': phone.trim(),
              'birth_day': UpdateProfileRequest(
                birthDay: birthDay,
              ).toJson()['birth_day'],
              'gender': gender,
              'roleId': roleId,
            }),
          ),
        ).timeout(_profileRequestTimeout);
        final decoded = _decodeAdminOrThrow(
          response,
          fallbackError: 'Không thể tạo tài khoản người dùng.',
        );
        return UserProfileModel.fromJson(_extractUserMap(decoded));
      },
    );
  }

  Future<UserProfileModel> updateAdminUser(
    int userId, {
    String? name,
    String? email,
    String? phone,
    DateTime? birthDay,
    bool? gender,
    int? roleId,
  }) async {
    final payload = UpdateProfileRequest(
      name: name,
      email: email,
      phone: phone,
      birthDay: birthDay,
      gender: gender,
    ).toJson();
    if (roleId != null) {
      payload['roleId'] = roleId;
    }

    return _runAdminRequest(
      fallbackError: 'Không thể cập nhật thông tin người dùng.',
      invalidFormatError: 'Phản hồi cập nhật người dùng không hợp lệ.',
      action: () async {
        final uri = Uri.parse('$baseUrl/users/$userId');
        final response = await AuthService.authorizedSend(
          (headers) =>
              http.patch(uri, headers: headers, body: jsonEncode(payload)),
        ).timeout(_profileRequestTimeout);
        final decoded = _decodeAdminOrThrow(
          response,
          fallbackError: 'Không thể cập nhật thông tin người dùng.',
        );
        return UserProfileModel.fromJson(_extractUserMap(decoded));
      },
    );
  }

  Future<void> deleteAdminUser(int userId) async {
    return _runAdminRequest(
      fallbackError: 'Không thể xóa người dùng.',
      invalidFormatError: 'Phản hồi xóa người dùng không hợp lệ.',
      action: () async {
        final uri = Uri.parse('$baseUrl/users/$userId');
        final response = await AuthService.authorizedSend(
          (headers) => http.delete(uri, headers: headers),
        ).timeout(_profileRequestTimeout);
        _decodeAdminOrThrow(
          response,
          fallbackError: 'Không thể xóa người dùng.',
        );
      },
    );
  }

  Future<HostRequestPage> getAdminHostRequests({
    int page = 1,
    int pageSize = 10,
    String? status,
    String? search,
  }) async {
    return _runAdminRequest(
      fallbackError: 'Không thể tải danh sách hồ sơ Chủ nhà.',
      invalidFormatError: 'Dữ liệu hồ sơ Chủ nhà không hợp lệ.',
      action: () async {
        final uri = Uri.parse('$baseUrl/host/requests').replace(
          queryParameters: {
            'page': page.toString(),
            'pageSize': pageSize.toString(),
            if (status != null && status.isNotEmpty) 'trang_thai': status,
            if (search != null && search.trim().isNotEmpty)
              'search': search.trim(),
          },
        );
        final response = await AuthService.authorizedSend(
          (headers) => http.get(uri, headers: headers),
        ).timeout(_profileRequestTimeout);
        final decoded = _decodeAdminOrThrow(
          response,
          fallbackError: 'Không thể tải danh sách hồ sơ Chủ nhà.',
        );
        final dataMap = _extractDataContainer(decoded);
        if (dataMap == null) throw const FormatException();
        return HostRequestPage.fromJson(dataMap);
      },
    );
  }

  Future<HostRequestModel> getAdminHostRequestDetail(int id) async {
    return _runAdminRequest(
      fallbackError: 'Không thể tải chi tiết hồ sơ Chủ nhà.',
      invalidFormatError: 'Dữ liệu chi tiết hồ sơ Chủ nhà không hợp lệ.',
      action: () async {
        final uri = Uri.parse('$baseUrl/host/requests/$id');
        final response = await AuthService.authorizedSend(
          (headers) => http.get(uri, headers: headers),
        ).timeout(_profileRequestTimeout);
        final decoded = _decodeAdminOrThrow(
          response,
          fallbackError: 'Không thể tải chi tiết hồ sơ Chủ nhà.',
        );
        final dataMap = _extractDataContainer(decoded);
        final item = dataMap?['item'] is Map<String, dynamic>
            ? dataMap!['item'] as Map<String, dynamic>
            : dataMap;
        if (item == null) throw const FormatException();
        return HostRequestModel.fromJson(item);
      },
    );
  }

  Future<HostRequestModel> approveHostRequest(int id) =>
      _mutateHostRequestStatus('approve', id);

  Future<HostRequestModel> rejectHostRequest(int id) =>
      _mutateHostRequestStatus('reject', id);

  Future<HostRequestModel> revokeHostRequest(
    int id, {
    required String reason,
  }) => _mutateHostRequestStatus(
    'revoke',
    id,
    body: {'ghi_chu_admin': reason.trim()},
  );

  Future<HostRequestModel> _mutateHostRequestStatus(
    String action,
    int id, {
    Map<String, dynamic>? body,
  }) async {
    return _runAdminRequest(
      fallbackError: 'Không thể cập nhật trạng thái hồ sơ Chủ nhà.',
      invalidFormatError: 'Phản hồi cập nhật hồ sơ Chủ nhà không hợp lệ.',
      action: () async {
        final uri = Uri.parse('$baseUrl/host/$action/$id');
        final response = await AuthService.authorizedSend(
          (headers) => http.patch(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          ),
        ).timeout(_profileRequestTimeout);
        final decoded = _decodeAdminOrThrow(
          response,
          fallbackError: 'Không thể cập nhật trạng thái hồ sơ Chủ nhà.',
        );
        final dataMap = _extractDataContainer(decoded);
        final item = dataMap?['item'] is Map<String, dynamic>
            ? dataMap!['item'] as Map<String, dynamic>
            : dataMap;
        if (item == null) throw const FormatException();
        return HostRequestModel.fromJson(item);
      },
    );
  }

  dynamic _decodeAdminOrThrow(
    http.Response response, {
    required String fallbackError,
  }) {
    final bodyText = utf8.decode(response.bodyBytes);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ProfileException(
        _extractErrorMessage(bodyText, fallback: fallbackError),
        statusCode: response.statusCode,
      );
    }
    if (bodyText.trim().isEmpty) return const <String, dynamic>{};
    return jsonDecode(bodyText);
  }

  Future<T> _runAdminRequest<T>({
    required String fallbackError,
    required String invalidFormatError,
    required Future<T> Function() action,
  }) async {
    try {
      return await action();
    } on ProfileException {
      rethrow;
    } on AuthException catch (error) {
      throw ProfileException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const ProfileException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw ProfileException(invalidFormatError);
    } on http.ClientException {
      throw const ProfileException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw ProfileException(fallbackError);
    }
  }
}
