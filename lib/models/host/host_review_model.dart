import 'package:app_stayly/core/utils/json_parse.dart';
import 'package:app_stayly/models/comment/comment_model.dart';

class HostReviewModel {
  const HostReviewModel({required this.comment, this.roomName});

  final CommentModel comment;
  final String? roomName;

  factory HostReviewModel.fromJson(Map<String, dynamic> json) {
    final room = json['Phong'];
    return HostReviewModel(
      comment: CommentModel.fromJson(json),
      roomName: room is Map<String, dynamic>
          ? room['ten_phong']?.toString()
          : null,
    );
  }
}

class HostReviewPage {
  const HostReviewPage({
    required this.items,
    required this.totalItem,
    required this.totalPage,
    required this.page,
    required this.pageSize,
    required this.averageRating,
  });

  final List<HostReviewModel> items;
  final int totalItem;
  final int totalPage;
  final int page;
  final int pageSize;
  final double averageRating;

  factory HostReviewPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return HostReviewPage(
      items: rawItems is List
          ? rawItems
                .whereType<Map<String, dynamic>>()
                .map(HostReviewModel.fromJson)
                .toList(growable: false)
          : const [],
      totalItem: parseJsonInt(json['totalItem']) ?? 0,
      totalPage: parseJsonInt(json['totalPage']) ?? 0,
      page: parseJsonInt(json['page']) ?? 0,
      pageSize: parseJsonInt(json['pageSize']) ?? 0,
      averageRating: parseJsonDouble(json['averageRating']) ?? 0,
    );
  }
}
