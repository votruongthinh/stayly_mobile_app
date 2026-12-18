import 'package:app_stayly/core/utils/json_parse.dart';
import 'package:app_stayly/models/auth/user_model.dart';

class UserProfileModel {
  const UserProfileModel({
    required this.id,
    required this.name,
    required this.email,
    required this.roleId,
    this.phone,
    this.gender,
    this.birthDay,
    this.avatar,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String email;
  final String? phone;
  final bool? gender;
  final DateTime? birthDay;
  final String? avatar;
  final int roleId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isAdmin => roleId == UserModel.adminRoleId;
  bool get isUser => roleId == UserModel.userRoleId;
  bool get isHost => roleId == UserModel.hostRoleId;

  String get roleLabel {
    if (isAdmin) return 'Quản trị viên';
    if (isHost) return 'Chủ nhà';
    return 'Khách hàng';
  }

  String get genderLabel {
    if (gender == null) return 'Chưa cập nhật';
    return gender! ? 'Nam' : 'Nữ';
  }

  factory UserProfileModel.fromUserModel(UserModel user) {
    return UserProfileModel(
      id: user.id,
      name: user.name,
      email: user.email,
      roleId: user.roleId,
      avatar: user.avatar,
    );
  }

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      id: parseJsonInt(json['id']) ?? 0,
      name: _parseNonEmptyString(json['name']) ?? '',
      email: _parseNonEmptyString(json['email']) ?? '',
      phone: _parseNullableString(json['phone']),
      gender: _parseNullableBool(json['gender']),
      birthDay: _parseNullableDateTime(json['birth_day']),
      avatar: _parseNullableString(json['avatar']),
      roleId: parseJsonInt(json['roleId']) ?? UserModel.userRoleId,
      createdAt: _parseNullableDateTime(json['createdAt']),
      updatedAt: _parseNullableDateTime(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'gender': gender,
      'birth_day': birthDay?.toIso8601String(),
      'avatar': avatar,
      'roleId': roleId,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  UserProfileModel copyWith({
    int? id,
    String? name,
    String? email,
    String? phone,
    bool clearPhone = false,
    bool? gender,
    bool clearGender = false,
    DateTime? birthDay,
    bool clearBirthDay = false,
    String? avatar,
    bool clearAvatar = false,
    int? roleId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfileModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: clearPhone ? null : (phone ?? this.phone),
      gender: clearGender ? null : (gender ?? this.gender),
      birthDay: clearBirthDay ? null : (birthDay ?? this.birthDay),
      avatar: clearAvatar ? null : (avatar ?? this.avatar),
      roleId: roleId ?? this.roleId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  UserModel toUserModel() {
    return UserModel(
      id: id,
      name: name,
      email: email,
      roleId: roleId,
      avatar: avatar,
    );
  }

  static String? _parseNonEmptyString(dynamic value) {
    if (value is String) return value.trim();
    return null;
  }

  static String? _parseNullableString(dynamic value) {
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    return null;
  }

  static bool? _parseNullableBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true' || normalized == '1') return true;
      if (normalized == 'false' || normalized == '0') return false;
    }
    return null;
  }

  static DateTime? _parseNullableDateTime(dynamic value) {
    if (value is DateTime) return value;
    if (value is String && value.trim().isNotEmpty) {
      return DateTime.tryParse(value.trim());
    }
    return null;
  }
}

/// Chỉ đóng gói các trường thông tin cá nhân được phép chỉnh sửa, không chứa `roleId` hay mật khẩu.
class UpdateProfileRequest {
  const UpdateProfileRequest({
    this.name,
    this.email,
    this.phone,
    this.birthDay,
    this.gender,
  });

  final String? name;
  final String? email;
  final String? phone;
  final DateTime? birthDay;
  final bool? gender;

  Map<String, dynamic> toJson() {
    final payload = <String, dynamic>{};

    if (name != null && name!.trim().isNotEmpty) {
      payload['name'] = name!.trim();
    }
    if (email != null && email!.trim().isNotEmpty) {
      payload['email'] = email!.trim();
    }
    if (phone != null && phone!.trim().isNotEmpty) {
      payload['phone'] = phone!.trim();
    }
    if (birthDay != null) {
      payload['birth_day'] = _formatDateOnly(birthDay!);
    }
    if (gender != null) {
      payload['gender'] = gender;
    }

    return payload;
  }

  bool get isEmpty => toJson().isEmpty;

  static String _formatDateOnly(DateTime value) {
    final localDate = value.toLocal();
    final year = localDate.year.toString().padLeft(4, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    final day = localDate.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
