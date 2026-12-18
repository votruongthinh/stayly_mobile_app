import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/vip/vip_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/profile/profile_provider.dart';
import 'package:app_stayly/providers/vip/vip_provider.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

Color vipThemeColorForCode(String? code) {
  switch ((code ?? '').trim().toUpperCase()) {
    case 'DIAMOND':
      return const Color(0xFF6D28D9);
    case 'PLATINUM':
      return const Color(0xFF0284C7);
    case 'GOLD':
      return const Color(0xFFB4830C);
    case 'SILVER':
      return const Color(0xFF64748B);
    case 'BRONZE':
    default:
      return const Color(0xFF9A6340);
  }
}

IconData vipIconForCode(String? code) {
  switch ((code ?? '').trim().toUpperCase()) {
    case 'DIAMOND':
      return Icons.diamond_rounded;
    case 'PLATINUM':
      return Icons.workspace_premium_rounded;
    case 'GOLD':
      return Icons.military_tech_rounded;
    case 'SILVER':
      return Icons.stars_rounded;
    case 'BRONZE':
    default:
      return Icons.star_rounded;
  }
}

class VipMembershipScreen extends StatefulWidget {
  const VipMembershipScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<VipMembershipScreen> createState() => _VipMembershipScreenState();
}

class _VipMembershipScreenState extends State<VipMembershipScreen> {
  int? _selectedTierId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<VipProvider?>(
        context,
        listen: false,
      )?.loadMyVip(forceRefresh: true);
    });
  }

  String _resolveGreetingName(
    BuildContext context,
    MyVipOverviewModel? overview,
  ) {
    final profileName = Provider.of<ProfileProvider?>(
      context,
    )?.profile?.name.trim();
    if (profileName != null && profileName.isNotEmpty) return profileName;

    final authName = Provider.of<AuthProvider?>(context)?.user?.name.trim();
    if (authName != null && authName.isNotEmpty) return authName;

    final memberName = overview?.member?.userName?.trim();
    if (memberName != null && memberName.isNotEmpty) return memberName;

    return 'Quý khách';
  }

  void _handleFindDeals(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('/home/vouchers');
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _handleBack(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    router?.go('/home/profile');
  }

  @override
  Widget build(BuildContext context) {
    final vipProvider = Provider.of<VipProvider?>(context);
    final overview = vipProvider?.myOverview;
    final currentTier = overview?.member?.hangVip;
    final headerColor = vipThemeColorForCode(currentTier?.maHang);
    final greetingName = _resolveGreetingName(context, overview);

    final sortedTiers = List<VipTierModel>.of(
      overview?.allTiers ?? const <VipTierModel>[],
    )..sort((a, b) => a.thuTuCap.compareTo(b.thuTuCap));

    VipTierModel? selectedTier;
    if (sortedTiers.isNotEmpty) {
      final wantedId = _selectedTierId ?? currentTier?.id;
      selectedTier = sortedTiers.firstWhere(
        (t) => t.id == wantedId,
        orElse: () => sortedTiers.first,
      );
    }

    final Widget scrollContent;
    if (vipProvider == null) {
      scrollContent = const StaylyLoadingView(
        message: 'Đang khởi tạo thông tin hạng VIP...',
      );
    } else if (vipProvider.isLoadingMyVip && overview == null) {
      scrollContent = const StaylyLoadingView(
        message: 'Đang tải thông tin hạng VIP...',
      );
    } else if (vipProvider.errorMessage != null && overview == null) {
      scrollContent = StaylyErrorView(
        message: vipProvider.errorMessage!,
        onRetry: () => vipProvider.loadMyVip(forceRefresh: true),
      );
    } else {
      scrollContent = RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => vipProvider.loadMyVip(forceRefresh: true),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            bottom: widget.embedded ? AppSpacing.xl : AppSpacing.xxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildOverviewHeader(overview, sortedTiers, headerColor),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.md,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _VipUpgradeTipBanner(),
                        const SizedBox(height: AppSpacing.lg),
                        const _WhatIsStaylyVipSection(),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Stayly VIP có những lợi ích gì?',
                          style: AppTypography.heading3.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ..._buildTierBenefits(
                          sortedTiers,
                          selectedTier,
                          currentTier?.id,
                        ),
                        ..._buildTierHistory(overview),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Sẵn sàng để trở thành Stayly VIP chưa?',
                          style: AppTypography.heading3.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Hoàn thành mỗi chuyến lưu trú trên Stayly để tích lũy chi tiêu, nhận ưu đãi giảm giá trực tiếp và mở khóa kho Voucher độc quyền.',
                          style: AppTypography.caption.copyWith(height: 1.45),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        const _VipProgramNotesAccordion(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (widget.embedded) {
      return ColoredBox(color: AppColors.surfaceSubtle, child: scrollContent);
    }

    return Scaffold(
      backgroundColor: AppColors.surfaceSubtle,
      body: Column(
        children: [
          _VipTopHeaderBar(
            backgroundColor: headerColor,
            greetingName: greetingName,
            onBackTap: () => _handleBack(context),
          ),
          Expanded(child: scrollContent),
        ],
      ),
      bottomNavigationBar: _VipBottomCtaBar(
        onFindDealsTap: () => _handleFindDeals(context),
      ),
    );
  }

  Widget _buildOverviewHeader(
    MyVipOverviewModel? overview,
    List<VipTierModel> sortedTiers,
    Color headerColor,
  ) {
    return Stack(
      children: [
        Container(
          height: 92,
          decoration: BoxDecoration(
            color: headerColor,
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(24),
            ),
          ),
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                0,
              ),
              child: _VipOverviewFloatingCard(
                member: overview?.member,
                nextTier: overview?.nextTier,
                progress: overview?.progress,
                allTiers: sortedTiers,
                accentColor: headerColor,
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildTierBenefits(
    List<VipTierModel> sortedTiers,
    VipTierModel? selectedTier,
    int? currentTierId,
  ) {
    return [
      if (sortedTiers.isNotEmpty && selectedTier != null) ...[
        _InteractiveTierBenefitsMatrix(
          tiers: sortedTiers,
          selectedTier: selectedTier,
          currentTierId: currentTierId,
          onSelectTier: (tier) {
            setState(() => _selectedTierId = tier.id);
          },
        ),
        const SizedBox(height: AppSpacing.xs),
        _TierRenewalNote(tier: selectedTier),
      ] else
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            'Chi tiết quyền lợi 5 hạng thành viên sẽ hiển thị sau khi đồng bộ cấu hình từ hệ thống.',
            style: AppTypography.caption,
          ),
        ),
    ];
  }

  List<Widget> _buildTierHistory(MyVipOverviewModel? overview) {
    return [
      if ((overview?.recentHistory ?? const []).isNotEmpty) ...[
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Lịch sử thay đổi hạng',
          style: AppTypography.heading3.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.sm),
        Material(
          color: AppColors.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.lgAll,
            side: BorderSide(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < overview!.recentHistory.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: AppColors.border),
                _HistoryTile(item: overview.recentHistory[i]),
              ],
            ],
          ),
        ),
      ],
    ];
  }
}

