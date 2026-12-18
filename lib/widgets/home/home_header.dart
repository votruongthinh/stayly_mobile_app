import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/widgets/common/stayly_avatar.dart';
import 'package:flutter/material.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.greeting,
    required this.userName,
    required this.avatarUrl,
    required this.unreadNotifications,
    required this.onAvatarTap,
    required this.onNotificationTap,
    this.onChatTap,
  });

  final String greeting;
  final String userName;
  final String? avatarUrl;
  final int unreadNotifications;
  final VoidCallback onAvatarTap;
  final VoidCallback onNotificationTap;

  final VoidCallback? onChatTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Semantics(
          button: true,
          label: 'Mở hồ sơ của $userName',
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onAvatarTap,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border, width: 1.5),
              ),
              child: StaylyAvatar(
                name: userName,
                avatarUrl: avatarUrl,
                size: 44,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: AppTypography.caption.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                userName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.heading3,
              ),
            ],
          ),
        ),
        if (onChatTap != null) ...[
          const SizedBox(width: AppSpacing.xs),
          Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.mdAll,
              side: const BorderSide(color: AppColors.border),
            ),
            child: IconButton(
              tooltip: 'Trợ lý AI',
              onPressed: onChatTap,
              icon: const Icon(
                Icons.auto_awesome_outlined,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
        const SizedBox(width: AppSpacing.xs),
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.mdAll,
            side: const BorderSide(color: AppColors.border),
          ),
          child: IconButton(
            tooltip: 'Thông báo',
            onPressed: onNotificationTap,
            icon: Badge.count(
              count: unreadNotifications,
              isLabelVisible: unreadNotifications > 0,
              backgroundColor: AppColors.primary,
              child: const Icon(
                Icons.notifications_none_rounded,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTypography.heading3),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: AppTypography.caption),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}
