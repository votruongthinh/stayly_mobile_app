import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/models/auth/user_model.dart';
import 'package:app_stayly/models/comment/comment_model.dart';
import 'package:app_stayly/widgets/comment/review_rating_bar.dart';
import 'package:app_stayly/widgets/common/stayly_avatar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

String formatReviewRelativeTime(DateTime? dateTime) {
  if (dateTime == null) return 'Gần đây';
  final local = dateTime.toLocal();
  final now = DateTime.now();
  final diff = now.difference(local);

  if (diff.isNegative || diff.inMinutes < 1) {
    return 'Vừa xong';
  }
  if (diff.inMinutes < 60) {
    return '${diff.inMinutes} phút trước';
  }
  if (diff.inHours < 24) {
    return '${diff.inHours} giờ trước';
  }
  if (diff.inDays < 7) {
    return '${diff.inDays} ngày trước';
  }
  if (diff.inDays < 30) {
    final weeks = (diff.inDays / 7).floor();
    return '$weeks tuần trước';
  }
  if (diff.inDays < 365) {
    final months = (diff.inDays / 30).floor();
    return '$months tháng trước';
  }
  return DateFormat('MM/yyyy').format(local);
}

class ReviewerAvatar extends StatelessWidget {
  const ReviewerAvatar({
    super.key,
    required this.name,
    this.avatarUrl,
    this.size = 40,
  });

  final String name;
  final String? avatarUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    return StaylyAvatar(
      name: name.trim().isNotEmpty ? name : 'Khách',
      avatarUrl: avatarUrl,
      size: size,
      backgroundColor: AppColors.textPrimary,
      foregroundColor: AppColors.surface,
    );
  }
}

class ReviewCard extends StatelessWidget {
  const ReviewCard({
    super.key,
    required this.comment,
    required this.width,
    this.currentUserId,
    this.currentUserName,
    this.currentUserAvatar,
    this.onTap,
  });

  final CommentModel comment;
  final double width;
  final int? currentUserId;
  final String? currentUserName;
  final String? currentUserAvatar;
  final VoidCallback? onTap;

  String _resolveReviewerName() {
    final fromComment = comment.tenNguoiBinhLuan?.trim();
    if (fromComment != null && fromComment.isNotEmpty) {
      return fromComment;
    }
    if (currentUserId != null &&
        comment.maNguoiBinhLuan == currentUserId &&
        currentUserName != null &&
        currentUserName!.trim().isNotEmpty) {
      return currentUserName!.trim();
    }
    return 'Khách lưu trú';
  }

