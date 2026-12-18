import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/models/auth/user_model.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/comment/comment_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/providers/comment/comment_provider.dart';
import 'package:app_stayly/widgets/comment/comment_form.dart';
import 'package:app_stayly/widgets/comment/comment_list.dart';
import 'package:app_stayly/widgets/comment/comment_rating_summary.dart';
import 'package:app_stayly/widgets/comment/review_card.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class RoomCommentSection extends StatelessWidget {
  const RoomCommentSection({
    super.key,
    required this.roomId,
    this.roomTitle,
    this.isFullScreen = false,
  });

  final int roomId;
  final String? roomTitle;
  final bool isFullScreen;

  bool _canModifyComment(
    CommentModel item, {
    required bool isAuthenticated,
    required UserModel? currentUser,
  }) {
    if (!isAuthenticated || currentUser == null) return false;
    return currentUser.isAdmin || item.maNguoiBinhLuan == currentUser.id;
  }

  void _openAllReviews(BuildContext context) {
    if (roomId <= 0) return;
    context.push('/home/room/$roomId/reviews', extra: roomTitle);
  }

  Future<void> _openWriteReviewScreen(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);

    if (!auth.isAuthenticated || auth.user == null) {
      messenger.showStaylySnackBar(
        'Vui lòng đăng nhập để viết đánh giá cho phòng này.',
      );
      return;
    }

    if (!auth.user!.isUser) {
      messenger.showStaylySnackBar(
        'Chỉ tài khoản khách lưu trú (USER) sau khi hoàn tất lưu trú mới có thể viết đánh giá.',
      );
      return;
    }

    if (roomId <= 0) {
      messenger.showStaylySnackBar(
        'Phòng mẫu giao diện không hỗ trợ gửi đánh giá.',
      );
      return;
    }

    final bookingProvider = Provider.of<BookingProvider?>(
      context,
      listen: false,
    );
    if (bookingProvider != null) {
      if (bookingProvider.myBookings.isEmpty &&
          !bookingProvider.isLoadingMyBookings) {
        await bookingProvider.fetchMyBookings();
        if (!context.mounted) return;
      }

      BookingModel? eligible;
      for (final item in bookingProvider.myBookings) {
        if (item.maPhong == roomId && item.canWriteReview) {
          eligible = item;
          break;
        }
      }

      if (eligible == null) {
        messenger.showStaylySnackBar(
          'Chỉ đơn đặt phòng đã hoàn thành và chưa đánh giá mới có thể viết đánh giá. Vui lòng đánh giá từ mục Chuyến đi.',
        );
        return;
      }

      final result = await context.push(
        '/home/room/$roomId/write-review',
        extra: {'roomTitle': roomTitle, 'bookingId': eligible.id},
      );
      if (result == true && context.mounted) {
        await bookingProvider.fetchMyBookings(forceRefresh: true);
      }
      return;
    }

    context.push('/home/room/$roomId/write-review', extra: roomTitle);
  }

  Future<void> _showEditCommentSheet(
    BuildContext context,
    CommentModel comment,
  ) async {
    final commentProvider = Provider.of<CommentProvider?>(
      context,
      listen: false,
    );
    if (commentProvider == null) return;

    final messenger = ScaffoldMessenger.of(context);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: Consumer<CommentProvider>(
            builder: (context, provider, _) {
              final isMutating = provider.mutatingCommentId == comment.id;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Chỉnh sửa đánh giá',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Đóng',
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  CommentForm(
                    isSubmitting: isMutating,
                    initialContent: comment.noiDung,
                    initialRating: comment.saoBinhLuan,
                    submitLabel: 'Cập nhật',
                    onCancel: () => Navigator.of(sheetContext).pop(),
                    onSubmit: (newContent, newRating) async {
                      final ok = await provider.updateComment(
                        commentId: comment.id,
                        noiDung: newContent,
                        saoBinhLuan: newRating,
                      );
                      if (sheetContext.mounted && ok) {
                        Navigator.of(sheetContext).pop();
                      }
                      messenger.showStaylySnackBar(
                        ok
                            ? 'Đã cập nhật bình luận thành công.'
                            : (provider.actionErrorMessage ??
                                  'Không thể cập nhật bình luận.'),
                        type: ok
                            ? StaylySnackBarType.success
                            : StaylySnackBarType.error,
                      );
                      return ok;
                    },
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _confirmAndDeleteComment(
    BuildContext context,
    CommentModel comment,
  ) async {
    final commentProvider = Provider.of<CommentProvider?>(
      context,
      listen: false,
    );
    if (commentProvider == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Xóa bình luận'),
        content: const Text(
          'Bạn có chắc chắn muốn xóa bình luận này không? Hành động này không thể hoàn tác.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final ok = await commentProvider.deleteComment(comment.id);

    if (context.mounted) {
      messenger.showStaylySnackBar(
        ok
            ? 'Đã xóa bình luận thành công.'
            : (commentProvider.actionErrorMessage ??
                  'Không thể xóa bình luận.'),
        type: ok ? StaylySnackBarType.success : StaylySnackBarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final commentProvider = Provider.of<CommentProvider?>(context);

    final isCurrentRoom = commentProvider?.currentRoomId == roomId;
    final comments = isCurrentRoom
        ? (commentProvider?.comments ?? const <CommentModel>[])
        : const <CommentModel>[];
    final isLoading = isCurrentRoom && (commentProvider?.isLoading ?? false);
    final mutatingId = commentProvider?.mutatingCommentId;
    final errorMessage = isCurrentRoom ? commentProvider?.errorMessage : null;
    final averageRating = isCurrentRoom
        ? (commentProvider?.averageRating ?? 0.0)
        : 0.0;
    final totalComments = isCurrentRoom
        ? (commentProvider?.totalComments ?? 0)
        : 0;

    if (isFullScreen) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CommentRatingSummary(
            averageRating: averageRating,
            totalComments: totalComments,
          ),
          if (roomId > 0) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _openWriteReviewScreen(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.grey.shade900,
                  side: BorderSide(color: Colors.grey.shade900),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.edit_note_rounded, size: 20),
                label: const Text(
                  'Viết đánh giá',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          CommentList(
            comments: comments,
            isLoading: isLoading,
            errorMessage: errorMessage,
            mutatingCommentId: mutatingId,
            currentUser: auth.user,
            isAuthenticated: auth.isAuthenticated,
            onRetry: () {
              commentProvider?.fetchComments(roomId, forceRefresh: true);
            },
            onEditComment: (comment) => _showEditCommentSheet(context, comment),
            onDeleteComment: (comment) =>
                _confirmAndDeleteComment(context, comment),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.star_rounded,
              color: totalComments > 0
                  ? const Color(0xFFFFB800)
                  : Colors.grey.shade800,
              size: 23,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                totalComments > 0
                    ? '${averageRating.toStringAsFixed(1)} · $totalComments đánh giá'
                    : 'Đánh giá từ khách lưu trú',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 17.5,
                  color: Colors.grey.shade900,
                ),
              ),
            ),
            if (totalComments > 0 && roomId > 0)
              TextButton(
                onPressed: () => _openAllReviews(context),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.grey.shade900,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                ),
                child: const Text(
                  'Xem tất cả',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),

        HorizontalReviewList(
          comments: comments,
          isLoading: isLoading,
          errorMessage: errorMessage,
          currentUser: auth.user,
          onRetry: () {
            commentProvider?.fetchComments(roomId, forceRefresh: true);
          },
          onCardTap: (comment) {
            final canModify = _canModifyComment(
              comment,
              isAuthenticated: auth.isAuthenticated,
              currentUser: auth.user,
            );
            showReviewDetailSheet(
              context: context,
              comment: comment,
              currentUser: auth.user,
              canModify: canModify,
              onEdit: canModify
                  ? () => _showEditCommentSheet(context, comment)
                  : null,
              onDelete: canModify
                  ? () => _confirmAndDeleteComment(context, comment)
                  : null,
            );
          },
        ),

        if (roomId > 0) ...[
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => _openWriteReviewScreen(context),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.grey.shade900,
                side: BorderSide(color: Colors.grey.shade900, width: 1.1),
                padding: const EdgeInsets.symmetric(vertical: 13.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Viết đánh giá',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
