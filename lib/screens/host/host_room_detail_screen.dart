import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/host/host_room_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_confirm_dialog.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/host/host_status_chip.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:app_stayly/widgets/room/room_image_gallery.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class HostRoomDetailScreen extends StatefulWidget {
  const HostRoomDetailScreen({super.key, required this.roomId});

  final int roomId;

  @override
  State<HostRoomDetailScreen> createState() => _HostRoomDetailScreenState();
}

class _HostRoomDetailScreenState extends State<HostRoomDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<HostRoomProvider?>(
        context,
        listen: false,
      )?.fetchRoomDetail(widget.roomId);
    });
  }

  Future<void> _confirmAndDelete(RoomModel room) async {
    final confirmed = (await StaylyConfirmDialog.show(
      context,
      title: 'Xóa phòng',
      message: 'Bạn có chắc muốn xóa phòng "${room.tenPhong}"?',
      confirmLabel: 'Xóa phòng',
      cancelLabel: 'Hủy',
      isDestructive: true,
    ))?.confirmed;

    if (confirmed != true || !mounted) return;

    final provider = context.read<HostRoomProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final success = await provider.deleteRoom(room.id);
    if (!mounted) return;

    if (success) {
      messenger.showStaylySnackBar(
        'Đã xóa phòng thành công.',
        type: StaylySnackBarType.success,
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/host/rooms');
      }
    } else {
      messenger.showStaylySnackBar(
        provider.actionErrorMessage ?? 'Không thể xóa phòng.',
        type: StaylySnackBarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<HostRoomProvider?>(context);
    final room = provider?.selectedRoom?.id == widget.roomId
        ? provider?.selectedRoom
        : _findFromList(provider?.rooms ?? const []);

    return Scaffold(
      backgroundColor: HostColors.canvas,
      appBar: StaylyAppBar(
        title: 'Chi tiết phòng',
        actions: [
          if (room != null) ...[
            IconButton(
              tooltip: 'Chỉnh sửa phòng',
              icon: const Icon(
                Icons.edit_outlined,
                color: HostColors.inkPrimary,
              ),
              onPressed: () => context.push('/host/rooms/${room.id}/edit'),
            ),
            IconButton(
              tooltip: 'Xóa phòng',
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: HostColors.danger,
              ),
              onPressed: provider?.isSubmitting == true
                  ? null
                  : () => _confirmAndDelete(room),
            ),
          ],
        ],
      ),
      body: provider == null
          ? const SizedBox.shrink()
          : _buildBody(context, provider, room),
    );
  }

  RoomModel? _findFromList(List<RoomModel> rooms) {
    for (final item in rooms) {
      if (item.id == widget.roomId) return item;
    }
    return null;
  }

  Widget _buildBody(
    BuildContext context,
    HostRoomProvider provider,
    RoomModel? room,
  ) {
    if (provider.isLoadingDetail && room == null) {
      return const Center(
        child: CircularProgressIndicator(color: HostColors.brand),
      );
    }

    if (provider.detailErrorMessage != null && room == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 42,
                color: HostColors.danger,
              ),
              const SizedBox(height: 12),
              Text(
                provider.detailErrorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => provider.fetchRoomDetail(widget.roomId),
                style: FilledButton.styleFrom(
                  backgroundColor: HostColors.brand,
                ),
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    if (room == null) return const SizedBox.shrink();

    final amenities = [
      (label: 'Wifi', value: room.wifi == true, icon: Icons.wifi_rounded),
      (
        label: 'Điều hòa',
        value: room.dieuHoa == true,
        icon: Icons.ac_unit_rounded,
      ),
      (label: 'Tivi', value: room.tiVi == true, icon: Icons.tv_rounded),
      (label: 'Bếp', value: room.bep == true, icon: Icons.kitchen_outlined),
      (
        label: 'Máy giặt',
        value: room.mayGiat == true,
        icon: Icons.local_laundry_service_outlined,
      ),
      (
        label: 'Đỗ xe',
        value: room.doXe == true,
        icon: Icons.local_parking_outlined,
      ),
      (label: 'Hồ bơi', value: room.hoBoi == true, icon: Icons.pool_rounded),
      (label: 'Bàn là', value: room.banLa == true, icon: Icons.iron_outlined),
    ];

    return RefreshIndicator(
      color: HostColors.brand,
      onRefresh: () => provider.fetchRoomDetail(widget.roomId),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          RoomImageGallery(
            images: room.danhSachHinhAnhTrinhBay,
            roomTitle: room.tenPhong,
            height: 236,
            horizontalPadding: 0,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: HostColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: HostColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        room.tenPhong,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    HostStatusChip.room(room.trangThai),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  room.isHotel && room.hasActiveRoomTypes
                      ? 'Từ ${formatVnd(room.giaTien)} / đêm'
                      : '${formatVnd(room.giaTien)} / đêm',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: HostColors.brand,
                  ),
                ),
                const SizedBox(height: 10),
                _infoRow(Icons.location_on_outlined, room.diaChiDayDu),
                if (room.tenLoaiHinh != null &&
                    room.tenLoaiHinh!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _infoRow(
                    Icons.category_outlined,
                    'Loại hình: ${room.tenLoaiHinh}',
                  ),
                ],
                const SizedBox(height: 12),
                const Divider(height: 1, color: HostColors.border),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _specBadge(
                      Icons.people_outline_rounded,
                      '${room.khach ?? 0} khách',
                    ),
                    _specBadge(
                      Icons.bed_outlined,
                      '${room.phongNgu ?? 0} phòng ngủ',
                    ),
                    _specBadge(
                      Icons.king_bed_outlined,
                      '${room.giuong ?? 0} giường',
                    ),
                    _specBadge(
                      Icons.bathtub_outlined,
                      '${room.phongTam ?? 0} phòng tắm',
                    ),
                    _specBadge(
                      Icons.pets_outlined,
                      (room.choPhepThuCung && room.soThuCungToiDa > 0)
                          ? 'Tối đa ${room.soThuCungToiDa} thú cưng'
                          : 'Không nhận thú cưng',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (room.isHotel) ...[
            _buildHotelRoomTypesCard(context, provider, room),
            const SizedBox(height: 14),
          ],
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: HostColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: HostColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mô tả chỗ nghỉ',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: HostColors.inkPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  (room.moTa?.trim().isNotEmpty == true)
                      ? room.moTa!.trim()
                      : 'Chưa có mô tả chi tiết.',
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: HostColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                const Divider(height: 1, color: HostColors.border),
                const SizedBox(height: 14),
                const Text(
                  'Tiện nghi',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: HostColors.inkPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: amenities.map((item) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: item.value
                            ? HostColors.successTint
                            : HostColors.neutralTint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            item.icon,
                            size: 15,
                            color: item.value
                                ? HostColors.success
                                : HostColors.inkSecondary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: item.value
                                  ? HostColors.success
                                  : HostColors.inkSecondary,
                              decoration: item.value
                                  ? null
                                  : TextDecoration.lineThrough,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () =>
                  context.go('/host/bookings?mode=calendar&roomId=${room.id}'),
              style: OutlinedButton.styleFrom(
                foregroundColor: HostColors.brand,
                backgroundColor: HostColors.brandTint,
                side: const BorderSide(color: HostColors.brandSoft),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.calendar_month_rounded, size: 18),
              label: const Text(
                'Xem lịch đặt phòng của phòng này',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      context.push('/host/rooms/${room.id}/images'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: HostColors.inkPrimary,
                    backgroundColor: HostColors.surface,
                    side: const BorderSide(color: HostColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: Text(
                    'Quản lý ảnh (${room.danhSachAnhPhong.length})',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => context.push('/host/rooms/${room.id}/edit'),
                  style: FilledButton.styleFrom(
                    backgroundColor: HostColors.brand,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text(
                    'Chỉnh sửa',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHotelRoomTypesCard(
    BuildContext context,
    HostRoomProvider provider,
    RoomModel room,
  ) {
    final roomTypes = provider.roomTypes.isNotEmpty
        ? provider.roomTypes
        : room.loaiPhongs;
    final activeCount = roomTypes.where((rt) => rt.isActive).length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HostColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HostColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.meeting_room_outlined,
                size: 20,
                color: HostColors.brand,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Hạng phòng (${roomTypes.length})',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: HostColors.inkPrimary,
                  ),
                ),
              ),
              if (roomTypes.isNotEmpty)
                Text(
                  '$activeCount đang bán',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: HostColors.success,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (roomTypes.isEmpty)
            const Text(
              'Chỗ nghỉ chưa có hạng phòng nào. Thêm hạng phòng (Standard, Deluxe, Suite...) để khách có thể đặt phòng.',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: HostColors.warning,
                fontWeight: FontWeight.w500,
              ),
            )
          else
            for (final rt in roomTypes.take(3)) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${rt.tenLoaiPhong} (${rt.soLuongPhong} phòng · ${rt.soKhachToiDa} khách)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: HostColors.inkPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatVnd(rt.giaTien),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: HostColors.brand,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () async {
                await context.push('/host/rooms/${room.id}/room-types');
                if (!mounted) return;
                await provider.fetchRoomDetail(widget.roomId);
              },
              style: FilledButton.styleFrom(
                backgroundColor: HostColors.brand,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: Text(
                roomTypes.isEmpty
                    ? 'Thêm hạng phòng ngay'
                    : 'Quản lý hạng phòng (${roomTypes.length})',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: HostColors.inkSecondary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13.5,
              color: HostColors.inkSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _specBadge(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: HostColors.canvas,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: HostColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: HostColors.inkPrimary),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: HostColors.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