class _VipTopHeaderBar extends StatelessWidget {
  const _VipTopHeaderBar({
    required this.backgroundColor,
    required this.greetingName,
    required this.onBackTap,
  });

  final Color backgroundColor;
  final String greetingName;
  final VoidCallback onBackTap;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: backgroundColor,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              IconButton(
                tooltip: 'Quay lại',
                onPressed: onBackTap,
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              Expanded(
                child: Text(
                  'Chào $greetingName',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.heading3.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
        ),
      ),
    );
  }
}

class _VipOverviewFloatingCard extends StatelessWidget {
  const _VipOverviewFloatingCard({
    required this.member,
    required this.nextTier,
    required this.progress,
    required this.allTiers,
    required this.accentColor,
  });

  final VipMemberModel? member;
  final VipTierModel? nextTier;
  final VipProgressModel? progress;
  final List<VipTierModel> allTiers;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final currentTier = member?.hangVip;
    final currentRankOrder = currentTier?.thuTuCap ?? 1;
    final spendRatio = progress != null
        ? (progress!.spendPercent / 100).clamp(0.0, 1.0)
        : (member != null && nextTier == null ? 1.0 : 0.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildCurrentTierColumn(currentTier)),
              Container(
                width: 1,
                height: 40,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                color: AppColors.border,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Chi tiêu xét hạng', style: AppTypography.caption),
                    const SizedBox(height: 4),
                    Text(
                      formatVnd(member?.tongChiTieuXetHang ?? 0),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyLarge.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: AppSpacing.sm),
          ..._buildProgressSection(spendRatio),
          if (member?.ngayHetHan != null) ...[
            const SizedBox(height: 4),
            Text(
              'Hiệu lực chu kỳ đến ${formatViDate(member!.ngayHetHan!)}',
              style: AppTypography.caption,
            ),
          ],
          if (allTiers.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: AppSpacing.md),
            _VerticalFiveTierStepper(
              tiers: allTiers,
              currentTierId: currentTier?.id,
              currentRankOrder: currentRankOrder,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCurrentTierColumn(VipTierModel? currentTier) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Hạng của quý khách', style: AppTypography.caption),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(
              vipIconForCode(currentTier?.maHang),
              size: 18,
              color: accentColor,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Stayly VIP ${currentTier?.tenHang ?? 'Đồng'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyLarge.copyWith(
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                ),
              ),
            ),
          ],
        ),
        if (member?.isSuspended ?? false) ...[
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: const BoxDecoration(
              color: AppColors.errorTint,
              borderRadius: AppRadius.pillAll,
            ),
            child: Text(
              'Tạm khóa VIP',
              style: AppTypography.caption.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _buildProgressSection(double spendRatio) {
    return [
      if (nextTier != null && progress != null) ...[
        Row(
          children: [
            Expanded(
              child: Text(
                '${progress!.currentOrders}/${progress!.targetOrders} đơn đặt chỗ đã hoàn thành',
                style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              '${progress!.spendPercent}%',
              style: AppTypography.caption.copyWith(
                fontWeight: FontWeight.w700,
                color: accentColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: AppRadius.pillAll,
          child: LinearProgressIndicator(
            value: spendRatio,
            minHeight: 7,
            backgroundColor: accentColor.withValues(alpha: 0.14),
            valueColor: AlwaysStoppedAnimation<Color>(accentColor),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Cần thêm ${formatVnd(progress!.missingSpend)}'
          '${progress!.missingOrders > 0 ? ' và ${progress!.missingOrders} đơn hoàn thành' : ''} '
          'để lên hạng Stayly VIP ${nextTier!.tenHang}.',
          style: AppTypography.caption.copyWith(height: 1.4),
        ),
      ] else if (member != null) ...[
        Text(
          'Đã hoàn thành ${member!.tongDonHoanThanh} đơn đặt chỗ • Đạt hạng cao nhất tại Stayly',
          style: AppTypography.body.copyWith(
            fontWeight: FontWeight.w600,
            color: accentColor,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: AppRadius.pillAll,
          child: LinearProgressIndicator(
            value: 1,
            minHeight: 7,
            backgroundColor: accentColor.withValues(alpha: 0.14),
            valueColor: AlwaysStoppedAnimation<Color>(accentColor),
          ),
        ),
      ] else
        Text(
          'Hoàn thành chuyến lưu trú đầu tiên để tích lũy điểm nâng hạng Stayly VIP.',
          style: AppTypography.caption,
        ),
    ];
  }
}

class _VerticalFiveTierStepper extends StatelessWidget {
  const _VerticalFiveTierStepper({
    required this.tiers,
    required this.currentTierId,
    required this.currentRankOrder,
  });

  final List<VipTierModel> tiers;
  final int? currentTierId;
  final int currentRankOrder;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < tiers.length; i++)
          _TierStepperRow(
            tier: tiers[i],
            isFirst: i == 0,
            isLast: i == tiers.length - 1,
            isCurrent: currentTierId == tiers[i].id,
            isReached: tiers[i].thuTuCap <= currentRankOrder,
          ),
      ],
    );
  }
}

class _TierStepperRow extends StatelessWidget {
  const _TierStepperRow({
    required this.tier,
    required this.isFirst,
    required this.isLast,
    required this.isCurrent,
    required this.isReached,
  });

  final VipTierModel tier;
  final bool isFirst;
  final bool isLast;
  final bool isCurrent;
  final bool isReached;

  @override
  Widget build(BuildContext context) {
    final tierColor = vipThemeColorForCode(tier.maHang);
    final requirement = tier.chiTieuToiThieu <= 0 && tier.soDonToiThieu <= 0
        ? 'Hạng khởi điểm cho mọi thành viên'
        : 'Từ ${formatVnd(tier.chiTieuToiThieu)}'
              '${tier.soDonToiThieu > 0 ? ' • ${tier.soDonToiThieu} đơn hoàn thành' : ''}';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 34,
            child: Column(
              children: [
                SizedBox(
                  height: 6,
                  child: isFirst
                      ? null
                      : VerticalDivider(
                          width: 2,
                          thickness: 2,
                          color: isReached
                              ? tierColor.withValues(alpha: 0.45)
                              : AppColors.border,
                        ),
                ),
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: isReached
                        ? tierColor
                        : tierColor.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                    border: isCurrent
                        ? Border.all(
                            color: tierColor.withValues(alpha: 0.35),
                            width: 3,
                          )
                        : null,
                  ),
                  child: Icon(
                    vipIconForCode(tier.maHang),
                    size: 14,
                    color: isReached ? Colors.white : tierColor,
                  ),
                ),
                Expanded(
                  child: isLast
                      ? const SizedBox.shrink()
                      : VerticalDivider(
                          width: 2,
                          thickness: 2,
                          color: isReached
                              ? tierColor.withValues(alpha: 0.45)
                              : AppColors.border,
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Stayly VIP ${tier.tenHang}',
                              style: AppTypography.body.copyWith(
                                fontWeight: isCurrent
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: isCurrent
                                    ? tierColor
                                    : AppColors.textPrimary,
                              ),
                            ),
                            if (isCurrent)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: tierColor.withValues(alpha: 0.14),
                                  borderRadius: AppRadius.pillAll,
                                ),
                                child: Text(
                                  'Hạng hiện tại',
                                  style: AppTypography.caption.copyWith(
                                    color: tierColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(requirement, style: AppTypography.caption),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: tierColor.withValues(alpha: 0.1),
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: Text(
                      tier.tyLeGiamGia > 0
                          ? '-${tier.tyLeGiamGia.toStringAsFixed(0)}%'
                          : '0%',
                      style: AppTypography.caption.copyWith(
                        color: tierColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VipUpgradeTipBanner extends StatelessWidget {
  const _VipUpgradeTipBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: const BoxDecoration(
                  color: AppColors.error,
                  borderRadius: AppRadius.pillAll,
                ),
                child: Text(
                  'Mới',
                  style: AppTypography.caption.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 10.5,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Hoàn thành chuyến đi để tự động thăng hạng VIP »',
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E3A8A),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Chi tiêu thực trả và số chuyến hoàn thành được hệ thống tự động cộng ngay sau khi trả phòng, kèm Voucher chào mừng mỗi lần bạn đạt hạng mới.',
            style: AppTypography.caption.copyWith(
              color: const Color(0xFF1E40AF),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _WhatIsStaylyVipSection extends StatelessWidget {
  const _WhatIsStaylyVipSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Stayly VIP là gì?',
          style: AppTypography.heading3.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Chương trình khách hàng thân thiết gồm 5 cấp bậc từ Đồng đến Diamond của Stayly. Tích lũy đơn đặt phòng hoàn thành để mở khóa giảm giá trực tiếp cao hơn cùng kho Voucher cộng dồn.',
          style: AppTypography.body.copyWith(
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const _VipPodiumIllustration(),
      ],
    );
  }
}

class _VipPodiumIllustration extends StatelessWidget {
  const _VipPodiumIllustration();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF8F2), Color(0xFFF5F3FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: _PodiumColumn(
              label: 'Đồng / Bạc',
              highlight: 'Đến 3%',
              color: Color(0xFF9A6340),
              icon: Icons.star_rounded,
              podiumHeight: 54,
            ),
          ),
          SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _PodiumColumn(
              label: 'Vàng / Platinum',
              highlight: '5% – 8%',
              color: Color(0xFFB4830C),
              icon: Icons.military_tech_rounded,
              podiumHeight: 68,
            ),
          ),
          SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _PodiumColumn(
              label: 'Diamond',
              highlight: '12% VIP',
              color: Color(0xFF6D28D9),
              icon: Icons.diamond_rounded,
              podiumHeight: 82,
            ),
          ),
        ],
      ),
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  const _PodiumColumn({
    required this.label,
    required this.highlight,
    required this.color,
    required this.icon,
    required this.podiumHeight,
  });

  final String label;
  final String highlight;
  final Color color;
  final IconData icon;
  final double podiumHeight;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.16),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          constraints: BoxConstraints(minHeight: podiumHeight),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            border: Border.all(color: color.withValues(alpha: 0.28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                highlight,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  fontSize: 10.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InteractiveTierBenefitsMatrix extends StatelessWidget {
  const _InteractiveTierBenefitsMatrix({
    required this.tiers,
    required this.selectedTier,
    required this.currentTierId,
    required this.onSelectTier,
  });

  final List<VipTierModel> tiers;
  final VipTierModel selectedTier;
  final int? currentTierId;
  final ValueChanged<VipTierModel> onSelectTier;

  List<String> _buildBenefits(VipTierModel tier) {
    final result = <String>[];
    if (tier.tyLeGiamGia > 0) {
      final capText = tier.giamToiDaMoiDon != null && tier.giamToiDaMoiDon! > 0
          ? ' (tối đa ${formatVnd(tier.giamToiDaMoiDon!)}/đơn)'
          : '';
      result.add(
        'Giảm trực tiếp ${tier.tyLeGiamGia.toStringAsFixed(0)}% tiền phòng$capText',
      );
    } else {
      result.add('Tích lũy chi tiêu & số đơn hoàn thành để nâng hạng tự động');
    }

    for (final raw in tier.quyenLoiList) {
      final cleaned = raw.trim();
      if (cleaned.isNotEmpty && !result.contains(cleaned)) {
        result.add(cleaned);
      }
    }

    const stackingRule =
        'Cộng dồn ưu đãi VIP cùng Voucher hợp lệ khi thanh toán';
    if (!result.contains(stackingRule)) {
      result.add(stackingRule);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final selectedColor = vipThemeColorForCode(selectedTier.maHang);
    final benefits = _buildBenefits(selectedTier);
    final requirement =
        selectedTier.chiTieuToiThieu <= 0 && selectedTier.soDonToiThieu <= 0
        ? 'Áp dụng ngay khi đăng ký tài khoản Stayly'
        : 'Yêu cầu: Từ ${formatVnd(selectedTier.chiTieuToiThieu)}'
              '${selectedTier.soDonToiThieu > 0 ? ' & ${selectedTier.soDonToiThieu} đơn hoàn thành' : ''}';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 118,
              decoration: const BoxDecoration(
                color: AppColors.surfaceSubtle,
                border: Border(right: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < tiers.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, color: AppColors.border),
                    _TierSelectorCell(
                      tier: tiers[i],
                      isSelected: tiers[i].id == selectedTier.id,
                      isCurrent: tiers[i].id == currentTierId,
                      onTap: () => onSelectTier(tiers[i]),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Stayly VIP ${selectedTier.tenHang}',
                          style: AppTypography.bodyLarge.copyWith(
                            fontWeight: FontWeight.w700,
                            color: selectedColor,
                          ),
                        ),
                        if (selectedTier.tyLeGiamGia > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: selectedColor.withValues(alpha: 0.14),
                              borderRadius: AppRadius.pillAll,
                            ),
                            child: Text(
                              '-${selectedTier.tyLeGiamGia.toStringAsFixed(0)}%',
                              style: AppTypography.caption.copyWith(
                                color: selectedColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      requirement,
                      style: AppTypography.caption.copyWith(height: 1.4),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: AppSpacing.sm),
                    for (final benefit in benefits)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: AppColors.success,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                benefit,
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textPrimary,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TierSelectorCell extends StatelessWidget {
  const _TierSelectorCell({
    required this.tier,
    required this.isSelected,
    required this.isCurrent,
    required this.onTap,
  });

  final VipTierModel tier;
  final bool isSelected;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tierColor = vipThemeColorForCode(tier.maHang);
    return Material(
      color: isSelected ? AppColors.surface : Colors.transparent,
      child: InkWell(
        key: Key('vip_matrix_tab_${tier.maHang.toUpperCase()}'),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: isSelected ? tierColor : Colors.transparent,
                width: 3.5,
              ),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: tierColor.withValues(alpha: isSelected ? 1 : 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  vipIconForCode(tier.maHang),
                  size: 12,
                  color: isSelected ? Colors.white : tierColor,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tier.tenHang,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        fontSize: 12.5,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                    if (isCurrent)
                      Text(
                        'Hiện tại',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          fontSize: 10,
                          color: tierColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TierRenewalNote extends StatelessWidget {
  const _TierRenewalNote({required this.tier});

  final VipTierModel tier;

  @override
  Widget build(BuildContext context) {
    final months = tier.thoiHanThang ?? 12;
    final hasMaintain = tier.chiTieuDuyTri > 0 || tier.soDonDuyTri > 0;
    final maintainText = hasMaintain
        ? ' Điều kiện duy trì chu kỳ: ${formatVnd(tier.chiTieuDuyTri)} và ${tier.soDonDuyTri} đơn hoàn thành.'
        : ' Hạng khởi điểm không yêu cầu chi tiêu duy trì.';
    return Text(
      'Hạng Stayly VIP ${tier.tenHang} có hiệu lực trong $months tháng.$maintainText',
      style: AppTypography.caption.copyWith(height: 1.45),
    );
  }
}

class _VipProgramNotesAccordion extends StatelessWidget {
  const _VipProgramNotesAccordion();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 2,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          title: Text(
            'Lưu ý về Chương trình Stayly VIP',
            style: AppTypography.body.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          children: [
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '• Chi tiêu xét hạng và số đơn đặt chỗ chỉ được cộng tự động sau khi chuyến đi hoàn thành trả phòng.\n'
              '• Ưu đãi giảm giá VIP được trừ trực tiếp vào tiền phòng trước, sau đó có thể cộng dồn thêm Voucher hợp lệ.\n'
              '• Khi kết thúc chu kỳ hiệu lực mà chưa đủ điều kiện duy trì, hệ thống hạ tối đa 1 bậc hạng (không thấp hơn hạng Đồng).\n'
              '• Voucher chào mừng thăng hạng sẽ tự động xuất hiện trong Ví Voucher ngay khi bạn đạt cấp mới.',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
                height: 1.55,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VipBottomCtaBar extends StatelessWidget {
  const _VipBottomCtaBar({required this.onFindDealsTap});

  final VoidCallback onFindDealsTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: AppShadows.stickyBar,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: SizedBox(
                width: double.infinity,
                height: AppSizes.buttonHeight,
                child: FilledButton(
                  onPressed: onFindDealsTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Tìm ưu đãi'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.item});
  final VipHistoryModel item;

  @override
  Widget build(BuildContext context) {
    final transition = item.oldTierName != null && item.newTierName != null
        ? '${item.oldTierName} → ${item.newTierName}'
        : (item.newTierName ?? item.changeTypeLabel);
    return ListTile(
      dense: true,
      leading: const Icon(Icons.history_rounded, color: AppColors.primary),
      title: Text(
        '${item.changeTypeLabel}: $transition',
        style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${item.lyDo ?? ''}\n${formatViDateTime(item.createdAt)}'.trim(),
        style: AppTypography.caption,
      ),
    );
  }
}
