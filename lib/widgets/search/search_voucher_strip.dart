import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/voucher/voucher_model.dart';
import 'package:app_stayly/providers/voucher/voucher_provider.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_status_badge.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

List<VoucherModel> filterVouchersForSearch(
  List<VoucherModel> vouchers, {
  int? viTriId,
  required DateTime now,
}) {
  final visible = vouchers.where((v) {
    if (!v.isActive || !v.ngayKetThuc.isAfter(now)) return false;
    final isOtherLocation =
        viTriId != null &&
        v.phamViApDung.toUpperCase() == 'LOCATION' &&
        v.viTriId != viTriId;
    return !isOtherLocation;
  }).toList();
  if (viTriId == null) return visible;
  return [
    ...visible.where((v) => v.viTriId == viTriId),
    ...visible.where((v) => v.viTriId != viTriId),
  ];
}

class SearchVoucherStrip extends StatefulWidget {
  const SearchVoucherStrip({super.key, this.selectedViTriId});

  final int? selectedViTriId;

  @override
  State<SearchVoucherStrip> createState() => _SearchVoucherStripState();
}

class _SearchVoucherStripState extends State<SearchVoucherStrip> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<VoucherProvider?>(
        context,
        listen: false,
      )?.loadGuestVouchers();
    });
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

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<VoucherProvider?>(context);
    if (provider == null) return const SizedBox.shrink();

    final vouchers = filterVouchersForSearch(
      provider.publicVouchers,
      viTriId: widget.selectedViTriId,
      now: DateTime.now(),
    );
    final isLoading = provider.isLoadingGuest && vouchers.isEmpty;
    if (!isLoading && vouchers.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Ưu đãi dành cho bạn', style: AppTypography.heading3),
            ),
            TextButton(
              onPressed: () => context.push('/home/vouchers'),
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
              child: const Text('Xem ví voucher'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          height: 152,
          child: isLoading
              ? ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: 2,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (_, _) => Container(
                    width: 260,
                    decoration: const BoxDecoration(
                      color: AppColors.background,
                      borderRadius: AppRadius.lgAll,
                    ),
                  ),
                )
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: vouchers.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (_, index) => _SearchVoucherCard(
                    key: ValueKey('search_voucher_${vouchers[index].id}'),
                    voucher: vouchers[index],
                    isMutating: provider.isMutating,
                    onClaim: () => _claim(vouchers[index]),
                  ),
                ),
        ),
      ],
    );
  }
}

class _SearchVoucherCard extends StatelessWidget {
  const _SearchVoucherCard({
    super.key,
    required this.voucher,
    required this.isMutating,
    required this.onClaim,
  });

  final VoucherModel voucher;
  final bool isMutating;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final minOrder = voucher.donToiThieu > 0
        ? 'Đơn từ ${formatVnd(voucher.donToiThieu)}'
        : 'Không yêu cầu đơn tối thiểu';

    return Container(
      width: 260,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: AppRadius.mdAll,
            ),
            child: const Icon(
              Icons.card_giftcard_rounded,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  voucher.discountHeadline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  voucher.tenVoucher,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$minOrder · HSD ${formatViDate(voucher.ngayKetThuc)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption,
                ),
                const Spacer(),
                if (voucher.daLuu)
                  StaylyStatusBadge.success('Đã lưu')
                else if (!voucher.duDieuKienVip)
                  StaylyStatusBadge.warning('Chưa đủ hạng VIP')
                else
                  TextButton(
                    onPressed: isMutating || !voucher.coTheLuu ? null : onClaim,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Lưu mã'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
