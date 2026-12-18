import 'package:app_stayly/core/utils/json_parse.dart';
import 'package:app_stayly/models/room/room_model.dart';

/// Phân biệt rõ `id` (`favoriteId` của bản ghi `YeuThich`) và `maPhong` (`roomId` của bảng `Phong`).
class FavoriteModel {
  final int id;
  final int maNguoiDung;
  final int maPhong;
  final DateTime? createdAt;
  final RoomModel? phong;

  const FavoriteModel({
    required this.id,
    required this.maNguoiDung,
    required this.maPhong,
    this.createdAt,
    this.phong,
  });

  factory FavoriteModel.fromJson(Map<String, dynamic> json) {
    final rawRoom = json['Phong'] is Map<String, dynamic>
        ? json['Phong'] as Map<String, dynamic>
        : null;

    return FavoriteModel(
      id: parseJsonInt(json['id']) ?? 0,
      maNguoiDung:
          parseJsonInt(json['ma_nguoi_dung'] ?? json['maNguoiDung']) ?? 0,
      maPhong:
          parseJsonInt(json['ma_phong'] ?? json['maPhong'] ?? rawRoom?['id']) ??
          0,
      createdAt: _toDateTime(json['createdAt']),
      phong: rawRoom != null ? RoomModel.fromJson(rawRoom) : null,
    );
  }

  FavoriteModel copyWith({
    int? id,
    int? maNguoiDung,
    int? maPhong,
    DateTime? createdAt,
    RoomModel? phong,
  }) {
    return FavoriteModel(
      id: id ?? this.id,
      maNguoiDung: maNguoiDung ?? this.maNguoiDung,
      maPhong: maPhong ?? this.maPhong,
      createdAt: createdAt ?? this.createdAt,
      phong: phong ?? this.phong,
    );
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }
}

class CreateFavoriteRequest {
  final int maPhong;

  const CreateFavoriteRequest({required this.maPhong});

  Map<String, dynamic> toJson() => {'ma_phong': maPhong};
}
