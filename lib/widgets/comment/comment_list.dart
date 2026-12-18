import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/models/auth/user_model.dart';
import 'package:app_stayly/models/comment/comment_model.dart';
import 'package:app_stayly/widgets/comment/comment_item.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:flutter/material.dart';

class CommentList extends StatelessWidget {
  const CommentList({
    super.key,
    required this.comments,
    required this.isLoading,
    required this.errorMessage,
    required this.mutatingCommentId,
    required this.onRetry,
    required this.onEditComment,
    required this.onDeleteComment,
    this.currentUser,
    this.isAuthenticated = false,
  });

  final List<CommentModel> comments;
  final bool isLoading;
  final String? errorMessage;
  final int? mutatingCommentId;
  final VoidCallback onRetry;
  final ValueChanged<CommentModel> onEditComment;
  final ValueChanged<CommentModel> onDeleteComment;
  final UserModel? currentUser;
  final bool isAuthenticated;

  bool _canModifyComment(CommentModel item) {
    if (!isAuthenticated || currentUser == null) return false;
    return currentUser!.isAdmin || item.maNguoiBinhLuan == currentUser!.id;
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading && comments.isEmpty) {
      return const StaylyLoadingView(
        message: 'Đang tải danh sách bình luận...',
      );
    }

    if (errorMessage != null && comments.isEmpty) {
      return StaylyErrorView(
        title: 'Không thể tải bình luận',
        message: errorMessage!,
        onRetry: onRetry,
        retryLabel: 'Tải lại bình luận',
      );
    }

    if (comments.isEmpty) {
      return const StaylyEmptyView(
        icon: Icons.rate_review_outlined,
        title: 'Chưa có bình luận nào cho phòng này',
        description:
            'Các đánh giá từ khách lưu trú sau chuyến đi sẽ hiển thị tại đây.',
      );
    }

    return Column(
      children: [
        for (var i = 0; i < comments.length; i++) ...[
          CommentItem(
            key: ValueKey('comment_${comments[i].id}'),
            comment: comments[i],
            canModify: _canModifyComment(comments[i]),
            isMutating: mutatingCommentId == comments[i].id,
            currentUserId: currentUser?.id,
            currentUserName: currentUser?.name,
            currentUserAvatar: currentUser?.avatar,
            onEdit: () => onEditComment(comments[i]),
            onDelete: () => onDeleteComment(comments[i]),
          ),
          if (i < comments.length - 1) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}
