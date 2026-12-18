import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/models/comment/comment_model.dart';
import 'package:app_stayly/widgets/comment/review_card.dart';
import 'package:app_stayly/widgets/comment/review_rating_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class CommentItem extends StatelessWidget {
  const CommentItem({
    super.key,
    required this.comment,
    required this.canModify,
    required this.isMutating,
    required this.onEdit,
    required this.onDelete,
    this.currentUserId,
    this.currentUserName,
    this.currentUserAvatar,
  });

  final CommentModel comment;
  final bool canModify;
  final bool isMutating;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final int? currentUserId;
  final String? currentUserName;
  final String? currentUserAvatar;

  String _resolveDisplayName() {
    final fromComment = comment.tenNguoiBinhLuan?.trim();
    if (fromComment != null && fromComment.isNotEmpty) {
      if (currentUserId != null && comment.maNguoiBinhLuan == currentUserId) {
        return '$fromComment (Bạn)';
      }
      return fromComment;
    }
    if (currentUserId != null &&
        comment.maNguoiBinhLuan == currentUserId &&
        currentUserName != null &&
        currentUserName!.trim().isNotEmpty) {
      return '${currentUserName!.trim()} (Bạn)';
    }
    return 'Khách lưu trú';
  }

  String? _resolveAvatarUrl() {
    final fromComment = comment.avatarNguoiBinhLuan?.trim();
    if (fromComment != null && fromComment.isNotEmpty) {
      return fromComment;
    }
    if (currentUserId != null && comment.maNguoiBinhLuan == currentUserId) {
      final ownAvatar = currentUserAvatar?.trim();
      if (ownAvatar != null && ownAvatar.isNotEmpty) {
        return ownAvatar;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final displayName = _resolveDisplayName();
    final avatarUrl = _resolveAvatarUrl();
    final relativeTime = formatReviewRelativeTime(comment.ngayBinhLuan);
    final exactDate = comment.ngayBinhLuan != null
        ? DateFormat('dd/MM/yyyy').format(comment.ngayBinhLuan!.toLocal())
        : null;
    final dateSubtitle = exactDate != null
        ? '$relativeTime · $exactDate'
        : relativeTime;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ReviewerAvatar(name: displayName, avatarUrl: avatarUrl, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: Colors.grey.shade900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dateSubtitle,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              ReviewRatingDisplay(rating: comment.saoBinhLuan, size: 15),
              if (canModify) ...[
                const SizedBox(width: 4),
                if (isMutating)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                  )
                else
                  PopupMenuButton<String>(
                    tooltip: 'Tùy chọn bình luận',
                    icon: Icon(
                      Icons.more_vert_rounded,
                      size: 18,
                      color: Colors.grey.shade600,
                    ),
                    onSelected: (value) {
                      if (value == 'edit') {
                        onEdit();
                      } else if (value == 'delete') {
                        onDelete();
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 18),
                            SizedBox(width: 8),
                            Text('Chỉnh sửa'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: Colors.red,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Xóa bình luận',
                              style: TextStyle(color: Colors.red),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ],
          ),
          if (comment.noiDung.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              comment.noiDung.trim(),
              style: TextStyle(
                color: Colors.grey.shade800,
                fontSize: 14,
                height: 1.48,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
