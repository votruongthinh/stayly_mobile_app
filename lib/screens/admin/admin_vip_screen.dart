import 'dart:async';

import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/vip/vip_model.dart';
import 'package:app_stayly/providers/vip/vip_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_search_bar.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/common/stayly_status_badge.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// Khớp ràng buộc `UpdateVipTierDto` ở backend.
String? _validateTierName(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return 'Không được để trống.';
  if (text.length > 100) return 'Tối đa 100 ký tự.';
  return null;
}

String? _validateNonNegative(String? value) {
  final number = double.tryParse((value ?? '').trim());
  return number == null || number < 0 ? 'Nhập số không âm.' : null;
}

String? _validateNonNegativeInt(String? value) {
  final number = int.tryParse((value ?? '').trim());
  return number == null || number < 0 ? 'Nhập số nguyên không âm.' : null;
}

String? _validatePercent(String? value) {
  final number = double.tryParse((value ?? '').trim());
  return number == null || number < 0 || number > 100
      ? 'Nhập từ 0 đến 100.'
      : null;
}

class AdminVipScreen extends StatefulWidget {
  const AdminVipScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<AdminVipScreen> createState() => _AdminVipScreenState();
}

class _AdminVipScreenState extends State<AdminVipScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<VipProvider?>(context, listen: false)?.loadAdminData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showEditTierDialog(VipTierModel tier) async {
    final nameCtrl = TextEditingController(text: tier.tenHang);
    final spendCtrl = TextEditingController(
      text: tier.chiTieuToiThieu.round().toString(),
    );
    final ordersCtrl = TextEditingController(
      text: tier.soDonToiThieu.toString(),
    );
    final keepSpendCtrl = TextEditingController(
      text: tier.chiTieuDuyTri.round().toString(),
    );
    final rateCtrl = TextEditingController(text: tier.tyLeGiamGia.toString());
    final capCtrl = TextEditingController(
      text: tier.giamToiDaMoiDon != null
          ? tier.giamToiDaMoiDon!.round().toString()
          : '',
    );
    final benefitsCtrl = TextEditingController(text: tier.quyenLoiMoTa ?? '');
    String status = tier.trangThai;
    final formKey = GlobalKey<FormState>();
    Animation<double>? dialogAnimation;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Builder(
            builder: (routeContext) {
              dialogAnimation ??= ModalRoute.of(routeContext)?.animation;
              return Text('Sửa hạng ${tier.tenHang} (${tier.maHang})');
            },
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tên hiển thị',
                    ),
                    validator: _validateTierName,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: spendCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Chi tiêu đạt hạng (VND)',
                    ),
                    validator: _validateNonNegative,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: ordersCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Số đơn hoàn thành tối thiểu',
                    ),
                    validator: _validateNonNegativeInt,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: keepSpendCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Chi tiêu duy trì chu kỳ (VND)',
                    ),
                    validator: _validateNonNegative,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: rateCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: '% giảm giá VIP',
                    ),
                    validator: _validatePercent,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: capCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText:
                          'Trần giảm tối đa/đơn (để trống = không giới hạn)',
                    ),
                    validator: (v) => (v ?? '').trim().isEmpty
                        ? null
                        : _validateNonNegative(v),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: benefitsCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Quyền lợi (mỗi dòng 1 mục)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: const InputDecoration(labelText: 'Trạng thái'),
                    items: const [
                      DropdownMenuItem(
                        value: 'ACTIVE',
                        child: Text('Hoạt động'),
                      ),
                      DropdownMenuItem(
                        value: 'INACTIVE',
                        child: Text('Tạm ngừng'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => status = v);
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() != true) return;
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Lưu thay đổi'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      // Các ô đã qua validator nên parse chắc chắn thành công.
      final capText = capCtrl.text.trim();
      final res = await context.read<VipProvider>().updateAdminTier(tier.id, {
        'ten_hang': nameCtrl.text.trim(),
        'chi_tieu_toi_thieu': double.parse(spendCtrl.text.trim()),
        'so_don_toi_thieu': int.parse(ordersCtrl.text.trim()),
        'chi_tieu_duy_tri': double.parse(keepSpendCtrl.text.trim()),
        'ty_le_giam_gia': double.parse(rateCtrl.text.trim()),
        'giam_toi_da_moi_don': capText.isEmpty ? null : double.parse(capText),
        'quyen_loi_mo_ta': benefitsCtrl.text.trim(),
        'trang_thai': status,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showStaylySnackBar(
        res.message,
        type: res.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
      );
    }

    // Hộp thoại còn dùng controller trong lúc chạy hiệu ứng đóng.
    await _whenDismissed(dialogAnimation);
    nameCtrl.dispose();
    spendCtrl.dispose();
    ordersCtrl.dispose();
    keepSpendCtrl.dispose();
    rateCtrl.dispose();
    capCtrl.dispose();
    benefitsCtrl.dispose();
  }

  static Future<void> _whenDismissed(Animation<double>? animation) {
    if (animation == null || animation.isDismissed) return Future.value();
    final done = Completer<void>();
    void onStatus(AnimationStatus status) {
      if (status != AnimationStatus.dismissed) return;
      animation.removeStatusListener(onStatus);
      done.complete();
    }

    animation.addStatusListener(onStatus);
    return done.future;
  }

  Future<void> _showAdjustMemberDialog(
    VipMemberModel member,
    List<VipTierModel> tiers,
  ) async {
    int selectedTierId = member.hangVipId;
    String selectedStatus = member.trangThai == 'SUSPENDED'
        ? 'SUSPENDED'
        : 'ACTIVE';
    final reasonCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            'Điều chỉnh VIP: ${member.userName ?? 'User #${member.maNguoiDung}'}',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: selectedTierId,
                  decoration: const InputDecoration(labelText: 'Hạng VIP'),
                  items: tiers
                      .map(
                        (t) => DropdownMenuItem<int>(
                          value: t.id,
                          child: Text(
                            '${t.thuTuCap}. ${t.tenHang} (-${t.tyLeGiamGia.toStringAsFixed(0)}%)',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedTierId = v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: selectedStatus,
                  decoration: const InputDecoration(
                    labelText: 'Trạng thái VIP',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'ACTIVE',
                      child: Text('Đang hoạt động'),
                    ),
                    DropdownMenuItem(
                      value: 'SUSPENDED',
                      child: Text('Tạm khóa VIP'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedStatus = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: reasonCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Lý do điều chỉnh *',
                    hintText: 'Bắt buộc ghi rõ để lưu lịch sử VIP',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                if (reasonCtrl.text.trim().isEmpty) return;
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Xác nhận'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && mounted) {
      final res = await context.read<VipProvider>().adjustMemberVip(
        member.maNguoiDung,
        hangVipId: selectedTierId,
        trangThai: selectedStatus,
        lyDo: reasonCtrl.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showStaylySnackBar(
        res.message,
        type: res.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
      );
    }
    reasonCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<VipProvider?>(context);
    if (provider == null) {
      return const StaylyLoadingView(message: 'Đang khởi tạo dữ liệu VIP...');
    }

    final content = Column(
      children: [
        Material(
          color: AppColors.surface,
          child: TabBar(
            controller: _tabController,
            labelColor: AppColors.primary,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: '5 Cấp VIP (${provider.adminTiers.length})'),
              Tab(text: 'Thành viên (${provider.adminMembers.length})'),
            ],
          ),
        ),
        Expanded(
          child: provider.isLoadingAdmin && provider.adminTiers.isEmpty
              ? const StaylyLoadingView(message: 'Đang tải dữ liệu VIP...')
              : provider.errorMessage != null && provider.adminTiers.isEmpty
              ? StaylyErrorView(
                  title: 'Không tải được dữ liệu VIP',
                  message: provider.errorMessage!,
                  onRetry: () => provider.loadAdminData(),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildTiersTab(provider),
                    _buildMembersTab(provider),
                  ],
                ),
        ),
      ],
    );

    if (widget.embedded) {
      return content;
    }

    return Scaffold(
      backgroundColor: AppColors.surfaceSubtle,
      appBar: const StaylyAppBar(title: 'Quản lý Hạng VIP'),
      body: content,
    );
  }

  Widget _buildTiersTab(VipProvider provider) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => provider.loadAdminData(),
      child: ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: provider.adminTiers.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (_, index) {
          final tier = provider.adminTiers[index];
          return Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: tier.badgeColor.withValues(alpha: 0.16),
                  child: Text(
                    '${tier.thuTuCap}',
                    style: AppTypography.bodyLarge.copyWith(
                      color: tier.badgeColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              '${tier.tenHang} (${tier.maHang})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodyLarge.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          tier.isActive
                              ? StaylyStatusBadge.success('Hoạt động')
                              : StaylyStatusBadge.neutral('Tạm ngừng'),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Đạt từ ${formatVnd(tier.chiTieuToiThieu)} • ${tier.soDonToiThieu} đơn • Giảm ${tier.tyLeGiamGia.toStringAsFixed(0)}%'
                        '${tier.giamToiDaMoiDon != null ? ' (tối đa ${formatVnd(tier.giamToiDaMoiDon!)})' : ''}',
                        style: AppTypography.caption,
                      ),
                      Text(
                        'Thành viên hiện tại: ${tier.soThanhVien}',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Chỉnh sửa hạng',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: provider.isMutating
                      ? null
                      : () => _showEditTierDialog(tier),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMembersTab(VipProvider provider) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: StaylySearchBar(
            controller: _searchController,
            hintText: 'Tìm theo tên, email hoặc SĐT...',
            onSubmitted: (value) => provider.loadAdminData(search: value),
            onClear: () {
              _searchController.clear();
              provider.loadAdminData();
            },
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () =>
                provider.loadAdminData(search: _searchController.text),
            child: provider.adminMembers.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    children: const [
                      StaylyEmptyView(
                        icon: Icons.workspace_premium_outlined,
                        title: 'Chưa có thành viên VIP',
                        description:
                            'Danh sách thành viên VIP sẽ hiển thị tại đây.',
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.xl,
                    ),
                    itemCount: provider.adminMembers.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (_, index) {
                      final m = provider.adminMembers[index];
                      return Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: AppRadius.lgAll,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${m.userName ?? 'Khách #${m.maNguoiDung}'} (#${m.maNguoiDung})',
                                          style: AppTypography.bodyLarge
                                              .copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                      m.isSuspended
                                          ? StaylyStatusBadge.error('Tạm khóa')
                                          : StaylyStatusBadge.primary(
                                              m.hangVip?.tenHang ?? 'VIP',
                                            ),
                                    ],
                                  ),
                                  if (m.userEmail != null)
                                    Text(
                                      m.userEmail!,
                                      style: AppTypography.caption,
                                    ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Chi tiêu chu kỳ: ${formatVnd(m.tongChiTieuXetHang)} • ${m.tongDonHoanThanh} đơn hoàn thành',
                                    style: AppTypography.caption,
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: provider.isMutating
                                  ? null
                                  : () => _showAdjustMemberDialog(
                                      m,
                                      provider.adminTiers,
                                    ),
                              child: const Text('Điều chỉnh'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
