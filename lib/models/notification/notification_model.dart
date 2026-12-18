import 'package:app_stayly/core/utils/json_parse.dart';

class NotificationModel {
  const NotificationModel({
    required this.id,
    required this.nguoiDungId,
    required this.loai,
    required this.tieuDe,
    required this.noiDung,
    required this.daDoc,
    this.duongDan,
    this.daDocLuc,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final int nguoiDungId;
  final String loai;
  final String tieuDe;
  final String noiDung;
  final String? duongDan;
  final bool daDoc;
  final DateTime? daDocLuc;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  NotificationModel copyWith({bool? daDoc, DateTime? daDocLuc}) {
    return NotificationModel(
      id: id,
      nguoiDungId: nguoiDungId,
      loai: loai,
      tieuDe: tieuDe,
      noiDung: noiDung,
      duongDan: duongDan,
      daDoc: daDoc ?? this.daDoc,
      daDocLuc: daDocLuc ?? this.daDocLuc,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final rawPath = json['duong_dan'] ?? json['duongDan'];
    final trimmedPath = rawPath?.toString().trim();
    return NotificationModel(
      id: parseJsonInt(json['id']) ?? 0,
      nguoiDungId:
          parseJsonInt(json['nguoi_dung_id'] ?? json['nguoiDungId']) ?? 0,
      loai: (json['loai'] ?? '').toString().trim(),
      tieuDe: (json['tieu_de'] ?? json['tieuDe'] ?? '').toString().trim(),
      noiDung: (json['noi_dung'] ?? json['noiDung'] ?? '').toString().trim(),
      duongDan: (trimmedPath == null || trimmedPath.isEmpty)
          ? null
          : trimmedPath,
      daDoc: _toBool(json['da_doc'] ?? json['daDoc']) ?? false,
      daDocLuc: _toDateTime(json['da_doc_luc'] ?? json['daDocLuc']),
      createdAt: _toDateTime(json['createdAt'] ?? json['created_at']),
      updatedAt: _toDateTime(json['updatedAt'] ?? json['updated_at']),
    );
  }

  static bool? _toBool(dynamic value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.trim().toLowerCase();
      if (lower == 'true' || lower == '1') return true;
      if (lower == 'false' || lower == '0') return false;
    }
    return null;
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }
}

class NotificationFeed {
  const NotificationFeed({required this.items, required this.unreadCount});

  final List<NotificationModel> items;
  final int unreadCount;

  factory NotificationFeed.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw const FormatException('Invalid notification items payload');
    }
    final items = List<NotificationModel>.unmodifiable(
      rawItems.whereType<Map<String, dynamic>>().map(
        NotificationModel.fromJson,
      ),
    );
    final rawUnread = json['unreadCount'];
    final parsedUnread = rawUnread is int
        ? rawUnread
        : (rawUnread is num
              ? rawUnread.toInt()
              : int.tryParse(rawUnread?.toString() ?? ''));
    final unreadCount =
        parsedUnread ?? items.where((item) => !item.daDoc).length;
    return NotificationFeed(items: items, unreadCount: unreadCount);
  }
}
