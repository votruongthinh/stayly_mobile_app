import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/comment/comment_provider.dart';
import 'package:app_stayly/widgets/comment/review_card.dart';
import 'package:app_stayly/widgets/comment/review_rating_bar.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class WriteReviewScreen extends StatefulWidget {
  const WriteReviewScreen({
    super.key,
    required this.roomId,
    this.roomTitle,
    this.bookingId,
  });

  final int roomId;
  final String? roomTitle;
  final int? bookingId;

  @override
  State<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends State<WriteReviewScreen> {
  static const int _maxCommentLength = 1000;

  final TextEditingController _contentController = TextEditingController();
  final FocusNode _contentFocusNode = FocusNode();

  int _selectedRating = 5;
  String? _validationError;
  String? _submitError;
  bool _didSubmitSuccess = false;

  bool get _hasUnsavedChanges =>
      !_didSubmitSuccess && _contentController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CommentProvider>().clearActionError();
    });
  }

  @override
  void dispose() {
    _contentController.dispose();
    _contentFocusNode.dispose();
    super.dispose();
  }

  void _popScreen([bool result = false]) {
    if (context.canPop()) {
      context.pop(result);
    } else {
      context.go('/home/room/${widget.roomId}');
    }
  }

  Future<bool> _confirmDiscardIfNeeded() async {
    final isSubmitting = context.read<CommentProvider>().isSubmitting;
    if (isSubmitting) return false;
    if (!_hasUnsavedChanges) return true;

    FocusScope.of(context).unfocus();

    final shouldDiscard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Bỏ đánh giá đang viết?',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Nội dung đánh giá bạn đã nhập chưa được đăng. Bạn có chắc chắn muốn thoát không?',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade700,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(foregroundColor: Colors.grey.shade800),
            child: const Text(
              'Tiếp tục viết',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Thoát',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

    return shouldDiscard == true;
  }

  Future<void> _handleClosePressed() async {
    final canLeave = await _confirmDiscardIfNeeded();
    if (!mounted || !canLeave) return;
    _popScreen(false);
  }

  Future<void> _handlePostPressed() async {
    final commentProvider = context.read<CommentProvider>();
    if (commentProvider.isSubmitting) return;

    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);

    if (!auth.isAuthenticated || auth.user == null) {
      setState(() {
        _submitError = 'Vui lòng đăng nhập để đăng đánh giá.';
      });
      return;
    }

    if (!auth.user!.isUser) {
      setState(() {
        _submitError =
            'Chỉ tài khoản khách lưu trú (USER) mới có thể đăng đánh giá.';
      });
      return;
    }

    if (_selectedRating < 1 || _selectedRating > 5) {
      setState(() {
        _validationError = 'Vui lòng chọn mức đánh giá từ 1 đến 5 sao.';
      });
      return;
    }

    final trimmedContent = _contentController.text.trim();
    if (trimmedContent.isEmpty) {
      setState(() {
        _validationError = 'Vui lòng nhập nội dung đánh giá trước khi đăng.';
      });
      _contentFocusNode.requestFocus();
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _validationError = null;
      _submitError = null;
    });

    final success = await commentProvider.createComment(
      roomId: widget.roomId,
      bookingId: widget.bookingId,
      noiDung: trimmedContent,
      saoBinhLuan: _selectedRating,
      currentUserName: auth.user!.name,
      currentUserAvatar: auth.user!.avatar,
    );

    if (!mounted) return;

    if (success) {
      _didSubmitSuccess = true;
      messenger.showStaylySnackBar(
        'Đăng đánh giá thành công!',
        type: StaylySnackBarType.success,
      );
      _popScreen(true);
    } else {
      final err =
          commentProvider.actionErrorMessage ??
          'Không thể đăng đánh giá. Vui lòng thử lại.';
      setState(() {
        _submitError = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final commentProvider = context.watch<CommentProvider>();
    final isSubmitting = commentProvider.isSubmitting;

    final user = auth.user;
    final userName = (user?.name != null && user!.name.trim().isNotEmpty)
        ? user.name.trim()
        : 'Khách lưu trú';
    final userAvatar = user?.avatar;
    final hasTypedContent = _contentController.text.trim().isNotEmpty;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final canLeave = await _confirmDiscardIfNeeded();
        if (!mounted || !canLeave) return;
        _popScreen(false);
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
          toolbarHeight: 54,
          automaticallyImplyLeading: false,
          leadingWidth: 56,
          leading: IconButton(
            tooltip: 'Đóng',
            onPressed: isSubmitting ? null : _handleClosePressed,
            icon: Icon(
              Icons.close_rounded,
              size: 24,
              color: isSubmitting ? Colors.grey.shade400 : Colors.grey.shade900,
            ),
          ),
          centerTitle: true,
          title: const Text(
            'Viết đánh giá',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: _PostButton(
                  isSubmitting: isSubmitting,
                  hasTypedContent: hasTypedContent,
                  onPressed: _handlePostPressed,
                ),
              ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Divider(height: 1, color: Colors.grey.shade200),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_submitError != null) ...[
                  _SubmitErrorBanner(message: _submitError!),
                ],

                _ReviewerHeader(
                  userName: userName,
                  userAvatar: userAvatar,
                  roomTitle: widget.roomTitle,
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Divider(height: 1),
                ),

                Text(
                  'Đánh giá trải nghiệm của bạn',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey.shade900,
                  ),
                ),
                const SizedBox(height: 8),
                ReviewRatingSelector(
                  rating: _selectedRating,
                  enabled: !isSubmitting,
                  starSize: 36,
                  onRatingChanged: (value) {
                    setState(() {
                      _selectedRating = value;
                    });
                  },
                ),

                const SizedBox(height: 18),

                _ReviewContentField(
                  controller: _contentController,
                  focusNode: _contentFocusNode,
                  isSubmitting: isSubmitting,
                  hasError: _validationError != null,
                  onChanged: (_) {
                    setState(() {
                      if (_validationError != null) {
                        _validationError = null;
                      }
                    });
                  },
                ),
                if (_validationError != null) ...[
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      _validationError!,
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PostButton extends StatelessWidget {
  const _PostButton({
    required this.isSubmitting,
    required this.hasTypedContent,
    required this.onPressed,
  });

  final bool isSubmitting;
  final bool hasTypedContent;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: isSubmitting ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: hasTypedContent
            ? AppColors.primary
            : AppColors.textPrimary,
        disabledBackgroundColor: AppColors.border,
        minimumSize: const Size(72, 38),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      child: isSubmitting
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.surface,
              ),
            )
          : const Text(
              'Đăng',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
                color: AppColors.surface,
              ),
            ),
    );
  }
}

