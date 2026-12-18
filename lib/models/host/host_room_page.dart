import 'package:app_stayly/core/utils/json_parse.dart';
import 'package:app_stayly/models/room/room_model.dart';

class HostRoomPage {
  const HostRoomPage({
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

  factory HostRoomPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return HostRoomPage(
      items: rawItems is List
          ? rawItems
                .whereType<Map<String, dynamic>>()
                .map(RoomModel.fromJson)
                .toList(growable: false)
          : const [],
      totalItem: parseJsonInt(json['totalItem']) ?? 0,
      totalPage: parseJsonInt(json['totalPage']) ?? 0,
      page: parseJsonInt(json['page']) ?? 0,
      pageSize: parseJsonInt(json['pageSize']) ?? 0,
    );
  }
}
