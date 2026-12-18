import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/screens/admin/admin_vip_screen.dart';
import 'package:app_stayly/screens/admin/admin_vouchers_screen.dart';
import 'package:app_stayly/widgets/admin/admin_common_widgets.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_segmented_tabs.dart';
import 'package:flutter/material.dart';

class AdminPromotionsScreen extends StatefulWidget {
  const AdminPromotionsScreen({super.key, this.initialTab});

  final String? initialTab;

  @override
  State<AdminPromotionsScreen> createState() => _AdminPromotionsScreenState();
}

class _AdminPromotionsScreenState extends State<AdminPromotionsScreen> {
  late int _segmentIndex;

  int _resolveSegment(String? tab) {
    final normalized = (tab ?? '').trim().toLowerCase();
    if (normalized == 'vouchers' || normalized == 'voucher') return 1;
    return 0;
  }

  @override
  void initState() {
    super.initState();
    _segmentIndex = _resolveSegment(widget.initialTab);
  }

  @override
  void didUpdateWidget(covariant AdminPromotionsScreen oldWidget) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceSubtle,
      appBar: const StaylyAppBar(
        title: 'Ưu đãi & Hạng VIP',
        automaticallyImplyLeading: false,
        showBottomBorder: false,
      ),
      body: AdminResponsiveContainer(
        child: Column(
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
                labels: const ['Hạng VIP (5 cấp)', 'Quản lý Voucher'],
                selectedIndex: _segmentIndex,
                onChanged: (next) => setState(() => _segmentIndex = next),
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: _segmentIndex == 0
                  ? const AdminVipScreen(embedded: true)
                  : const AdminVouchersScreen(embedded: true),
            ),
          ],
        ),
      ),
    );
  }
}
