import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/voucher/voucher_model.dart';
import 'package:app_stayly/providers/voucher/voucher_provider.dart';
import 'package:app_stayly/screens/vip/vip_membership_screen.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_segmented_tabs.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/common/stayly_status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class VoucherHubScreen extends StatefulWidget {
  const VoucherHubScreen({
    super.key,
    this.initialTab,
    this.embeddedInShell = false,
  });

  final String? initialTab;

  final bool embeddedInShell;

  @override
  State<VoucherHubScreen> createState() => _VoucherHubScreenState();
}

class _VoucherHubScreenState extends State<VoucherHubScreen> {
  late int _segmentIndex;
  String _walletFilter = 'AVAILABLE';

  int _resolveSegment(String? tab) {
    final normalized = (tab ?? '').trim().toLowerCase();
    if (normalized == 'wallet' || normalized == 'my') return 1;
    if (normalized == 'vip') return 2;
    return 0;
  }

  @override
  void initState() {
    super.initState();
    _segmentIndex = _resolveSegment(widget.initialTab);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<VoucherProvider?>(
        context,
        listen: false,
      )?.loadGuestVouchers(forceRefresh: true);
    });
  }

  @override
  void didUpdateWidget(covariant VoucherHubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab &&
        widget.initialTab != null &&
        widget.initialTab!.isNotEmpty) {
      final next = _resolveSegment(widget.initialTab);
      if (next != _segmentIndex) {
        setState(() => _segmentIndex = next);
      }
    }
  }

  Future<void> _claim(VoucherModel voucher) async {
    final provider = context.read<VoucherProvider>();
    final res = await provider.claimVoucher(voucherId: voucher.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showStaylySnackBar(
      res.message,
      type: res.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  void _copyCode(String code) {
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showStaylySnackBar(
      'Đã sao chép mã $code',
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VoucherProvider>();

    return Scaffold(
      backgroundColor: AppColors.surfaceSubtle,
      appBar: StaylyAppBar(
        title: 'Voucher & Ưu đãi',
        automaticallyImplyLeading: !widget.embeddedInShell,
        showBottomBorder: false,
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: StaylySegmentedTabs(
              labels: [
                'Săn mã (${provider.publicVouchers.length})',
                'Ví (${provider.availableWalletVouchers.length})',
                'Hạng VIP',
              ],
              selectedIndex: _segmentIndex,
              onChanged: (index) => setState(() => _segmentIndex = index),
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: _segmentIndex == 2
                ? const VipMembershipScreen(embedded: true)
                : provider.isLoadingGuest &&
                      provider.publicVouchers.isEmpty &&
                      provider.myWallet.isEmpty
                ? const StaylyLoadingView(
                    message: 'Đang tải danh sách mã giảm giá...',
                  )
                : _segmentIndex == 0
                ? _buildPublicTab(provider)
                : _buildWalletTab(provider),
          ),
        ],
      ),
    );
  }

  Widget _buildPublicTab(VoucherProvider provider) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => provider.loadGuestVouchers(forceRefresh: true),
      child: provider.publicVouchers.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              children: const [
                StaylyEmptyView(
                  icon: Icons.confirmation_number_outlined,
                  title: 'Chưa có ưu đãi công khai',
                  description:
                      'Các chương trình mã giảm giá mới sẽ hiển thị tại đây.',
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: provider.publicVouchers.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (_, index) {
                final v = provider.publicVouchers[index];
                return _PublicVoucherCard(
                  voucher: v,
                  isMutating: provider.isMutating,
                  onClaim: () => _claim(v),
                  onCopy: () => _copyCode(v.maVoucher),
                );
              },
            ),
    );
  }

  Widget _buildWalletTab(VoucherProvider provider) {
    final filtered = provider.myWallet.where((item) {
      if (_walletFilter == 'AVAILABLE') return item.isAvailable;
      if (_walletFilter == 'USED') return item.isUsed || item.isReserved;
      return !item.isAvailable && !item.isUsed && !item.isReserved;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Row(
            children: [
              for (final entry in const [
                ('AVAILABLE', 'Khả dụng'),
                ('USED', 'Đã dùng'),
                ('EXPIRED', 'Hết hạn / Thu hồi'),
              ]) ...[
                ChoiceChip(
                  label: Text(entry.$2),
                  selected: _walletFilter == entry.$1,
                  onSelected: (_) => setState(() => _walletFilter = entry.$1),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => provider.loadGuestVouchers(forceRefresh: true),
            child: filtered.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    children: const [
                      StaylyEmptyView(
                        icon: Icons.wallet_giftcard_outlined,
                        title: 'Chưa có voucher ở mục này',
                        description:
                            'Lưu mã ở tab Săn ưu đãi hoặc thăng hạng VIP để nhận quà.',
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (_, index) {
                      final uv = filtered[index];
                      return _WalletVoucherCard(
                        item: uv,
                        onCopy: uv.voucher != null
                            ? () => _copyCode(uv.voucher!.maVoucher)
                            : null,
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _PublicVoucherCard extends StatelessWidget {
  const _PublicVoucherCard({
    required this.voucher,
    required this.isMutating,
    required this.onClaim,
    required this.onCopy,
  });

  final VoucherModel voucher;
  final bool isMutating;
  final VoidCallback onClaim;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: AppRadius.smAll,
                ),
                child: Text(
                  voucher.maVoucher,
                  style: AppTypography.body.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (voucher.hangVipToiThieuTen != null)
                StaylyStatusBadge.warning(
                  'Từ hạng ${voucher.hangVipToiThieuTen}',
                ),
              const Spacer(),
              IconButton(
                tooltip: 'Sao chép mã',
                icon: const Icon(Icons.copy_rounded, size: 18),
                onPressed: onCopy,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            voucher.discountHeadline,
            style: AppTypography.bodyLarge.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(voucher.tenVoucher, style: AppTypography.body),
          if (voucher.moTa != null) ...[
            const SizedBox(height: 4),
            Text(voucher.moTa!, style: AppTypography.caption),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Đơn tối thiểu ${formatVnd(voucher.donToiThieu)} • HSD: ${formatViDate(voucher.ngayKetThuc)}',
                  style: AppTypography.caption,
                ),
              ),
              const SizedBox(width: 8),
              if (voucher.daLuu)
                StaylyStatusBadge.success('Đã lưu')
              else if (!voucher.duDieuKienVip)
                StaylyStatusBadge.neutral('Chưa đủ hạng VIP')
              else
                FilledButton(
                  onPressed: isMutating || !voucher.coTheLuu ? null : onClaim,
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('Lưu mã'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WalletVoucherCard extends StatelessWidget {
  const _WalletVoucherCard({required this.item, this.onCopy});
  final UserVoucherModel item;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    final v = item.voucher;
    final badge = item.isAvailable
        ? StaylyStatusBadge.success(item.statusLabel)
        : (item.isUsed
              ? StaylyStatusBadge.neutral(item.statusLabel)
              : StaylyStatusBadge.warning(item.statusLabel));
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                v?.maVoucher ?? 'Voucher #${item.voucherId}',
                style: AppTypography.bodyLarge.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              badge,
              const Spacer(),
              if (item.isAvailable && onCopy != null)
                TextButton.icon(
                  onPressed: onCopy,
                  icon: const Icon(Icons.copy_rounded, size: 15),
                  label: const Text('Chép mã'),
                ),
            ],
          ),
          if (v != null) ...[
            Text(
              '${v.discountHeadline} — ${v.tenVoucher}',
              style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
          ],
          Text(
            '${item.sourceLabel} • Hết hạn: ${formatViDate(item.ngayHetHan)}',
            style: AppTypography.caption,
          ),
          if (item.datPhongId != null && item.soTienGiamThucTe > 0) ...[
            const SizedBox(height: 4),
            Text(
              'Áp dụng cho đơn #${item.datPhongId} (-${formatVnd(item.soTienGiamThucTe)})',
              style: AppTypography.caption.copyWith(color: AppColors.success),
            ),
          ],
        ],
      ),
    );
  }
}
