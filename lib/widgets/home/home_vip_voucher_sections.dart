import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/vip/vip_model.dart';
import 'package:app_stayly/models/voucher/voucher_model.dart';
import 'package:app_stayly/screens/vip/vip_membership_screen.dart';
import 'package:app_stayly/widgets/home/home_header.dart';
import 'package:flutter/material.dart';

String _formatPercent(double rate) {
  return rate == rate.roundToDouble()
      ? '${rate.round()}%'
      : '${rate.toStringAsFixed(1)}%';
}

String _formatShortDate(DateTime date) {
  final dd = date.day.toString().padLeft(2, '0');
  final mm = date.month.toString().padLeft(2, '0');
  return '$dd/$mm/${date.year}';
}

class HomeVipShowcaseSection extends StatelessWidget {
  const HomeVipShowcaseSection({
    super.key,
    required this.overview,
    required this.tiers,
    required this.isLoading,
    required this.onOpenVipDetail,
  });

  final MyVipOverviewModel? overview;
  final List<VipTierModel> tiers;
  final bool isLoading;
  final VoidCallback onOpenVipDetail;

  @override
  Widget build(BuildContext context) {
    final sortedTiers = List<VipTierModel>.of(
      tiers.where((tier) => tier.isActive),
    )..sort((a, b) => a.thuTuCap.compareTo(b.thuTuCap));

    final currentTier = overview?.member?.hangVip;
    final maxDiscount = sortedTiers.fold<double>(
      0,
      (best, tier) => tier.tyLeGiamGia > best ? tier.tyLeGiamGia : best,
    );
    final textScale = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 1.35);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: HomeSectionHeader(
            title: 'Hạng thành viên VIP',
            trailing: TextButton(
              onPressed: onOpenVipDetail,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: AppColors.primary,
              ),
              child: const Text('Xem chi tiết'),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: _HomeVipBannerCard(
            overview: overview,
            maxDiscount: maxDiscount,
            onTap: onOpenVipDetail,
          ),
        ),
        if (isLoading && sortedTiers.isEmpty) ...[
          const SizedBox(height: AppSpacing.sm + 2),
          SizedBox(
            height: 152,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 3,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (_, _) => Container(
                width: 168,
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: AppRadius.lgAll,
                  border: Border.all(color: AppColors.border),
                ),
              ),
            ),
          ),
        ] else if (sortedTiers.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm + 4),
          SizedBox(
            height: 156 * textScale,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              scrollDirection: Axis.horizontal,
              itemCount: sortedTiers.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: AppSpacing.sm + 2),
              itemBuilder: (context, index) {
                final tier = sortedTiers[index];
                final isCurrent =
                    currentTier != null && currentTier.id == tier.id;
                return _HomeVipTierCard(
                  key: ValueKey('home_vip_tier_${tier.id}'),
                  tier: tier,
                  isCurrent: isCurrent,
                  onTap: onOpenVipDetail,
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _HomeVipBannerCard extends StatelessWidget {
  const _HomeVipBannerCard({
    required this.overview,
    required this.maxDiscount,
    required this.onTap,
  });

  final MyVipOverviewModel? overview;
  final double maxDiscount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final member = overview?.member;
    final currentTier = member?.hangVip;
    final accent = currentTier != null
        ? vipThemeColorForCode(currentTier.maHang)
        : AppColors.primary;

    final gradientColors = currentTier != null
        ? <Color>[
            Color.lerp(accent, const Color(0xFF14121F), 0.36)!,
            Color.lerp(accent, const Color(0xFF0E172A), 0.62)!,
          ]
        : const <Color>[Color(0xFF23132B), Color(0xFF5A0E38)];
    return Semantics(
      button: true,
      label: currentTier != null
          ? 'Hạng VIP hiện tại ${currentTier.tenHang}, xem chi tiết ưu đãi'
          : 'Khám phá chương trình Stayly VIP',
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.lgAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.lgAll,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: AppRadius.lgAll,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors,
              ),
              boxShadow: AppShadows.card,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTierPill(currentTier),
                const SizedBox(height: 10),
                ..._buildMemberMessage(currentTier),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTierPill(VipTierModel? currentTier) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: AppRadius.pillAll,
              border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  currentTier != null
                      ? vipIconForCode(currentTier.maHang)
                      : Icons.workspace_premium_rounded,
                  size: 14,
                  color: Colors.white,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    currentTier != null
                        ? 'Stayly VIP · Hạng ${currentTier.tenHang}'
                        : 'Chương trình Stayly VIP',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 22),
      ],
    );
  }

  List<Widget> _buildMemberMessage(VipTierModel? currentTier) {
    final nextTier = overview?.nextTier;
    final progress = overview?.progress;

    final maxDiscountLabel = maxDiscount > 0
        ? _formatPercent(maxDiscount)
        : '12%';

    return [
      if (currentTier != null) ...[
        Text(
          currentTier.tyLeGiamGia > 0
              ? 'Ưu đãi giảm ${_formatPercent(currentTier.tyLeGiamGia)} trực tiếp mỗi đơn đặt phòng'
              : 'Tích lũy đặt phòng để mở khóa giảm giá đến $maxDiscountLabel',
          style: AppTypography.bodyLarge.copyWith(
            fontSize: 15.5,
            height: 1.3,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        if (nextTier != null && progress != null) ...[
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: AppRadius.pillAll,
            child: LinearProgressIndicator(
              value: (progress.spendPercent / 100).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.22),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            progress.missingSpend > 0 || progress.missingOrders > 0
                ? 'Lên hạng ${nextTier.tenHang} (${_formatPercent(nextTier.tyLeGiamGia)}): còn ${formatVnd(progress.missingSpend)} · ${progress.missingOrders} đơn'
                : 'Bạn đã đạt tiêu chuẩn lên hạng ${nextTier.tenHang}!',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ] else ...[
          const SizedBox(height: 4),
          Text(
            'Bạn đang tận hưởng đặc quyền thành viên cao cấp nhất trên Stayly.',
            style: AppTypography.caption.copyWith(
              fontSize: 12.5,
              color: Colors.white.withValues(alpha: 0.88),
            ),
          ),
        ],
      ] else ...[
        Text(
          'Đặt phòng tích lũy — giảm trực tiếp đến $maxDiscountLabel mỗi chuyến đi',
          style: AppTypography.bodyLarge.copyWith(
            fontSize: 15.5,
            height: 1.3,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Tự động nâng hạng theo tổng chi tiêu và số đơn hoàn thành, dùng chung được với nhiều voucher ưu đãi.',
          style: AppTypography.caption.copyWith(
            fontSize: 12.5,
            height: 1.35,
            color: Colors.white.withValues(alpha: 0.88),
          ),
        ),
      ],
    ];
  }
}

class _HomeVipTierCard extends StatelessWidget {
  const _HomeVipTierCard({
    super.key,
    required this.tier,
    required this.isCurrent,
    required this.onTap,
  });

  final VipTierModel tier;
  final bool isCurrent;
  final VoidCallback onTap;

  String get _thresholdText {
    if (tier.chiTieuToiThieu <= 0 && tier.soDonToiThieu <= 0) {
      return 'Mặc định khi tạo tài khoản';
    }
    final parts = <String>[
      if (tier.chiTieuToiThieu > 0)
        'Từ ${formatCompactVnd(tier.chiTieuToiThieu)}',
      if (tier.soDonToiThieu > 0) '${tier.soDonToiThieu} đơn',
    ];
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final accent = vipThemeColorForCode(tier.maHang);
    final discountHeadline = tier.tyLeGiamGia > 0
        ? 'Giảm ${_formatPercent(tier.tyLeGiamGia)}'
        : 'Tích lũy khởi đầu';
    final capLine = tier.giamToiDaMoiDon != null && tier.giamToiDaMoiDon! > 0
        ? 'Tối đa ${formatCompactVnd(tier.giamToiDaMoiDon!)}/đơn'
        : (tier.quyenLoiList.isNotEmpty
              ? tier.quyenLoiList.first
              : (tier.moTa ?? 'Ưu đãi thành viên Stayly'));

    return Semantics(
      button: true,
      label: 'Hạng VIP ${tier.tenHang}, $discountHeadline',
      child: Material(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.lgAll,
          child: Container(
            width: 172,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: AppRadius.lgAll,
              border: Border.all(
                color: isCurrent ? accent : AppColors.border,
                width: isCurrent ? 1.6 : 1,
              ),
              boxShadow: AppShadows.card,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        vipIconForCode(tier.maHang),
                        size: 16,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tier.tenHang,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (isCurrent)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.14),
                          borderRadius: AppRadius.pillAll,
                        ),
                        child: Text(
                          'Hiện tại',
                          style: AppTypography.caption.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      discountHeadline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyLarge.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      capLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: AppRadius.smAll,
                  ),
                  child: Text(
                    _thresholdText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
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

class HomeVoucherShowcaseSection extends StatelessWidget {
  const HomeVoucherShowcaseSection({
    super.key,
    required this.vouchers,
    required this.walletAvailableCount,
    required this.isLoading,
    required this.isMutating,
    required this.onClaimVoucher,
    required this.onOpenVoucherHub,
  });

  final List<VoucherModel> vouchers;
  final int walletAvailableCount;
  final bool isLoading;
  final bool isMutating;
  final Future<void> Function(VoucherModel voucher) onClaimVoucher;
  final VoidCallback onOpenVoucherHub;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final activeVouchers = vouchers
        .where((v) => v.isActive && v.ngayKetThuc.isAfter(now))
        .toList(growable: false);
    final textScale = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 1.35);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: HomeSectionHeader(
            title: 'Voucher ưu đãi Stayly',
            trailing: TextButton(
              onPressed: onOpenVoucherHub,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: AppColors.primary,
              ),
              child: const Text('Xem ví voucher'),
            ),
          ),
        ),
        if (walletAvailableCount > 0) _buildWalletChip(),
        const SizedBox(height: AppSpacing.xs + 2),
        if (isLoading && activeVouchers.isEmpty)
          SizedBox(
            height: 162,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 2,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: AppSpacing.sm + 2),
              itemBuilder: (_, _) => Container(
                width: 264,
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: AppRadius.lgAll,
                  border: Border.all(color: AppColors.border),
                ),
              ),
            ),
          )
        else if (activeVouchers.isEmpty)
          _buildEmptyState()
        else
          SizedBox(
            height: 196 * textScale,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              scrollDirection: Axis.horizontal,
              itemCount: activeVouchers.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: AppSpacing.sm + 4),
              itemBuilder: (context, index) {
                final voucher = activeVouchers[index];
                return _HomeVoucherCard(
                  key: ValueKey('home_voucher_${voucher.id}'),
                  voucher: voucher,
                  isMutating: isMutating,
                  onClaim: () => onClaimVoucher(voucher),
                  onOpenWallet: onOpenVoucherHub,
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildWalletChip() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        2,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: InkWell(
        onTap: onOpenVoucherHub,
        borderRadius: AppRadius.pillAll,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.successTint,
            borderRadius: AppRadius.pillAll,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.wallet_giftcard_rounded,
                size: 14,
                color: AppColors.success,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Bạn đang có $walletAvailableCount voucher khả dụng trong ví',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.success,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.primaryTint,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: AppColors.primarySoft),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.mdAll,
              ),
              child: const Icon(
                Icons.local_offer_rounded,
                color: AppColors.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kho mã giảm giá Stayly',
                    style: AppTypography.body.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Mở ví voucher để săn ưu đãi mới nhất và áp dụng khi thanh toán.',
                    style: AppTypography.caption.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: onOpenVoucherHub,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                minimumSize: const Size(0, 36),
              ),
              child: const Text('Mở ví'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeVoucherCard extends StatelessWidget {
  const _HomeVoucherCard({
    super.key,
    required this.voucher,
    required this.isMutating,
    required this.onClaim,
    required this.onOpenWallet,
  });

  final VoucherModel voucher;
  final bool isMutating;
  final VoidCallback onClaim;
  final VoidCallback onOpenWallet;

  @override
  Widget build(BuildContext context) {
    final minOrderLabel = voucher.donToiThieu > 0
        ? 'Đơn từ ${formatCompactVnd(voucher.donToiThieu)}'
        : 'Áp dụng mọi đơn';
    final expiryLabel = 'HSD ${_formatShortDate(voucher.ngayKetThuc)}';

    return Container(
      width: 268,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.primarySoft),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeaderRow(),
              const SizedBox(height: 8),
              Text(
                voucher.discountHeadline,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyLarge.copyWith(
                  fontSize: 15,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                voucher.tenVoucher,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Divider(height: 12, color: AppColors.border),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          minOrderLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          expiryLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ..._buildClaimAction(),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderRow() {
    final vipTag = voucher.hangVipToiThieuTen != null
        ? 'Từ hạng ${voucher.hangVipToiThieuTen}'
        : (voucher.choPhepDungChungVip ? 'Cộng dồn VIP' : null);

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
          decoration: BoxDecoration(
            color: AppColors.primaryTint,
            borderRadius: AppRadius.smAll,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.confirmation_number_outlined,
                size: 13,
                color: AppColors.primary,
              ),
              const SizedBox(width: 4),
              Text(
                voucher.maVoucher,
                style: AppTypography.caption.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        if (vipTag != null)
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: AppRadius.pillAll,
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  vipTag,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _buildClaimAction() {
    return [
      if (voucher.daLuu)
        OutlinedButton.icon(
          onPressed: onOpenWallet,
          icon: const Icon(Icons.check_rounded, size: 15),
          label: const Text('Đã lưu'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.success,
            side: const BorderSide(color: AppColors.success),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            minimumSize: const Size(0, 34),
            textStyle: AppTypography.caption.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        )
      else if (!voucher.duDieuKienVip)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surfaceSubtle,
            borderRadius: AppRadius.smAll,
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            'Chưa đủ VIP',
            style: AppTypography.caption.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        )
      else
        FilledButton(
          onPressed: isMutating ? null : onClaim,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.surface,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minimumSize: const Size(0, 34),
            textStyle: AppTypography.caption.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          child: const Text('Lưu mã'),
        ),
    ];
  }
}
