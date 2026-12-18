import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/host/host_request_model.dart';
import 'package:app_stayly/providers/admin/admin_users_provider.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/widgets/admin/admin_common_widgets.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_avatar.dart';
import 'package:app_stayly/widgets/common/stayly_buttons.dart';
import 'package:app_stayly/widgets/common/stayly_confirm_dialog.dart';
import 'package:app_stayly/widgets/common/stayly_detail_section.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/common/stayly_status_badge.dart';
import 'package:app_stayly/widgets/common/stayly_sticky_action_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AdminHostRequestDetailScreen extends StatefulWidget {
  const AdminHostRequestDetailScreen({super.key, required this.requestId});

  final int requestId;

  @override
  State<AdminHostRequestDetailScreen> createState() =>
      _AdminHostRequestDetailScreenState();
}

class _AdminHostRequestDetailScreenState
    extends State<AdminHostRequestDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<AdminUsersProvider?>(
        context,
        listen: false,
      )?.loadHostRequestDetail(widget.requestId);
    });
  }

  Future<void> _approve(
    AdminUsersProvider provider,
    HostRequestModel req,
  ) async {
    final confirm = await StaylyConfirmDialog.show(
      context,
      title: 'Duyệt hồ sơ Chủ nhà #${req.id}',
      message:
          'Tài khoản ứng viên sẽ được nâng lên vai trò Chủ nhà và có thể đăng phòng.',
      confirmLabel: 'Duyệt hồ sơ',
    );
    if (confirm?.confirmed != true || !mounted) return;

    final result = await provider.approveHostRequest(req.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showStaylySnackBar(
      result.message,
      type: result.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  Future<void> _reject(
    AdminUsersProvider provider,
    HostRequestModel req,
  ) async {
    final confirm = await StaylyConfirmDialog.show(
      context,
      title: 'Từ chối hồ sơ #${req.id}',
      message: 'Ứng viên sẽ nhận thông báo hồ sơ bị từ chối.',
      confirmLabel: 'Từ chối',
      isDestructive: true,
    );
    if (confirm?.confirmed != true || !mounted) return;

    final result = await provider.rejectHostRequest(req.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showStaylySnackBar(
      result.message,
      type: result.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  Future<void> _revoke(
    AdminUsersProvider provider,
    HostRequestModel req,
  ) async {
    final confirm = await StaylyConfirmDialog.show(
      context,
      title: 'Thu hồi quyền Chủ nhà',
      message:
          'Người dùng sẽ bị hạ về vai trò Khách hàng. Vui lòng nhập lý do thu hồi rõ ràng.',
      confirmLabel: 'Thu hồi quyền',
      isDestructive: true,
      showReasonField: true,
      requireReason: true,
      reasonLabel: 'Lý do thu hồi',
      reasonHint: 'Ví dụ: Vi phạm chính sách vận hành phòng...',
    );
    if (confirm?.confirmed != true || !mounted) return;

    final result = await provider.revokeHostRequest(
      req.id,
      reason: confirm!.reason,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showStaylySnackBar(
      result.message,
      type: result.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AdminUsersProvider?>(context);
    final req = provider?.selectedRequest;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StaylyAppBar(title: 'Hồ sơ Chủ nhà #${widget.requestId}'),
      bottomNavigationBar: _buildActionBar(),
      body: provider == null
          ? const StaylyLoadingView(message: 'Đang tải hồ sơ Chủ nhà...')
          : provider.isUnauthorized
          ? StaylyUnauthorizedView(
              onAction: () => context.read<AuthProvider>().logout(),
            )
          : provider.isLoadingRequestDetail
          ? const StaylyLoadingView(message: 'Đang tải chi tiết hồ sơ...')
          : req == null || req.id != widget.requestId
          ? StaylyErrorView(
              message: provider.requestsError ?? 'Không thể tải hồ sơ Chủ nhà.',
              onRetry: () => provider.loadHostRequestDetail(widget.requestId),
            )
          : AdminResponsiveContainer(
              maxWidth: AppBreakpoints.maxFormWidth + 160,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.lgAll,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        StaylyAvatar(
                          name: req.applicant?.name ?? 'Ứng viên',
                          avatarUrl: req.applicant?.avatar,
                          size: 52,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                req.applicant?.name ??
                                    'Người dùng #${req.userId}',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              StaylyStatusBadge.fromHostRequestStatus(
                                req.trangThai,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  StaylyDetailSection(
                    title: 'Thông tin ứng viên',
                    children: [
                      StaylyDetailRow(
                        label: 'Mã hồ sơ',
                        value: '#${req.id}',
                        copyable: true,
                      ),
                      StaylyDetailRow(
                        label: 'Mã người dùng',
                        value: '#${req.userId}',
                        copyable: true,
                      ),
                      if ((req.applicant?.email ?? '').isNotEmpty)
                        StaylyDetailRow(
                          label: 'Email',
                          value: req.applicant!.email,
                          copyable: true,
                        ),
                      StaylyDetailRow(
                        label: 'Số điện thoại',
                        value: req.soDienThoai ?? req.applicant?.phone ?? '—',
                        copyable:
                            (req.soDienThoai ?? req.applicant?.phone ?? '')
                                .isNotEmpty,
                      ),
                      StaylyDetailRow(
                        label: 'CCCD/CMND',
                        value: req.cccd ?? '—',
                        copyable: (req.cccd ?? '').isNotEmpty,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  StaylyDetailSection(
                    title: 'Nội dung xét duyệt',
                    children: [
                      StaylyDetailRow(
                        label: 'Lý do đăng ký',
                        value: req.lyDoDangKy ?? 'Không có mô tả',
                      ),
                      if (req.ghiChuAdmin != null)
                        StaylyDetailRow(
                          label: 'Ghi chú Admin',
                          value: req.ghiChuAdmin!,
                        ),
                      StaylyDetailRow(
                        label: 'Ngày gửi',
                        value: req.createdAt != null
                            ? formatViDateTime(req.createdAt!)
                            : '—',
                      ),
                      StaylyDetailRow(
                        label: 'Cập nhật lúc',
                        value: req.updatedAt != null
                            ? formatViDateTime(req.updatedAt!)
                            : '—',
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget? _buildActionBar() {
    final provider = Provider.of<AdminUsersProvider?>(context);
    final req = provider?.selectedRequest;
    if (provider == null ||
        provider.isUnauthorized ||
        provider.isLoadingRequestDetail ||
        req == null ||
        req.id != widget.requestId) {
      return null;
    }
    if (!(req.isPending || req.isApproved)) return null;
    return StaylyStickyActionBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (req.isPending) ...[
            StaylyPrimaryButton(
              label: 'Duyệt hồ sơ Chủ nhà',
              icon: Icons.check_circle_outline_rounded,
              isLoading: provider.isSubmitting,
              onPressed: () => _approve(provider, req),
            ),
            const SizedBox(height: AppSpacing.sm),
            StaylySecondaryButton(
              label: 'Từ chối hồ sơ',
              icon: Icons.cancel_outlined,
              foregroundColor: AppColors.error,
              borderColor: AppColors.error,
              isLoading: provider.isSubmitting,
              onPressed: () => _reject(provider, req),
            ),
          ] else if (req.isApproved) ...[
            StaylySecondaryButton(
              label: 'Thu hồi quyền Chủ nhà',
              icon: Icons.person_off_outlined,
              foregroundColor: AppColors.error,
              borderColor: AppColors.error,
              isLoading: provider.isSubmitting,
              onPressed: () => _revoke(provider, req),
            ),
          ],
        ],
      ),
    );
  }
}
