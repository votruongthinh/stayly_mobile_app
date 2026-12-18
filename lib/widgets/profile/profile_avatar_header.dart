import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:app_stayly/widgets/room/room_image_gallery.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class AirbnbProfileAvatar extends StatelessWidget {
  const AirbnbProfileAvatar({
    super.key,
    required this.avatarUrl,
    this.size = 64,
    this.isUploading = false,
    this.onTap,
  });

  final String? avatarUrl;
  final double size;
  final bool isUploading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final trimmedUrl = avatarUrl?.trim() ?? '';
    final hasAvatar = trimmedUrl.isNotEmpty;

    final avatarContent = SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipOval(
            child: hasAvatar
                ? CachedNetworkImage(
                    imageUrl: trimmedUrl,
                    memCacheWidth: networkImageCacheWidth(context, size),
                    fit: BoxFit.cover,
                    placeholder: (_, _) => _AirbnbSilhouettePlaceholder(
                      size: size,
                      showSpinner: true,
                    ),
                    errorWidget: (_, _, _) =>
                        _AirbnbSilhouettePlaceholder(size: size),
                  )
                : _AirbnbSilhouettePlaceholder(size: size),
          ),
          if (isUploading)
            ClipOval(
              child: Container(
                color: Colors.black.withValues(alpha: 0.45),
                alignment: Alignment.center,
                child: SizedBox(
                  width: (size * 0.24).clamp(18.0, 32.0),
                  height: (size * 0.24).clamp(18.0, 32.0),
                  child: const CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    if (onTap == null) return avatarContent;

    return GestureDetector(
      onTap: isUploading ? null : onTap,
      behavior: HitTestBehavior.opaque,
      child: avatarContent,
    );
  }
}

class _AirbnbSilhouettePlaceholder extends StatelessWidget {
  const _AirbnbSilhouettePlaceholder({
    required this.size,
    this.showSpinner = false,
  });

  final double size;
  final bool showSpinner;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surfaceSubtle,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: const Alignment(0, 0.52),
            child: Icon(
              Icons.person_rounded,
              size: size * 0.96,
              color: AppColors.textSecondary,
            ),
          ),
          if (showSpinner)
            SizedBox(
              width: (size * 0.22).clamp(16.0, 26.0),
              height: (size * 0.22).clamp(16.0, 26.0),
              child: const CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
        ],
      ),
    );
  }
}

String profileChangeAvatarRoute(BuildContext context) {
  final homeRoute =
      Provider.of<AuthProvider?>(context, listen: false)?.homeRoute ?? '/home';
  return '$homeRoute/profile/change-avatar';
}

enum _ProfileAvatarAction { view, change }

Future<void> showProfileAvatarActions(
  BuildContext context, {
  required String? avatarUrl,
}) async {
  final trimmedUrl = avatarUrl?.trim() ?? '';
  final hasAvatar = trimmedUrl.isNotEmpty;
  final changeRoute = profileChangeAvatarRoute(context);

  final action = await showModalBottomSheet<_ProfileAvatarAction>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (sheetContext) {
      final titleStyle = AppTypography.body.copyWith(
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      );
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: AppRadius.smAll,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Ảnh đại diện', style: AppTypography.heading3),
              const SizedBox(height: AppSpacing.md),
              const Divider(height: 1, color: AppColors.border),
              ListTile(
                key: const Key('profile_avatar_view_action'),
                enabled: hasAvatar,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xxs,
                  vertical: AppSpacing.xxs,
                ),
                leading: const Icon(Icons.visibility_outlined),
                title: Text('Xem ảnh đại diện', style: titleStyle),
                subtitle: hasAvatar
                    ? null
                    : Text(
                        'Bạn chưa có ảnh đại diện',
                        style: AppTypography.caption,
                      ),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_ProfileAvatarAction.view),
              ),
              const Divider(height: 1, color: AppColors.border),
              ListTile(
                key: const Key('profile_avatar_change_action'),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xxs,
                  vertical: AppSpacing.xxs,
                ),
                leading: const Icon(
                  Icons.photo_camera_outlined,
                  color: AppColors.textPrimary,
                ),
                title: Text('Đổi ảnh đại diện', style: titleStyle),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_ProfileAvatarAction.change),
              ),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: AppSpacing.xs),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                    ),
                  ),
                  child: Text(
                    'Hủy',
                    style: AppTypography.button.copyWith(
                      color: AppColors.textPrimary,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
  if (action == null || !context.mounted) return;

  switch (action) {
    case _ProfileAvatarAction.view:
      showRoomImageViewer(context, images: [trimmedUrl], title: 'Ảnh đại diện');
    case _ProfileAvatarAction.change:
      context.push(changeRoute);
  }
}

class ProfileStickyHeader extends StatelessWidget {
  const ProfileStickyHeader({
    super.key,
    required this.backgroundColor,
    required this.displayName,
    required this.displayEmail,
    required this.avatarUrl,
    required this.onAvatarTap,
    this.isUploadingAvatar = false,
    this.trailing,
    this.onBack,
  });

  final Color backgroundColor;
  final String displayName;
  final String displayEmail;
  final String? avatarUrl;
  final VoidCallback onAvatarTap;
  final bool isUploadingAvatar;
  final Widget? trailing;

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: backgroundColor,
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                onBack != null ? AppSpacing.xs : AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  if (onBack != null)
                    IconButton(
                      tooltip: 'Quay lại',
                      onPressed: onBack,
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                      ),
                    ),
                  Semantics(
                    button: true,
                    label: 'Xem hoặc đổi ảnh đại diện',
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.75),
                              width: 1.5,
                            ),
                          ),
                          child: AirbnbProfileAvatar(
                            avatarUrl: avatarUrl,
                            size: 44,
                            isUploading: isUploadingAvatar,
                            onTap: onAvatarTap,
                          ),
                        ),
                        Positioned(
                          right: -2,
                          bottom: -2,
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                              border: Border.all(color: backgroundColor),
                            ),
                            child: const Icon(
                              Icons.camera_alt_outlined,
                              size: 10,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Chào mừng, $displayName',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodyLarge.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (displayEmail.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            displayEmail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: AppSpacing.xs),
                    trailing!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ProfileHeaderRoleBadge extends StatelessWidget {
  const ProfileHeaderRoleBadge({
    super.key,
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