  String? _resolveReviewerAvatar() {
    final fromComment = comment.avatarNguoiBinhLuan?.trim();
    if (fromComment != null && fromComment.isNotEmpty) {
      return fromComment;
    }
    if (currentUserId != null && comment.maNguoiBinhLuan == currentUserId) {
      final own = currentUserAvatar?.trim();
      if (own != null && own.isNotEmpty) return own;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          width: width,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade300),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildReviewerHeader(),
              const SizedBox(height: 10),

              ReviewRatingDisplay(rating: comment.saoBinhLuan, size: 14),
              const SizedBox(height: 8),

              _buildReviewBody(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReviewerHeader() {
    final reviewerName = _resolveReviewerName();
    final avatarUrl = _resolveReviewerAvatar();
    final timeLabel = formatReviewRelativeTime(comment.ngayBinhLuan);
    final isOwnComment =
        currentUserId != null && comment.maNguoiBinhLuan == currentUserId;

    return Row(
      children: [
        ReviewerAvatar(name: reviewerName, avatarUrl: avatarUrl, size: 40),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      reviewerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: Colors.grey.shade900,
                      ),
                    ),
                  ),
                  if (isOwnComment) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Bạn',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(
                timeLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReviewBody() {
    final content = comment.noiDung.trim();

    final bodyStyle = TextStyle(
      color: Colors.grey.shade800,
      fontSize: 13.5,
      height: 1.45,
    );

    return Expanded(
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (content.isEmpty) {
            return Text(
              'Khách lưu trú đã để lại đánh giá ${comment.saoBinhLuan} sao.',
              style: bodyStyle.copyWith(
                fontStyle: FontStyle.italic,
                color: Colors.grey.shade500,
              ),
            );
          }

          final painter = TextPainter(
            text: TextSpan(text: content, style: bodyStyle),
            maxLines: 3,
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout(maxWidth: constraints.maxWidth);

          final isTruncated = painter.didExceedMaxLines;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  content,
                  maxLines: isTruncated ? 3 : 4,
                  overflow: TextOverflow.ellipsis,
                  style: bodyStyle,
                ),
              ),
              if (isTruncated) ...[
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Xem thêm',
                      style: TextStyle(
                        color: Colors.grey.shade900,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 17,
                      color: Colors.grey.shade900,
                    ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class HorizontalReviewList extends StatelessWidget {
  const HorizontalReviewList({
    super.key,
    required this.comments,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.onCardTap,
    this.currentUser,
  });

  final List<CommentModel> comments;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final ValueChanged<CommentModel> onCardTap;
  final UserModel? currentUser;

  @override
  Widget build(BuildContext context) {
    if (isLoading && comments.isEmpty) {
      return const _HorizontalReviewSkeleton();
    }

    if (errorMessage != null && comments.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.errorTint,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.error,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      );
    }

    if (comments.isEmpty) {
      return const ReviewEmptyState();
    }

    final screenWidth = MediaQuery.sizeOf(context).width;
    final cardWidth = comments.length == 1
        ? (screenWidth - 32).clamp(250.0, 420.0)
        : (screenWidth * 0.78).clamp(260.0, 320.0);

    return SizedBox(
      height: 206,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        clipBehavior: Clip.none,
        itemCount: comments.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final item = comments[index];
          return ReviewCard(
            key: ValueKey<int>(item.id),
            comment: item,
            width: cardWidth,
            currentUserId: currentUser?.id,
            currentUserName: currentUser?.name,
            currentUserAvatar: currentUser?.avatar,
            onTap: () => onCardTap(item),
          );
        },
      ),
    );
  }
}

class ReviewEmptyState extends StatelessWidget {
  const ReviewEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.star_border_rounded,
              size: 24,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Chưa có đánh giá nào',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: Colors.grey.shade900,
              fontSize: 14.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Hãy là khách lưu trú đầu tiên chia sẻ trải nghiệm sau chuyến đi tại phòng này.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _HorizontalReviewSkeleton extends StatelessWidget {
  const _HorizontalReviewSkeleton();

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final cardWidth = (screenWidth * 0.78).clamp(260.0, 320.0);

    return SizedBox(
      height: 206,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        clipBehavior: Clip.none,
        itemCount: 2,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, _) => Container(
          width: cardWidth,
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
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 110,
                        height: 13,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: 72,
                        height: 11,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: 86,
                height: 12,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                height: 12,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                height: 12,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: 160,
                height: 12,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showReviewDetailSheet({
  required BuildContext context,
  required CommentModel comment,
  UserModel? currentUser,
  bool canModify = false,
  VoidCallback? onEdit,
  VoidCallback? onDelete,
}) {
  final fromCommentName = comment.tenNguoiBinhLuan?.trim();
  final reviewerName = (fromCommentName != null && fromCommentName.isNotEmpty)
      ? fromCommentName
      : (currentUser != null && comment.maNguoiBinhLuan == currentUser.id
            ? currentUser.name
            : 'Khách lưu trú');

  final fromCommentAvatar = comment.avatarNguoiBinhLuan?.trim();
  final avatarUrl = (fromCommentAvatar != null && fromCommentAvatar.isNotEmpty)
      ? fromCommentAvatar
      : (currentUser != null && comment.maNguoiBinhLuan == currentUser.id
            ? currentUser.avatar
            : null);

  final exactDate = comment.ngayBinhLuan != null
      ? DateFormat('dd/MM/yyyy · HH:mm').format(comment.ngayBinhLuan!.toLocal())
      : formatReviewRelativeTime(comment.ngayBinhLuan);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (sheetContext) {
      final maxSheetHeight = MediaQuery.sizeOf(sheetContext).height * 0.78;

      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    ReviewerAvatar(
                      name: reviewerName,
                      avatarUrl: avatarUrl,
                      size: 44,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reviewerName,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15.5,
                              color: Colors.grey.shade900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            exactDate,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Đóng',
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ReviewRatingDisplay(
                  rating: comment.saoBinhLuan,
                  size: 18,
                  showNumericLabel: true,
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: SingleChildScrollView(
                    child: Text(
                      comment.noiDung.trim().isNotEmpty
                          ? comment.noiDung.trim()
                          : 'Khách lưu trú đã đánh giá ${comment.saoBinhLuan} sao.',
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.55,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ),
                ),
                if (canModify && (onEdit != null || onDelete != null)) ...[
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (onDelete != null)
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            onDelete();
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.red.shade700,
                          ),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                          ),
                          label: const Text('Xóa'),
                        ),
                      if (onEdit != null) ...[
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            onEdit();
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.grey.shade900,
                            side: BorderSide(color: Colors.grey.shade400),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 17),
                          label: const Text('Chỉnh sửa'),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}
