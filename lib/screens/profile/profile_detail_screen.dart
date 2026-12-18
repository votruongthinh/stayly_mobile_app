import 'dart:async';

import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/profile/profile_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_status_badge.dart';
import 'package:app_stayly/widgets/profile/profile_avatar_header.dart';
import 'package:app_stayly/widgets/profile/profile_info_section.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class ProfileDetailScreen extends StatefulWidget {
  const ProfileDetailScreen({super.key});

  @override
  State<ProfileDetailScreen> createState() => _ProfileDetailScreenState();
}

class _ProfileDetailScreenState extends State<ProfileDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(context.read<ProfileProvider>().fetchProfile());
    });
  }

  String _resolveEditRoute(BuildContext context) {
    final homeRoute =
        Provider.of<AuthProvider?>(context, listen: false)?.homeRoute ??
        '/home';
    return '$homeRoute/profile/edit';
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final profileProvider = context.watch<ProfileProvider>();
    final profile = profileProvider.profile;
    final authUser = authProvider.user;

    final resolvedName = (profile?.name.trim().isNotEmpty ?? false)
        ? profile!.name.trim()
        : (authUser?.name.trim().isNotEmpty ?? false)
        ? authUser!.name.trim()
        : 'Khách Stayly';
    final resolvedEmail = (profile?.email.trim().isNotEmpty ?? false)
        ? profile!.email.trim()
        : (authUser?.email.trim() ?? 'Chưa cập nhật');
    final avatarUrl = profile?.avatar ?? authUser?.avatar;
    final phone = profile?.phone;
    final birthDay = profile?.birthDay;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StaylyAppBar(
        title: 'Chi tiết hồ sơ',
        actions: [
          TextButton(
            onPressed: () => context.push(_resolveEditRoute(context)),
            child: const Text('Chỉnh sửa'),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => profileProvider.fetchProfile(forceRefresh: true),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (profileProvider.errorMessage != null) ...[
                    ProfileErrorBanner(
                      message: profileProvider.errorMessage!,
                      isRetrying: profileProvider.isLoading,
                      onRetry: () =>
                          profileProvider.fetchProfile(forceRefresh: true),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.xlAll,
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppShadows.card,
                    ),
                    child: Column(
                      children: [
                        AirbnbProfileAvatar(
                          avatarUrl: avatarUrl,
                          size: AppSizes.avatarLg,
                          isUploading: profileProvider.isUploadingAvatar,
                          onTap: () => showProfileAvatarActions(
                            context,
                            avatarUrl: avatarUrl,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          resolvedName,
                          style: AppTypography.heading1,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        StaylyStatusBadge.neutral(
                          profile?.roleLabel ?? 'Khách hàng',
                        ),
                        if (profile?.createdAt != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Tham gia Stayly năm ${profile!.createdAt!.year}',
                            style: AppTypography.caption,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Thông tin cá nhân', style: AppTypography.heading3),
                  const SizedBox(height: AppSpacing.xs),
                  ProfileSectionCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    child: Column(
                      children: [
                        ProfileInfoRow(
                          icon: Icons.person_outline_rounded,
                          label: 'Họ và tên',
                          value: resolvedName,
                        ),
                        const Divider(height: 1, color: AppColors.border),
                        ProfileInfoRow(
                          icon: Icons.mail_outline_rounded,
                          label: 'Email',
                          value: resolvedEmail,
                        ),
                        const Divider(height: 1, color: AppColors.border),
                        ProfileInfoRow(
                          icon: Icons.phone_outlined,
                          label: 'Số điện thoại',
                          value: phone ?? 'Chưa cập nhật',
                          isPlaceholder: phone == null,
                        ),
                        const Divider(height: 1, color: AppColors.border),
                        ProfileInfoRow(
                          icon: Icons.wc_rounded,
                          label: 'Giới tính',
                          value: profile?.genderLabel ?? 'Chưa cập nhật',
                          isPlaceholder: profile?.gender == null,
                        ),
                        const Divider(height: 1, color: AppColors.border),
                        ProfileInfoRow(
                          icon: Icons.cake_outlined,
                          label: 'Ngày sinh',
                          value: birthDay != null
                              ? formatViDate(birthDay)
                              : 'Chưa cập nhật',
                          isPlaceholder: birthDay == null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
