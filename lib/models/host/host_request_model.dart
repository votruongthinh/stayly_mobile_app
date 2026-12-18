import 'package:app_stayly/core/utils/json_parse.dart';
import 'package:app_stayly/models/profile/profile_model.dart';

class HostRequestModel {
  const HostRequestModel({
    required this.id,
    required this.userId,
    this.cccd,
    this.soDienThoai,
    this.lyDoDangKy,
    required this.trangThai,
    this.ghiChuAdmin,
    this.createdAt,
    this.updatedAt,
    this.applicant,
  });

  final int id;
  final int userId;
  final String? cccd;
  final String? soDienThoai;
  final String? lyDoDangKy;
  final String trangThai;
  final String? ghiChuAdmin;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final UserProfileModel? applicant;

  bool get isPending => trangThai == 'pending';
  bool get isApproved => trangThai == 'approved';
  bool get isRejected => trangThai == 'rejected';
  bool get isRevoked => trangThai == 'revoked';

  factory HostRequestModel.fromJson(Map<String, dynamic> json) {
    final rawUser = json['NguoiDung'];
    return HostRequestModel(
      id: parseJsonInt(json['id']) ?? 0,
      userId: parseJsonInt(json['user_id']) ?? 0,
      cccd: _nullableText(json['cccd']),
      soDienThoai: _nullableText(json['so_dien_thoai']),
      lyDoDangKy: _nullableText(json['ly_do_dang_ky']),
      trangThai: json['trang_thai']?.toString().trim() ?? 'pending',
      ghiChuAdmin: _nullableText(json['ghi_chu_admin']),
      createdAt: _tryDate(json['createdAt']),
      updatedAt: _tryDate(json['updatedAt']),
      applicant: rawUser is Map<String, dynamic>
          ? UserProfileModel.fromJson(rawUser)
          : null,
    );
  }
}

class HostRequestPage {
  const HostRequestPage({
    required this.items,
    required this.totalItem,
    required this.totalPage,
    required this.page,
    required this.pageSize,
  });

  final List<HostRequestModel> items;
  final int totalItem;
  final int totalPage;
  final int page;
  final int pageSize;

  factory HostRequestPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return HostRequestPage(
      items: rawItems is List
          ? rawItems
                .whereType<Map<String, dynamic>>()
                .map(HostRequestModel.fromJson)
                .toList(growable: false)
          : const [],
      totalItem: parseJsonInt(json['totalItem']) ?? 0,
      totalPage: parseJsonInt(json['totalPage']) ?? 0,
      page: parseJsonInt(json['page']) ?? 0,
      pageSize: parseJsonInt(json['pageSize']) ?? 0,
    );
  }
}

String? _nullableText(dynamic value) {
  final text = value?.toString().trim();
  if (text == null || text.isEmpty) return null;
  return text;
}

DateTime? _tryDate(dynamic value) =>
    DateTime.tryParse(value?.toString() ?? '')?.toLocal();
