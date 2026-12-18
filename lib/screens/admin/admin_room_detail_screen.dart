import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/admin/admin_rooms_provider.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/widgets/admin/admin_common_widgets.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_buttons.dart';
import 'package:app_stayly/widgets/common/stayly_confirm_dialog.dart';
import 'package:app_stayly/widgets/common/stayly_detail_section.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/common/stayly_status_badge.dart';
import 'package:app_stayly/widgets/common/stayly_sticky_action_bar.dart';
import 'package:app_stayly/widgets/room/room_image_gallery.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class AdminRoomDetailScreen extends StatefulWidget {
  const AdminRoomDetailScreen({super.key, required this.roomId});

  final int roomId;

  @override
  State<AdminRoomDetailScreen> createState() => _AdminRoomDetailScreenState();
}

class _AdminRoomDetailScreenState extends State<AdminRoomDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<AdminRoomsProvider?>(
        context,
        listen: false,
      )?.loadRoomDetail(widget.roomId);
    });
  }

  Future<void> _approve(AdminRoomsProvider provider, RoomModel room) async {
    final confirm = await StaylyConfirmDialog.show(
      context,
      title: 'Duyệt phòng "${room.tenPhong}"',
      message:
          'Phòng sẽ chuyển sang trạng thái Đã duyệt và hiển thị công khai cho khách.',
      confirmLabel: 'Duyệt phòng',
    );
    if (confirm?.confirmed != true || !mounted) return;

    final res = await provider.approveRoom(room.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showStaylySnackBar(
      res.message,
      type: res.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  Future<void> _delete(AdminRoomsProvider provider, RoomModel room) async {
    final confirm = await StaylyConfirmDialog.show(
      context,
      title: 'Xóa phòng #${room.id}',
      message:
          'Phòng "${room.tenPhong}" sẽ bị xóa mềm nếu không có đơn đặt hiệu lực. Tiếp tục?',
      confirmLabel: 'Xóa phòng',
      isDestructive: true,
    );
    if (confirm?.confirmed != true || !mounted) return;

    final res = await provider.deleteRoom(room.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showStaylySnackBar(
      res.message,
      type: res.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
    if (res.ok) context.go('/admin/rooms');
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AdminRoomsProvider?>(context);
    final room = provider?.selectedRoom;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StaylyAppBar(title: 'Chi tiết phòng #${widget.roomId}'),
      bottomNavigationBar: _buildActionBar(),
      body: provider == null
          ? const StaylyLoadingView(message: 'Đang tải thông tin phòng...')
          : provider.isUnauthorized
          ? StaylyUnauthorizedView(
              onAction: () => context.read<AuthProvider>().logout(),
            )
          : provider.isLoadingRoomDetail
          ? const StaylyLoadingView(message: 'Đang tải chi tiết phòng...')
          : room == null || room.id != widget.roomId
          ? StaylyErrorView(
              message: provider.roomsError ?? 'Không thể tải thông tin phòng.',
              onRetry: () => provider.loadRoomDetail(widget.roomId),
            )
          : AdminResponsiveContainer(
              maxWidth: AppBreakpoints.maxFormWidth + 180,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  RoomImageGallery(
                    images: room.danhSachHinhAnhTrinhBay,
                    roomTitle: room.tenPhong,
                    height: 236,
                    horizontalPadding: 0,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          room.tenPhong,
                          style: textTheme.headlineMedium,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      StaylyStatusBadge.fromRoomStatus(room.trangThai),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${formatVnd(room.giaTien)}/đêm • ${room.diaChiDayDu}',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  StaylyDetailSection(
                    title: 'Thông số & sở hữu',
                    children: [
                      StaylyDetailRow(
                        label: 'Mã phòng',
                        value: '#${room.id}',
                        copyable: true,
                      ),
                      StaylyDetailRow(
                        label: 'Chủ nhà',
                        value: room.tenChuNha?.isNotEmpty == true
                            ? '${room.tenChuNha} (#${room.hostId})'
                            : 'Host #${room.hostId}',
                      ),
                      StaylyDetailRow(
                        label: 'Loại hình',
                        value: formatAccommodationTypeLabel(
                          rawName: room.tenLoaiHinh,
                          categoryId: room.loaiHinhId,
                        ),
                      ),
                      StaylyDetailRow(
                        label: 'Sức chứa',
                        value:
                            '${room.khach ?? 1} khách • ${room.phongNgu ?? 1} phòng ngủ • ${room.giuong ?? 1} giường • ${room.phongTam ?? 1} tắm',
                      ),
                      StaylyDetailRow(
                        label: 'Thú cưng',
                        value: room.choPhepThuCung
                            ? 'Cho phép (tối đa ${room.soThuCungToiDa})'
                            : 'Không cho phép',
                      ),
                    ],
                  ),
                  if (room.isHotel) ...[
                    const SizedBox(height: AppSpacing.md),
                    StaylyDetailSection(
                      title: 'Danh sách hạng phòng (${room.loaiPhongs.length})',
                      children: room.loaiPhongs.isEmpty
                          ? [
                              Text(
                                'Chỗ nghỉ hiện chưa thiết lập hạng phòng nào.',
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ]
                          : [
                              for (
                                var i = 0;
                                i < room.loaiPhongs.length;
                                i++
                              ) ...[
                                if (i > 0)
                                  const Divider(
                                    height: AppSpacing.md,
                                    color: AppColors.border,
                                  ),
                                StaylyDetailRow(
                                  label: room.loaiPhongs[i].tenLoaiPhong,
                                  value:
                                      '${formatVnd(room.loaiPhongs[i].giaTien)}/đêm • ${room.loaiPhongs[i].soLuongPhong} phòng • ${room.loaiPhongs[i].soKhachToiDa} khách',
                                  trailingWidget: room.loaiPhongs[i].isActive
                                      ? StaylyStatusBadge.success('Đang bán')
                                      : StaylyStatusBadge.neutral('Tạm ẩn'),
                                ),
                              ],
                            ],
                    ),
                  ],
                  if ((room.moTa ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    StaylyDetailSection(
                      title: 'Mô tả chỗ ở',
                      children: [Text(room.moTa!, style: textTheme.bodyMedium)],
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget? _buildActionBar() {
    final provider = Provider.of<AdminRoomsProvider?>(context);
    final room = provider?.selectedRoom;
    if (provider == null ||
        provider.isUnauthorized ||
        provider.isLoadingRoomDetail ||
        room == null ||
        room.id != widget.roomId) {
      return null;
    }
    return StaylyStickyActionBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if ((room.trangThai ?? '').toLowerCase() != 'approved') ...[
            StaylyPrimaryButton(
              label: 'Duyệt phòng ngay',
              icon: Icons.verified_outlined,
              isLoading: provider.isSubmitting,
              onPressed: () => _approve(provider, room),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          StaylySecondaryButton(
            label: 'Xóa phòng',
            icon: Icons.delete_outline_rounded,
            foregroundColor: AppColors.error,
            borderColor: AppColors.error,
            isLoading: provider.isSubmitting,
            onPressed: () => _delete(provider, room),
          ),
        ],
      ),
    );
  }
}
