import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class StaylyPagination extends StatefulWidget {
  const StaylyPagination({
    super.key,
    required this.page,
    required this.totalPage,
    required this.onPageChanged,
    this.isLoading = false,
  });

  final int page;
  final int totalPage;
  final ValueChanged<int> onPageChanged;
  final bool isLoading;

  @override
  State<StaylyPagination> createState() => _StaylyPaginationState();
}

class _StaylyPaginationState extends State<StaylyPagination> {
  /// Trang đã yêu cầu: mỗi trang chỉ tự gọi đúng 1 lần dù widget rebuild nhiều lần.
  int? _requestedPage;
  bool _failed = false;

  @override
  void didUpdateWidget(covariant StaylyPagination oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.page != oldWidget.page) {
      _failed = false;
      // Danh sách được làm mới về trang đầu: cho phép tự tải lại từ đầu.
      if (widget.page < oldWidget.page) _requestedPage = null;
    } else if (oldWidget.isLoading &&
        !widget.isLoading &&
        _requestedPage == widget.page + 1) {
      // Tải xong mà trang không tăng = lỗi: dừng tự gọi, chờ người dùng bấm "Thử lại".
      _failed = true;
    }
  }

  void _requestNext() {
    setState(() => _failed = false);
    _requestedPage = widget.page + 1;
    widget.onPageChanged(widget.page + 1);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.totalPage <= 1) return const SizedBox.shrink();
    final hasMore = widget.page < widget.totalPage;
    final nextPage = widget.page + 1;

    // Danh sách chỉ dựng footer khi nó sắp hiện ra, nên dựng tới đây nghĩa là đã cuộn tới cuối.
    if (hasMore &&
        !widget.isLoading &&
        !_failed &&
        _requestedPage != nextPage) {
      _requestedPage = nextPage;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onPageChanged(nextPage);
      });
    }

    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Center(
        child: !hasMore
            ? Text(
                'Đã hiển thị tất cả',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              )
            : _failed
            ? TextButton.icon(
                onPressed: _requestNext,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Thử lại'),
              )
            : const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: AppColors.primary,
                  semanticsLabel: 'Đang tải thêm',
                ),
              ),
      ),
    );
  }
}
