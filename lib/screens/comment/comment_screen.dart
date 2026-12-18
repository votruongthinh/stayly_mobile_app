import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/providers/comment/comment_provider.dart';
import 'package:app_stayly/widgets/comment/room_comment_section.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class CommentScreen extends StatefulWidget {
  const CommentScreen({super.key, required this.roomId, this.roomTitle});

  final int roomId;
  final String? roomTitle;

  @override
  State<CommentScreen> createState() => _CommentScreenState();
}

class _CommentScreenState extends State<CommentScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = Provider.of<CommentProvider?>(context, listen: false);
      if (provider != null && provider.currentRoomId != widget.roomId) {
        provider.fetchComments(widget.roomId);
      }
    });
  }

  void _handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home/room/${widget.roomId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final commentProvider = Provider.of<CommentProvider?>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StaylyAppBar(
        title: widget.roomTitle != null && widget.roomTitle!.trim().isNotEmpty
            ? 'Đánh giá · ${widget.roomTitle}'
            : 'Tất cả đánh giá',
        leading: IconButton(
          tooltip: 'Quay lại',
          onPressed: () => _handleBack(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          await commentProvider?.fetchComments(
            widget.roomId,
            forceRefresh: true,
          );
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          child: RoomCommentSection(
            roomId: widget.roomId,
            roomTitle: widget.roomTitle,
            isFullScreen: true,
          ),
        ),
      ),
    );
  }
}
