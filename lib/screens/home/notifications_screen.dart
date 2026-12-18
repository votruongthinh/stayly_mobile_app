import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/notification/notification_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/notification/notification_provider.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<NotificationProvider?>(
        context,
        listen: false,
      )?.fetchNotifications();
    });
  }

  Future<void> _handleRefresh() async {
    final provider = Provider.of<NotificationProvider?>(context, listen: false);
    if (provider == null) return;
    await provider.fetchNotifications(forceRefresh: true);
  }

  Future<void> _handleMarkAllAsRead() async {
    final provider = Provider.of<NotificationProvider?>(context, listen: false);
    if (provider == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final success = await provider.markAllAsRead();
    if (!mounted) return;
    messenger.showStaylySnackBar(
      success
          ? 'Đã đánh dấu tất cả thông báo là đã đọc.'
          : (provider.actionErrorMessage ??
                'Không thể đánh dấu đọc tất cả thông báo.'),
      type: success ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  Future<void> _handleTapNotification(NotificationModel item) async {
    final provider = Provider.of<NotificationProvider?>(context, listen: false);
    final auth = Provider.of<AuthProvider?>(context, listen: false);

    if (provider != null && !item.daDoc) {
      final success = await provider.markAsRead(item.id);
      if (!success && mounted) {
        ScaffoldMessenger.of(context).showStaylySnackBar(
          provider.actionErrorMessage ?? 'Không thể cập nhật thông báo.',
          type: StaylySnackBarType.error,
        );
      }
    }

    if (!mounted) return;
    final targetRoute = _resolveAppRoute(
      item.duongDan,
      roleId: auth?.user?.roleId,
    );
    if (targetRoute != null) {
      context.go(targetRoute);
    }
  }

  String? _resolveAppRoute(String? rawPath, {int? roleId}) {
    if (rawPath == null || rawPath.trim().isEmpty) return null;
    final path = rawPath.trim().toLowerCase();

    if (roleId == 1) {
      final adminBookingMatch = RegExp(
        r'/(?:admin|host)/bookings/(\d+)',
      ).firstMatch(path);
      if (adminBookingMatch != null) {
        return '/admin/transactions/booking/${adminBookingMatch.group(1)}';
      }
      final adminHostReqMatch = RegExp(
        r'/(?:admin/host|host/requests?)/(\d+)',
      ).firstMatch(path);
      if (adminHostReqMatch != null) {
        return '/admin/users/request/${adminHostReqMatch.group(1)}';
      }
      if (path.contains('/host/requests') ||
          path.contains('/host-request') ||
          path.contains('/users')) {
        return '/admin/users?tab=requests';
      }
      final adminRoomMatch = RegExp(r'/rooms/(\d+)').firstMatch(path);
      if (adminRoomMatch != null) {
        return '/admin/rooms/${adminRoomMatch.group(1)}';
      }
      if (path.contains('/rooms')) return '/admin/rooms';
      if (path.contains('/payments') || path.contains('/bookings')) {
        return '/admin/transactions';
      }
      if (path.contains('/comments') || path.contains('/reviews')) {
        return '/admin/rooms?tab=reviews';
      }
      if (path.contains('/vip')) return '/admin/promotions?tab=vip';
      if (path.contains('/voucher')) return '/admin/promotions?tab=vouchers';
      return '/admin';
    }

    if (roleId == 3) {
      final hostBookingMatch = RegExp(r'/host/bookings/(\d+)').firstMatch(path);
      if (hostBookingMatch != null) {
        return '/host/bookings/${hostBookingMatch.group(1)}';
      }
      if (path.contains('/host/rooms')) return '/host/rooms';
      if (path.contains('/host/bookings')) return '/host/bookings';
      if (path.contains('/host/reviews')) return '/host/reviews';
      if (path.contains('/host/revenue')) return '/host/revenue';
      if (path.contains('/host/profile') || path.contains('/host/requests')) {
        return '/host/profile';
      }
      if (path.endsWith('/host') || path.contains('/app/host')) return '/host';
      return null;
    }

    if (roleId == 2) {
      final paymentMatch = RegExp(r'/bookings/(\d+)/payment').firstMatch(path);
      if (paymentMatch != null) {
        return '/home/bookings/${paymentMatch.group(1)}/payment';
      }
      if (path.contains('/vip')) return '/home/vip';
      if (path.contains('/voucher')) return '/home/vouchers';
      if (path.contains('/trips') || path.contains('/bookings')) {
        return '/home/trips';
      }
      if (path.contains('/favorites')) return '/home/trips?tab=saved';
      if (path.contains('/profile') || path.contains('/host/requests')) {
        return '/home/profile';
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<NotificationProvider?>(context);
    final unreadCount = provider?.unreadCount ?? 0;
    final isSubmitting = provider?.isSubmitting ?? false;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Thông báo', style: AppTypography.heading3),
            if (unreadCount > 0) ...[
              const SizedBox(width: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: 2,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: AppRadius.pillAll,
                ),
                child: Text(
                  '$unreadCount mới',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: (provider == null || unreadCount == 0 || isSubmitting)
                ? null
                : _handleMarkAllAsRead,
            child: Text(isSubmitting ? 'Đang xử lý...' : 'Đọc tất cả'),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppColors.border),
        ),
      ),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(NotificationProvider? provider) {
    if (provider == null) {
      return _buildEmptyState();
    }

    if (provider.isLoading && !provider.hasLoaded) {
      return const StaylyLoadingView(message: 'Đang tải thông báo...');
    }

    if (provider.errorMessage != null && !provider.hasLoaded) {
      return StaylyErrorView(
        title: 'Không thể tải thông báo',
        message: provider.errorMessage!,
        onRetry: _handleRefresh,
      );
    }

    if (provider.items.isEmpty) {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _handleRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.65,
              child: _buildEmptyState(),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _handleRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md - 2,
          AppSpacing.md,
          AppSpacing.xl,
        ),
        itemCount:
            provider.items.length + (provider.errorMessage != null ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs + 2),
        itemBuilder: (context, index) {
          if (provider.errorMessage != null && index == 0) {
            return Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.errorTint,
                borderRadius: AppRadius.mdAll,
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      provider.errorMessage!,
                      style: AppTypography.caption.copyWith(
                        fontSize: 12.5,
                        color: AppColors.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _handleRefresh,
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            );
          }

          final itemIndex = provider.errorMessage != null ? index - 1 : index;
          final item = provider.items[itemIndex];
          return _NotificationCard(
            item: item,
            onTap: () => _handleTapNotification(item),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return const StaylyEmptyView(
      icon: Icons.notifications_none_rounded,
      title: 'Chưa có thông báo mới',
      description:
          'Thông báo về đặt phòng, thanh toán và cập nhật tài khoản sẽ xuất hiện tại đây.',
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item, required this.onTap});

  final NotificationModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = _NotificationVisualStyle.fromType(item.loai);
    final isUnread = !item.daDoc;

    return Semantics(
      button: true,
      label:
          '${item.tieuDe.isNotEmpty ? item.tieuDe : 'Thông báo hệ thống'}${isUnread ? ', chưa đọc' : ''}',
      child: Material(
        color: isUnread ? AppColors.primaryTint : AppColors.surface,
        borderRadius: AppRadius.mdAll + BorderRadius.circular(2),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.mdAll + BorderRadius.circular(2),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md - 2),
            decoration: BoxDecoration(
              borderRadius: AppRadius.mdAll + BorderRadius.circular(2),
              border: Border.all(
                color: isUnread
                    ? AppColors.primary.withValues(alpha: 0.35)
                    : AppColors.border,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: style.backgroundColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(style.icon, color: style.iconColor, size: 20),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              item.tieuDe.isNotEmpty
                                  ? item.tieuDe
                                  : 'Thông báo hệ thống',
                              style: AppTypography.body.copyWith(
                                fontWeight: isUnread
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                          if (isUnread) ...[
                            const SizedBox(width: AppSpacing.xs),
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(top: 5),
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (item.noiDung.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          item.noiDung,
                          style: AppTypography.body.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
                      if (item.createdAt != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          '${formatViDate(item.createdAt!)} • ${formatViTime(item.createdAt!)}',
                          style: AppTypography.caption.copyWith(fontSize: 11.5),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationVisualStyle {
  const _NotificationVisualStyle({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
  });

  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;

  factory _NotificationVisualStyle.fromType(String rawType) {
    final type = rawType.toLowerCase();
    if (type.contains('room')) {
      return const _NotificationVisualStyle(
        icon: Icons.apartment_rounded,
        iconColor: Color(0xFF1565C0),
        backgroundColor: Color(0xFFEAF3FF),
      );
    }
    if (type.contains('booking') || type.contains('dat_phong')) {
      return const _NotificationVisualStyle(
        icon: Icons.calendar_month_rounded,
        iconColor: AppColors.primary,
        backgroundColor: AppColors.primaryTint,
      );
    }
    if (type.contains('payment') || type.contains('thanh_toan')) {
      return const _NotificationVisualStyle(
        icon: Icons.payments_outlined,
        iconColor: AppColors.success,
        backgroundColor: AppColors.successTint,
      );
    }
    if (type.contains('host')) {
      return const _NotificationVisualStyle(
        icon: Icons.verified_user_outlined,
        iconColor: AppColors.warning,
        backgroundColor: AppColors.warningTint,
      );
    }
    return const _NotificationVisualStyle(
      icon: Icons.notifications_none_rounded,
      iconColor: AppColors.textPrimary,
      backgroundColor: AppColors.surfaceSubtle,
    );
  }
}
