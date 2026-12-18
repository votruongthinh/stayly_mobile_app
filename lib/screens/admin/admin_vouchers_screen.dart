import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/vip/vip_model.dart';
import 'package:app_stayly/models/voucher/voucher_model.dart';
import 'package:app_stayly/providers/vip/vip_provider.dart';
import 'package:app_stayly/providers/voucher/voucher_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_confirm_dialog.dart';
import 'package:app_stayly/widgets/common/stayly_detail_section.dart';
import 'package:app_stayly/widgets/common/stayly_search_bar.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/common/stayly_status_badge.dart';
import 'package:app_stayly/widgets/common/stayly_sticky_action_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class AdminVouchersScreen extends StatefulWidget {
  const AdminVouchersScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<AdminVouchersScreen> createState() => _AdminVouchersScreenState();
}

class _AdminVouchersScreenState extends State<AdminVouchersScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<VoucherProvider?>(
        context,
        listen: false,
      )?.loadAdminVouchers();
      Provider.of<VipProvider?>(context, listen: false)?.loadAdminData();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showCreateVoucherDialog() async {
    final tiers = context.read<VipProvider>().adminTiers;
    final payload = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => AdminVoucherFormPage(tiers: tiers),
      ),
    );
    if (payload == null || !mounted) return;
    final res = await context.read<VoucherProvider>().createAdminVoucher(
      payload,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showStaylySnackBar(
      res.message,
      type: res.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  Future<void> _showGrantDialog(VoucherModel voucher) async {
    final userIdCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Cấp mã ${voucher.maVoucher} cho khách'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: userIdCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'ID khách hàng (ma_nguoi_dung) *',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Ghi chú (không bắt buộc)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              if ((int.tryParse(userIdCtrl.text.trim()) ?? 0) <= 0) return;
              Navigator.of(dialogContext).pop(true);
            },
            child: const Text('Cấp phát'),
          ),
        ],
      ),
    );

    if (ok == true && mounted) {
      final res = await context.read<VoucherProvider>().grantVoucherToUser(
        voucher.id,
        userId: int.parse(userIdCtrl.text.trim()),
        reason: reasonCtrl.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showStaylySnackBar(
        res.message,
        type: res.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
      );
    }
    userIdCtrl.dispose();
    reasonCtrl.dispose();
  }

  Future<void> _toggleStatus(VoucherModel voucher) async {
    final confirm = await StaylyConfirmDialog.show(
      context,
      title: voucher.isActive ? 'Tạm ngưng voucher?' : 'Kích hoạt lại voucher?',
      message: voucher.isActive
          ? 'Khách sẽ không dùng được mã ${voucher.maVoucher} cho tới khi kích hoạt lại.'
          : 'Khách có thể dùng lại mã ${voucher.maVoucher} ngay sau khi kích hoạt.',
      confirmLabel: voucher.isActive ? 'Tạm ngưng' : 'Kích hoạt',
      isDestructive: voucher.isActive,
    );
    if (confirm?.confirmed != true || !mounted) return;
    final nextStatus = voucher.isActive ? 'PAUSED' : 'ACTIVE';
    final res = await context.read<VoucherProvider>().updateAdminVoucher(
      voucher.id,
      {'trang_thai': nextStatus},
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showStaylySnackBar(
      res.message,
      type: res.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<VoucherProvider?>(context);
    if (provider == null) {
      return const StaylyLoadingView(
        message: 'Đang khởi tạo dữ liệu voucher...',
      );
    }

    final fab = FloatingActionButton.extended(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      onPressed: provider.isMutating ? null : _showCreateVoucherDialog,
      icon: const Icon(Icons.add_rounded),
      label: const Text('Tạo Voucher'),
    );

    final content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: StaylySearchBar(
            controller: _searchController,
            hintText: 'Tìm mã hoặc tên voucher...',
            onSubmitted: (v) => provider.loadAdminVouchers(search: v),
            onClear: () {
              _searchController.clear();
              provider.loadAdminVouchers();
            },
          ),
        ),
        Expanded(
          child: provider.isLoadingAdmin && provider.adminVouchers.isEmpty
              ? const StaylyLoadingView(
                  message: 'Đang tải danh sách voucher...',
                )
              : provider.errorMessage != null && provider.adminVouchers.isEmpty
              ? StaylyErrorView(
                  title: 'Không tải được danh sách voucher',
                  message: provider.errorMessage!,
                  onRetry: () => provider.loadAdminVouchers(
                    search: _searchController.text,
                  ),
                )
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => provider.loadAdminVouchers(
                    search: _searchController.text,
                  ),
                  child: provider.adminVouchers.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          children: const [
                            StaylyEmptyView(
                              icon: Icons.confirmation_number_outlined,
                              title: 'Chưa có voucher nào',
                              description:
                                  'Nhấn "Tạo Voucher" để thêm chương trình khuyến mãi mới.',
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            0,
                            AppSpacing.md,
                            88,
                          ),
                          itemCount: provider.adminVouchers.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (_, index) {
                            final v = provider.adminVouchers[index];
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
                                      Flexible(
                                        child: Text(
                                          v.maVoucher,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.bodyLarge
                                              .copyWith(
                                                color: AppColors.primary,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      v.isActive
                                          ? StaylyStatusBadge.success(
                                              v.statusLabel,
                                            )
                                          : StaylyStatusBadge.warning(
                                              v.statusLabel,
                                            ),
                                      const Spacer(),
                                      Text(
                                        v.soLuongPhatHanh != null
                                            ? '${v.soLuongDaDung}/${v.soLuongPhatHanh}'
                                            : '${v.soLuongDaDung}/∞',
                                        style: AppTypography.caption.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${v.discountHeadline} • ${v.tenVoucher}',
                                    style: AppTypography.body,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Đơn tối thiểu ${formatVnd(v.donToiThieu)} • HSD: ${formatViDate(v.ngayKetThuc)}'
                                    '${v.hangVipToiThieuTen != null ? ' • VIP: ${v.hangVipToiThieuTen}+' : ''}',
                                    style: AppTypography.caption,
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      OutlinedButton.icon(
                                        onPressed: provider.isMutating
                                            ? null
                                            : () => _toggleStatus(v),
                                        icon: Icon(
                                          v.isActive
                                              ? Icons
                                                    .pause_circle_outline_rounded
                                              : Icons
                                                    .play_circle_outline_rounded,
                                          size: 16,
                                        ),
                                        label: Text(
                                          v.isActive
                                              ? 'Tạm ngưng'
                                              : 'Kích hoạt',
                                        ),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: provider.isMutating
                                            ? null
                                            : () => _showGrantDialog(v),
                                        icon: const Icon(
                                          Icons.card_giftcard_outlined,
                                          size: 16,
                                        ),
                                        label: const Text('Cấp khách'),
                                      ),
                                    ],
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

    if (widget.embedded) {
      return Scaffold(
        backgroundColor: AppColors.surfaceSubtle,
        floatingActionButton: fab,
        body: content,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.surfaceSubtle,
      appBar: const StaylyAppBar(title: 'Quản lý Voucher'),
      floatingActionButton: fab,
      body: content,
    );
  }
}

class AdminVoucherFormPage extends StatefulWidget {
  const AdminVoucherFormPage({super.key, this.tiers = const []});

  final List<VipTierModel> tiers;

  @override
  State<AdminVoucherFormPage> createState() => _AdminVoucherFormPageState();
}

class _AdminVoucherFormPageState extends State<AdminVoucherFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _desc = TextEditingController();
  final _value = TextEditingController(text: '10');
  final _cap = TextEditingController(text: '300000');
  final _minOrder = TextEditingController(text: '1000000');
  final _quota = TextEditingController(text: '100');
  final _perUser = TextEditingController(text: '1');
  final _days = TextEditingController(text: '90');

  String _discountType = 'PERCENT';
  String _distribution = 'PUBLIC';
  String _audience = 'ALL_USERS';
  int? _minVipTierId;
  bool _combineVip = true;

  static final _codePattern = RegExp(r'^[A-Z0-9_-]{3,30}$');

  bool get _isPercent => _discountType == 'PERCENT';
  bool get _needsVipTier =>
      _audience == 'VIP_ONLY' || _distribution == 'AUTO_VIP';

  @override
  void dispose() {
    for (final c in [
      _code,
      _name,
      _desc,
      _value,
      _cap,
      _minOrder,
      _quota,
      _perUser,
      _days,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  static const _gap = SizedBox(height: AppSpacing.sm);

  static int? _int(String raw) => int.tryParse(raw.trim());

  String? _validateCode(String? raw) {
    final code = (raw ?? '').trim().toUpperCase();
    if (code.isEmpty) return 'Nhập mã voucher';
    if (!_codePattern.hasMatch(code)) {
      return 'Mã gồm 3–30 ký tự: chữ in hoa, số, "-" hoặc "_"';
    }
    return null;
  }

  String? _validateValue(String? raw) {
    final value = _int(raw ?? '');
    if (value == null) return 'Nhập mức giảm';
    if (_isPercent && (value < 1 || value > 100)) {
      return 'Phần trăm giảm phải từ 1 đến 100';
    }
    if (!_isPercent && value <= 0) return 'Số tiền giảm phải lớn hơn 0';
    return null;
  }

  String? Function(String?) _optionalAtLeast(int min, String message) {
    return (raw) {
      final text = (raw ?? '').trim();
      if (text.isEmpty) return null;
      final value = _int(text);
      return value == null || value < min ? message : null;
    };
  }

  String? _validatePerUser(String? raw) {
    final value = _int(raw ?? '');
    return value == null || value < 1 ? 'Mỗi khách dùng ít nhất 1 lượt' : null;
  }

  String? _validateDays(String? raw) {
    final value = _int(raw ?? '');
    return value == null || value < 1 || value > 3650
        ? 'Số ngày hiệu lực từ 1 đến 3650'
        : null;
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final now = DateTime.now();
    final days = _int(_days.text)!;
    final capText = _cap.text.trim();
    final quotaText = _quota.text.trim();
    final minOrderText = _minOrder.text.trim();
    Navigator.of(context).pop(<String, dynamic>{
      'ma_voucher': _code.text.trim().toUpperCase(),
      'ten_voucher': _name.text.trim(),
      if (_desc.text.trim().isNotEmpty) 'mo_ta': _desc.text.trim(),
      'loai_giam_gia': _discountType,
      'gia_tri_giam': _int(_value.text)!.toDouble(),
      'giam_toi_da': _isPercent && capText.isNotEmpty
          ? _int(capText)!.toDouble()
          : null,
      'don_toi_thieu': minOrderText.isEmpty
          ? 0.0
          : _int(minOrderText)!.toDouble(),
      'so_luong_phat_hanh': quotaText.isEmpty ? null : _int(quotaText),
      'gioi_han_moi_khach': _int(_perUser.text)!,
      'kieu_phan_phoi': _distribution,
      'doi_tuong_ap_dung': _audience,
      'hang_vip_toi_thieu_id': _needsVipTier ? _minVipTierId : null,
      'pham_vi_ap_dung': 'ALL',
      'cho_phep_dung_chung_vip': _combineVip,
      'ngay_bat_dau': now.toUtc().toIso8601String(),
      'ngay_ket_thuc': now.add(Duration(days: days)).toUtc().toIso8601String(),
      'trang_thai': 'ACTIVE',
    });
  }

  Widget _numberField(
    TextEditingController controller,
    String label, {
    String? Function(String?)? validator,
    String? helper,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: label, helperText: helper),
      validator: validator,
    );
  }

  Widget _buildBasicInfoSection() {
    return StaylyDetailSection(
      title: 'Thông tin mã',
      children: [
        TextFormField(
          controller: _code,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'Mã voucher *',
            hintText: 'VD: SUMMER2026',
          ),
          validator: _validateCode,
        ),
        _gap,
        TextFormField(
          controller: _name,
          decoration: const InputDecoration(labelText: 'Tên chương trình *'),
          validator: (v) =>
              (v ?? '').trim().isEmpty ? 'Nhập tên chương trình' : null,
        ),
        _gap,
        TextFormField(
          controller: _desc,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Mô tả'),
        ),
      ],
    );
  }

  Widget _buildDiscountSection() {
    return StaylyDetailSection(
      title: 'Mức giảm',
      children: [
        DropdownButtonFormField<String>(
          initialValue: _discountType,
          decoration: const InputDecoration(labelText: 'Loại giảm giá'),
          items: const [
            DropdownMenuItem(value: 'PERCENT', child: Text('Giảm theo %')),
            DropdownMenuItem(
              value: 'FIXED_AMOUNT',
              child: Text('Giảm tiền cố định (VND)'),
            ),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _discountType = v);
          },
        ),
        _gap,
        _numberField(
          _value,
          _isPercent ? 'Phần trăm giảm (1–100) *' : 'Số tiền giảm (VND) *',
          validator: _validateValue,
        ),
        if (_isPercent) ...[
          _gap,
          _numberField(
            _cap,
            'Giảm tối đa (VND)',
            helper: 'Để trống nếu không giới hạn',
            validator: _optionalAtLeast(1, 'Mức trần phải lớn hơn 0'),
          ),
        ],
        _gap,
        _numberField(
          _minOrder,
          'Đơn tối thiểu (VND)',
          helper: 'Để trống = áp dụng mọi đơn',
        ),
      ],
    );
  }

  Widget _buildConditionsSection() {
    return StaylyDetailSection(
      title: 'Phát hành',
      children: [
        _numberField(
          _quota,
          'Tổng lượt phát hành',
          helper: 'Để trống nếu không giới hạn',
          validator: _optionalAtLeast(1, 'Tổng lượt phải từ 1 trở lên'),
        ),
        _gap,
        _numberField(
          _perUser,
          'Giới hạn lượt / khách *',
          validator: _validatePerUser,
        ),
        _gap,
        _numberField(
          _days,
          'Số ngày hiệu lực từ hôm nay *',
          validator: _validateDays,
        ),
        _gap,
        DropdownButtonFormField<String>(
          initialValue: _distribution,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Kiểu phân phối'),
          items: const [
            DropdownMenuItem(value: 'PUBLIC', child: Text('Công khai')),
            DropdownMenuItem(value: 'CAMPAIGN', child: Text('Chiến dịch')),
            DropdownMenuItem(value: 'PRIVATE', child: Text('Cấp riêng')),
            DropdownMenuItem(
              value: 'AUTO_VIP',
              child: Text('Tự tặng khi lên hạng VIP'),
            ),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _distribution = v);
          },
        ),
        _gap,
        DropdownButtonFormField<String>(
          initialValue: _audience,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Đối tượng áp dụng'),
          items: const [
            DropdownMenuItem(value: 'ALL_USERS', child: Text('Mọi khách hàng')),
            DropdownMenuItem(
              value: 'VIP_ONLY',
              child: Text('Theo cấp VIP tối thiểu'),
            ),
            DropdownMenuItem(
              value: 'SPECIFIC_USERS',
              child: Text('Khách được cấp riêng'),
            ),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _audience = v);
          },
        ),
        if (_needsVipTier) ...[
          _gap,
          DropdownButtonFormField<int?>(
            initialValue: _minVipTierId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Hạng VIP áp dụng *'),
            items: [
              for (final t in widget.tiers)
                DropdownMenuItem<int?>(
                  value: t.id,
                  child: Text('${t.thuTuCap}. ${t.tenHang}'),
                ),
            ],
            validator: (v) => v == null ? 'Chọn hạng VIP' : null,
            onChanged: (v) => setState(() => _minVipTierId = v),
          ),
        ],
        // Material riêng để ripple của SwitchListTile không bị nền section che.
        Material(
          type: MaterialType.transparency,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Cho phép dùng chung giảm VIP'),
            value: _combineVip,
            onChanged: (v) => setState(() => _combineVip = v),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const StaylyAppBar(title: 'Tạo mã giảm giá'),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        // Column (không phải ListView lười) để validate() luôn chạy cho mọi ô, kể cả ô ngoài màn hình.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildBasicInfoSection(),
              const SizedBox(height: AppSpacing.md),
              _buildDiscountSection(),
              const SizedBox(height: AppSpacing.md),
              _buildConditionsSection(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: StaylyStickyActionBar(
        child: FilledButton(
          key: const ValueKey('voucher_form_submit'),
          onPressed: _submit,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          ),
          child: const Text('Tạo mã'),
        ),
      ),
    );
  }
}