class _SubmitErrorBanner extends StatelessWidget {
  const _SubmitErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 20,
            color: Colors.red.shade700,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: Colors.red.shade900,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewerHeader extends StatelessWidget {
  const _ReviewerHeader({
    required this.userName,
    required this.userAvatar,
    required this.roomTitle,
  });

  final String userName;
  final String? userAvatar;
  final String? roomTitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ReviewerAvatar(name: userName, avatarUrl: userAvatar, size: 46),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                userName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                (roomTitle != null && roomTitle!.trim().isNotEmpty)
                    ? 'Đánh giá cho ${roomTitle!.trim()}'
                    : 'Hiển thị công khai trên trang phòng lưu trú',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReviewContentField extends StatelessWidget {
  const _ReviewContentField({
    required this.controller,
    required this.focusNode,
    required this.isSubmitting,
    required this.hasError,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isSubmitting;
  final bool hasError;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasError ? Colors.red.shade400 : Colors.grey.shade300,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: controller,
            focusNode: focusNode,
            enabled: !isSubmitting,
            minLines: 6,
            maxLines: null,
            maxLength: _WriteReviewScreenState._maxCommentLength,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            onChanged: onChanged,
            style: TextStyle(
              fontSize: 15,
              height: 1.5,
              color: Colors.grey.shade900,
            ),
            decoration: InputDecoration(
              hintText: 'Nhập cảm nhận của bạn về chỗ ở...',
              hintStyle: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
              counterStyle: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 11.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
