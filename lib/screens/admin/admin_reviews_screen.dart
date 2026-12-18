import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/host/host_review_model.dart';
import 'package:app_stayly/providers/admin/admin_reviews_provider.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/widgets/admin/admin_common_widgets.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_avatar.dart';
import 'package:app_stayly/widgets/common/stayly_confirm_dialog.dart';
import 'package:app_stayly/widgets/common/stayly_data_card.dart';
import 'package:app_stayly/widgets/common/stayly_filter_chip.dart';
import 'package:app_stayly/widgets/common/stayly_pagination.dart';
import 'package:app_stayly/widgets/common/stayly_search_bar.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/common/stayly_status_badge.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AdminReviewsScreen extends StatefulWidget {
  const AdminReviewsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<AdminReviewsScreen> createState() => _AdminReviewsScreenState();
}

class _AdminReviewsScreenState extends State<AdminReviewsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = Provider.of<AdminReviewsProvider?>(
        context,
        listen: false,
      );
      if (provider != null && !provider.hasLoaded) {
        provider.loadComments();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(
    AdminReviewsProvider provider,
    HostReviewModel item,
  ) async {
    final result = await StaylyConfirmDialog.show(
      context,
      title: 'Xóa đánh giá #${item.comment.id}',
      message:
          'Đánh giá của ${item.comment.tenNguoiBinhLuan ?? 'khách hàng'} sẽ bị gỡ khỏi hệ thống. Bạn chắc chắn muốn tiếp tục?',
      confirmLabel: 'Xóa đánh giá',
      isDestructive: true,
    );
    if (result?.confirmed != true || !mounted) return;

    final outcome = await provider.deleteComment(item.comment.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showStaylySnackBar(
      outcome.message,
      type: outcome.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  void _openDetailDialog(AdminReviewsProvider provider, HostReviewModel item) {
    final comment = item.comment;
    final roomTitle = item.roomName?.trim().isNotEmpty == true
        ? item.roomName!
        : 'Phòng #${comment.maPhong}';
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final textTheme = Theme.of(dialogContext).textTheme;
        return AlertDialog(
          title: Text('Đánh giá #${comment.id}', style: textTheme.titleLarge),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StaylyAvatar(
                      name: comment.tenNguoiBinhLuan ?? 'Khách',
                      avatarUrl: comment.avatarNguoiBinhLuan,
                      size: 38,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            comment.tenNguoiBinhLuan ??
                                'Người dùng #${comment.maNguoiBinhLuan}',
                            style: textTheme.titleMedium,
                          ),
                          Text(
                            roomTitle,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    StaylyStatusBadge.primary(
                      '${comment.saoBinhLuan} / 5 sao',
                      icon: Icons.star_rounded,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    if (comment.ngayBinhLuan != null)
                      Text(
                        formatViDateTime(comment.ngayBinhLuan!),
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  comment.noiDung.trim().isNotEmpty
                      ? comment.noiDung
                      : '(Không có nội dung nhận xét)',
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Đóng'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _confirmDelete(provider, item);
              },
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Xóa đánh giá'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AdminReviewsProvider?>(context);

    final body = provider == null
        ? const StaylyLoadingView(message: 'Đang khởi tạo đánh giá...')
        : provider.isUnauthorized
        ? StaylyUnauthorizedView(
            onAction: () => context.read<AuthProvider>().logout(),
          )
        : AdminResponsiveContainer(
            child: Column(
              children: [
                _ReviewFilterBar(
                  provider: provider,
                  embedded: widget.embedded,
                  searchController: _searchController,
                ),
                Expanded(
                  child: !provider.hasLoaded && provider.isLoading
                      ? const StaylyLoadingView(
                          message: 'Đang tải danh sách đánh giá...',
                        )
                      : provider.errorMessage != null && !provider.hasLoaded
                      ? StaylyErrorView(
                          message: provider.errorMessage!,
                          onRetry: () =>
                              provider.loadComments(forceRefresh: true),
                        )
                      : RefreshIndicator(
                          color: AppColors.primary,
                          onRefresh: () =>
                              provider.loadComments(forceRefresh: true),
                          child: provider.items.isEmpty
                              ? ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  children: [
                                    const SizedBox(height: 48),
                                    StaylyEmptyView(
                                      icon: Icons.rate_review_outlined,
                                      title: 'Không có đánh giá phù hợp',
                                      description:
                                          'Thử xóa bộ lọc sao hoặc thay đổi từ khóa tìm kiếm.',
                                      actionLabel: 'Tải lại',
                                      onAction: () => provider.loadComments(
                                        forceRefresh: true,
                                      ),
                                    ),
                                  ],
                                )
                              : ListView.builder(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.fromLTRB(
                                    AppSpacing.md,
                                    AppSpacing.xs,
                                    AppSpacing.md,
                                    AppSpacing.lg,
                                  ),
                                  itemCount: provider.items.length + 1,
                                  itemBuilder: (context, index) {
                                    if (index == provider.items.length) {
                                      return StaylyPagination(
                                        page: provider.page,
                                        totalPage: provider.totalPage,
                                        isLoading: provider.isLoading,
                                        onPageChanged: (page) =>
                                            provider.loadComments(
                                              page: page,
                                              forceRefresh: true,
                                            ),
                                      );
                                    }
                                    final item = provider.items[index];
                                    return _AdminReviewTile(
                                      item: item,
                                      isSubmitting: provider.isSubmitting,
                                      onDelete: () =>
                                          _confirmDelete(provider, item),
                                      onTap: () =>
                                          _openDetailDialog(provider, item),
                                    );
                                  },
                                ),
                        ),
                ),
              ],
            ),
          );

    if (widget.embedded) {
      return body;
    }

    return Scaffold(
      backgroundColor: AppColors.surfaceSubtle,
      appBar: StaylyAppBar(
        title: 'Đánh giá hệ thống',
        subtitle: provider != null && provider.hasLoaded
            ? '${provider.averageRating.toStringAsFixed(1)} ★ • ${provider.totalItem} đánh giá'
            : null,
        automaticallyImplyLeading: false,
        actions: [
          if (provider != null)
            IconButton(
              tooltip: provider.sort == 'newest'
                  ? 'Đang sắp xếp mới nhất'
                  : 'Đang sắp xếp cũ nhất',
              icon: const Icon(Icons.swap_vert_rounded),
              onPressed: () => provider.setSort(
                provider.sort == 'newest' ? 'oldest' : 'newest',
              ),
            ),
        ],
      ),
      body: body,
    );
  }
}

class _ReviewFilterBar extends StatelessWidget {
  const _ReviewFilterBar({
    required this.provider,
    required this.embedded,
    required this.searchController,
  });

  final AdminReviewsProvider provider;
  final bool embedded;
  final TextEditingController searchController;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (embedded && provider.hasLoaded) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${provider.averageRating.toStringAsFixed(1)} ★ • ${provider.totalItem} đánh giá toàn hệ thống',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => provider.setSort(
                    provider.sort == 'newest' ? 'oldest' : 'newest',
                  ),
                  icon: const Icon(Icons.swap_vert_rounded, size: 17),
                  label: Text(
                    provider.sort == 'newest' ? 'Mới nhất' : 'Cũ nhất',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxs),
          ],
          StaylySearchBar(
            controller: searchController,
            hintText: 'Tìm nội dung, phòng, người đánh giá...',
            onSubmitted: provider.setSearch,
            onClear: () => provider.setSearch(''),
          ),
          const SizedBox(height: AppSpacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                StaylyFilterChip(
                  label: 'Tất cả',
                  selected: provider.ratingFilter == null,
                  onSelected: () => provider.setRatingFilter(null),
                ),
                for (var star = 5; star >= 1; star--) ...[
                  const SizedBox(width: AppSpacing.xs),
                  StaylyFilterChip(
                    label: '$star sao',
                    icon: Icons.star_rounded,
                    selected: provider.ratingFilter == star,
                    onSelected: () => provider.setRatingFilter(star),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminReviewTile extends StatelessWidget {
  const _AdminReviewTile({
    required this.item,
    required this.isSubmitting,
    required this.onDelete,
    required this.onTap,
  });

  final HostReviewModel item;
  final bool isSubmitting;
  final VoidCallback onDelete;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final comment = item.comment;
    final dateText = comment.ngayBinhLuan != null
        ? formatViDate(comment.ngayBinhLuan!)
        : '—';
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: StaylyDataCard(
        leading: StaylyAvatar(
          name: comment.tenNguoiBinhLuan ?? 'Khách',
          avatarUrl: comment.avatarNguoiBinhLuan,
        ),
        title:
            comment.tenNguoiBinhLuan ??
            'Người dùng #${comment.maNguoiBinhLuan}',
        subtitle: comment.noiDung.isNotEmpty
            ? comment.noiDung
            : '(Không có nhận xét)',
        caption: '${item.roomName ?? 'Phòng #${comment.maPhong}'} • $dateText',
        badge: StaylyStatusBadge.primary(
          '${comment.saoBinhLuan}★',
          icon: Icons.star_rounded,
        ),
        trailing: IconButton(
          tooltip: 'Xóa đánh giá',
          icon: Icon(
            Icons.delete_outline_rounded,
            color: isSubmitting ? textTheme.bodySmall?.color : AppColors.error,
          ),
          onPressed: isSubmitting ? null : onDelete,
        ),
        onTap: onTap,
      ),
    );
  }
}
