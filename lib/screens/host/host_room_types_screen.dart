import 'dart:typed_data';

import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/host/host_room_type_payload.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/host/host_room_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_confirm_dialog.dart';
import 'package:app_stayly/widgets/common/stayly_horizontal_photo_strip.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:app_stayly/widgets/room/room_image_gallery.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

class HostRoomTypesScreen extends StatefulWidget {
  const HostRoomTypesScreen({super.key, required this.roomId});

  final int roomId;

  @override
  State<HostRoomTypesScreen> createState() => _HostRoomTypesScreenState();
}

class _HostRoomTypesScreenState extends State<HostRoomTypesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _reload();
    });
  }

  Future<void> _reload() async {
    final provider = Provider.of<HostRoomProvider?>(context, listen: false);
    if (provider == null) return;
    if (provider.selectedRoom?.id != widget.roomId) {
      await provider.fetchRoomDetail(widget.roomId);
    } else {
      await provider.fetchRoomTypes(widget.roomId);
    }
  }

  Future<void> _openFormSheet({RoomTypeModel? existing}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _HostRoomTypeFormSheet(roomId: widget.roomId, existing: existing),
    );
    if (saved == true && mounted) {
      await Provider.of<HostRoomProvider?>(
        context,
        listen: false,
      )?.fetchRoomTypes(widget.roomId);
    }
  }

  Future<void> _confirmDelete(RoomTypeModel roomType) async {
    final confirmed = (await StaylyConfirmDialog.show(
      context,
      title: 'Xóa hạng phòng',
      message:
          'Bạn có chắc muốn xóa hạng phòng "${roomType.tenLoaiPhong}"? '
          'Hệ thống sẽ từ chối nếu hạng phòng này đang có đơn đặt hiệu lực.',
      confirmLabel: 'Xóa hạng phòng',
      cancelLabel: 'Hủy',
      isDestructive: true,
    ))?.confirmed;

    if (confirmed != true || !mounted) return;

    final provider = context.read<HostRoomProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final success = await provider.deleteRoomType(
      roomId: widget.roomId,
      roomTypeId: roomType.id,
    );
    if (!mounted) return;

    messenger.showStaylySnackBar(
      success
          ? 'Đã xóa hạng phòng "${roomType.tenLoaiPhong}".'
          : (provider.actionErrorMessage ?? 'Không thể xóa hạng phòng này.'),
      type: success ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<HostRoomProvider?>(context);
    final room = provider?.selectedRoom?.id == widget.roomId
        ? provider?.selectedRoom
        : null;
    final roomTypes = provider?.roomTypes ?? const <RoomTypeModel>[];
    final isLoading =
        (provider?.isLoadingRoomTypes ?? false) ||
        ((provider?.isLoadingDetail ?? false) && room == null);
    final isSubmitting = provider?.isSubmitting ?? false;

    return Scaffold(
      backgroundColor: HostColors.canvas,
      appBar: StaylyAppBar(
        title: 'Quản lý hạng phòng',
        actions: [
          IconButton(
            tooltip: 'Thêm hạng phòng',
            onPressed: isSubmitting ? null : () => _openFormSheet(),
            icon: const Icon(
              Icons.add_circle_outline_rounded,
              color: HostColors.brand,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: isSubmitting ? null : () => _openFormSheet(),
        backgroundColor: HostColors.brand,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Thêm hạng phòng',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: provider == null
          ? const SizedBox.shrink()
          : RefreshIndicator(
              color: HostColors.brand,
              onRefresh: _reload,
              child: isLoading && roomTypes.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(color: HostColors.brand),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                      children: [
                        if (room != null) ...[
                          _buildRoomSummary(room, roomTypes),
                          const SizedBox(height: 14),
                        ],
                        if (roomTypes.isEmpty)
                          _buildEmptyState()
                        else
                          for (final rt in roomTypes) ...[
                            _HostRoomTypeCard(
                              roomType: rt,
                              isSubmitting: isSubmitting,
                              onEdit: () => _openFormSheet(existing: rt),
                              onDelete: () => _confirmDelete(rt),
                            ),
                            const SizedBox(height: 12),
                          ],
                      ],
                    ),
            ),
    );
  }

  Widget _buildRoomSummary(RoomModel room, List<RoomTypeModel> roomTypes) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HostColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HostColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: HostColors.brandTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.apartment_rounded, color: HostColors.brand),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  room.tenPhong,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: HostColors.inkPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${roomTypes.where((rt) => rt.isActive).length}/${roomTypes.length} hạng phòng đang mở bán',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: HostColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        color: HostColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HostColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.meeting_room_outlined,
            size: 46,
            color: HostColors.brand,
          ),
          const SizedBox(height: 12),
          const Text(
            'Chưa có hạng phòng nào',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: HostColors.inkPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Hãy thêm ít nhất một hạng phòng (Standard, Deluxe, Suite...) để khách có thể đặt phòng tại chỗ nghỉ của bạn.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: HostColors.inkSecondary,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _openFormSheet(),
            style: FilledButton.styleFrom(backgroundColor: HostColors.brand),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Thêm hạng phòng đầu tiên'),
          ),
        ],
      ),
    );
  }
}

class _HostRoomTypeCard extends StatelessWidget {
  const _HostRoomTypeCard({
    required this.roomType,
    required this.isSubmitting,
    required this.onEdit,
    required this.onDelete,
  });

  final RoomTypeModel roomType;
  final bool isSubmitting;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final specs = <String>[
      '${roomType.soLuongPhong} phòng',
      'Tối đa ${roomType.soKhachToiDa} khách',
      if (roomType.loaiGiuong != null && roomType.loaiGiuong!.trim().isNotEmpty)
        '${roomType.soGiuong} ${roomType.loaiGiuong!.trim()}'
      else
        '${roomType.soGiuong} giường',
      if (roomType.dienTich != null && roomType.dienTich! > 0)
        '${roomType.dienTich!.round()} m²',
    ];
    final perks = <String>[
      if (roomType.coBuaSang) 'Bữa sáng',
      if (roomType.coBanCong) 'Ban công',
      if (roomType.coBonTam) 'Bồn tắm',
      if (!roomType.phongTamRieng) 'Phòng tắm chung',
      if (roomType.huongNhin != null && roomType.huongNhin!.trim().isNotEmpty)
        roomType.huongNhin!.trim(),
      if (roomType.choPhepThuCung && roomType.soThuCungToiDa > 0)
        'Thú cưng (tối đa ${roomType.soThuCungToiDa})',
    ];

    final photos = roomType.danhSachHinhAnh;
    final hasMultiPhotos = photos.length > 1;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HostColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HostColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasMultiPhotos) ...[
            StaylyHorizontalPhotoStrip(
              images: photos,
              roomTitle: roomType.tenLoaiPhong,
              height: 124,
              horizontalPadding: 0,
              outerRadius: 12,
              tileRadius: 9,
              enableBentoMosaic: false,
              enableHorizontalScroll: true,
              showPhotoCountBadge: true,
              onPhotoTap: (idx) => showRoomImageViewer(
                context,
                images: photos,
                title: roomType.tenLoaiPhong,
                initialIndex: idx,
              ),
              onOpenGallery: (idx) => showRoomImageViewer(
                context,
                images: photos,
                title: roomType.tenLoaiPhong,
                initialIndex: idx,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!hasMultiPhotos) ...[
                GestureDetector(
                  onTap: photos.isEmpty
                      ? null
                      : () => showRoomImageViewer(
                          context,
                          images: photos,
                          title: roomType.tenLoaiPhong,
                        ),
                  child: StaylyNetworkImage(
                    imageUrl: roomType.anhDaiDien,
                    width: 76,
                    height: 76,
                    borderRadius: BorderRadius.circular(12),
                    backgroundColor: HostColors.brandTint,
                    fallbackIcon: Icons.king_bed_outlined,
                    fallbackIconSize: 30,
                    semanticLabel: roomType.tenLoaiPhong,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(child: _buildInfo(specs)),
            ],
          ),
          if (perks.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildPerkChips(perks),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1, color: HostColors.border),
          const SizedBox(height: 8),
          _buildActions(),
        ],
      ),
    );
  }

  Widget _buildInfo(List<String> specs) {
    final isActive = roomType.isActive;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                roomType.tenLoaiPhong,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: HostColors.inkPrimary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isActive
                    ? HostColors.successTint
                    : HostColors.neutralTint,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                isActive ? 'Đang bán' : 'Tạm ẩn',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: isActive
                      ? HostColors.success
                      : HostColors.inkSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${formatVnd(roomType.giaTien)} / đêm',
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: HostColors.brand,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          specs.join(' · '),
          style: const TextStyle(
            fontSize: 12.5,
            color: HostColors.inkSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildPerkChips(List<String> perks) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: perks
          .map(
            (perk) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: HostColors.canvas,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: HostColors.border),
              ),
              child: Text(
                perk,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: HostColors.inkPrimary,
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildActions() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: isSubmitting ? null : onEdit,
            style: OutlinedButton.styleFrom(
              foregroundColor: HostColors.inkPrimary,
              side: const BorderSide(color: HostColors.border),
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Chỉnh sửa'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: isSubmitting ? null : onDelete,
            style: OutlinedButton.styleFrom(
              foregroundColor: HostColors.danger,
              side: BorderSide(color: HostColors.danger.withValues(alpha: 0.4)),
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.delete_outline_rounded, size: 16),
            label: const Text('Xóa'),
          ),
        ),
      ],
    );
  }
}

class _HostRoomTypeFormSheet extends StatefulWidget {
  const _HostRoomTypeFormSheet({required this.roomId, this.existing});

  final int roomId;
  final RoomTypeModel? existing;

  @override
  State<_HostRoomTypeFormSheet> createState() => _HostRoomTypeFormSheetState();
}

class _HostRoomTypeFormSheetState extends State<_HostRoomTypeFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _quantityController;
  late final TextEditingController _maxGuestsController;
  late final TextEditingController _bedsController;
  late final TextEditingController _bedTypeController;
  late final TextEditingController _areaController;
  late final TextEditingController _viewController;
  late final TextEditingController _childSurchargeController;
  late final TextEditingController _petSurchargeController;
  late final TextEditingController _maxPetsController;
  late final TextEditingController _descController;

  late bool _coBuaSang;
  late bool _coBanCong;
  late bool _coBonTam;
  late bool _phongTamRieng;
  late bool _choPhepThuCung;
  late bool _isActive;

  List<RoomTypeImageModel> _existingImages = const [];
  final List<XFile> _pickedImages = [];
  String? _errorMessage;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final rt = widget.existing;
    _nameController = TextEditingController(text: rt?.tenLoaiPhong ?? '');
    _priceController = TextEditingController(
      text: rt != null ? rt.giaTien.round().toString() : '',
    );
    _quantityController = TextEditingController(
      text: (rt?.soLuongPhong ?? 1).toString(),
    );
    _maxGuestsController = TextEditingController(
      text: (rt?.soKhachToiDa ?? 2).toString(),
    );
    _bedsController = TextEditingController(
      text: (rt?.soGiuong ?? 1).toString(),
    );
    _bedTypeController = TextEditingController(text: rt?.loaiGiuong ?? '');
    _areaController = TextEditingController(
      text: rt?.dienTich != null ? rt!.dienTich!.round().toString() : '',
    );
    _viewController = TextEditingController(text: rt?.huongNhin ?? '');
    _childSurchargeController = TextEditingController(
      text: (rt?.phuThuTreEm ?? 0).round().toString(),
    );
    _petSurchargeController = TextEditingController(
      text: (rt?.phuThuThuCung ?? 0).round().toString(),
    );
    _maxPetsController = TextEditingController(
      text: ((rt?.soThuCungToiDa ?? 0) > 0 ? rt!.soThuCungToiDa : 1).toString(),
    );
    _descController = TextEditingController(text: rt?.moTa ?? '');
    _coBuaSang = rt?.coBuaSang ?? false;
    _coBanCong = rt?.coBanCong ?? false;
    _coBonTam = rt?.coBonTam ?? false;
    _phongTamRieng = rt?.phongTamRieng ?? true;
    _choPhepThuCung = rt?.choPhepThuCung ?? false;
    _isActive = rt?.isActive ?? true;
    _existingImages = List<RoomTypeImageModel>.from(
      rt?.danhSachAnh ?? const [],
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _maxGuestsController.dispose();
    _bedsController.dispose();
    _bedTypeController.dispose();
    _areaController.dispose();
    _viewController.dispose();
    _childSurchargeController.dispose();
    _petSurchargeController.dispose();
    _maxPetsController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final remaining =
        HostRoomProvider.maxRoomTypeImages -
        _existingImages.length -
        _pickedImages.length;
    if (remaining <= 0) {
      setState(() {
        _errorMessage =
            'Mỗi hạng phòng tối đa ${HostRoomProvider.maxRoomTypeImages} ảnh.';
      });
      return;
    }

    final files = await _picker.pickMultiImage(
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (files.isEmpty || !mounted) return;
    // Lọc chung với ảnh đã chọn trước đó để chặn trùng giữa các lần chọn; ảnh lỗi bị bỏ qua thay vì làm hỏng cả form.
    final selection = await HostRoomProvider.filterSelectableImages(
      candidates: [..._pickedImages, ...files],
      availableSlots:
          HostRoomProvider.maxRoomTypeImages - _existingImages.length,
    );
    if (!mounted) return;
    setState(() {
      _pickedImages
        ..clear()
        ..addAll(selection.acceptedFiles);
      _errorMessage = selection.hasSkipped
          ? selection.buildSummaryMessage()
          : null;
    });
  }

  Future<void> _deleteExistingImage(RoomTypeImageModel image) async {
    final existing = widget.existing;
    if (existing == null) return;
    final confirmed = (await StaylyConfirmDialog.show(
      context,
      title: 'Xóa ảnh hạng phòng',
      message: image.laAnhDaiDien
          ? 'Đây là ảnh đại diện của hạng phòng. Nếu xóa, ảnh kế tiếp sẽ trở thành ảnh đại diện. Ảnh đã xóa không khôi phục được.'
          : 'Bạn có chắc muốn xóa ảnh này? Ảnh đã xóa không khôi phục được.',
      confirmLabel: 'Xóa ảnh',
      cancelLabel: 'Hủy',
      isDestructive: true,
    ))?.confirmed;
    if (confirmed != true || !mounted) return;

    final provider = context.read<HostRoomProvider>();
    final ok = await provider.deleteRoomTypeImage(
      roomId: widget.roomId,
      roomTypeId: existing.id,
      imageId: image.maHinhAnh,
    );
    if (!mounted) return;
    _applyImageMutationResult(
      provider,
      ok: ok,
      fallbackError: 'Không thể xóa ảnh hạng phòng.',
    );
  }

  Future<void> _setPrimaryExistingImage(RoomTypeImageModel image) async {
    final existing = widget.existing;
    if (existing == null || image.laAnhDaiDien) return;
    final provider = context.read<HostRoomProvider>();
    final ok = await provider.setPrimaryRoomTypeImage(
      roomId: widget.roomId,
      roomTypeId: existing.id,
      imageId: image.maHinhAnh,
    );
    if (!mounted) return;
    _applyImageMutationResult(
      provider,
      ok: ok,
      fallbackError: 'Không thể đặt ảnh đại diện cho hạng phòng.',
    );
  }

  /// Lấy lại ảnh từ danh sách hạng phòng provider vừa tải, vì backend có thể đã đổi ảnh đại diện.
  void _applyImageMutationResult(
    HostRoomProvider provider, {
    required bool ok,
    required String fallbackError,
  }) {
    setState(() {
      if (!ok) {
        _errorMessage = provider.actionErrorMessage ?? fallbackError;
        return;
      }
      final refreshed = provider.roomTypes
          .where((rt) => rt.id == widget.existing?.id)
          .firstOrNull;
      if (refreshed != null) {
        _existingImages = List<RoomTypeImageModel>.from(refreshed.danhSachAnh);
      }
      _errorMessage = null;
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final price = double.tryParse(_priceController.text.trim()) ?? 0;
    final quantity = int.tryParse(_quantityController.text.trim()) ?? 1;
    final maxGuests = int.tryParse(_maxGuestsController.text.trim()) ?? 2;
    final beds = int.tryParse(_bedsController.text.trim()) ?? 1;
    final area = double.tryParse(_areaController.text.trim());
    final childFee =
        double.tryParse(_childSurchargeController.text.trim()) ?? 0;
    final petFee = double.tryParse(_petSurchargeController.text.trim()) ?? 0;
    final maxPets = _choPhepThuCung
        ? (int.tryParse(_maxPetsController.text.trim()) ?? 1)
        : 0;

    final payload = HostRoomTypePayload(
      tenLoaiPhong: _nameController.text.trim(),
      moTa: _descController.text.trim(),
      dienTich: (area != null && area > 0) ? area : null,
      loaiGiuong: _bedTypeController.text.trim(),
      soGiuong: beds,
      soKhachToiDa: maxGuests,
      soLuongPhong: quantity,
      giaTien: price,
      phuThuTreEm: childFee < 0 ? 0 : childFee,
      phuThuThuCung: _choPhepThuCung && petFee > 0 ? petFee : 0,
      choPhepThuCung: _choPhepThuCung,
      soThuCungToiDa: maxPets,
      huongNhin: _viewController.text.trim(),
      coBuaSang: _coBuaSang,
      coBanCong: _coBanCong,
      coBonTam: _coBonTam,
      phongTamRieng: _phongTamRieng,
      trangThai: _isActive ? 'ACTIVE' : 'INACTIVE',
      thuTu: widget.existing?.thuTu ?? 0,
    );

    final provider = context.read<HostRoomProvider>();
    final result = _isEditing
        ? await provider.updateRoomType(
            roomId: widget.roomId,
            roomTypeId: widget.existing!.id,
            payload: payload,
            newImages: _pickedImages,
          )
        : await provider.createRoomType(
            roomId: widget.roomId,
            payload: payload,
            images: _pickedImages,
          );

    if (!mounted) return;
    if (result != null) {
      ScaffoldMessenger.of(context).showStaylySnackBar(
        _isEditing
            ? 'Đã cập nhật hạng phòng thành công.'
            : 'Đã thêm hạng phòng mới thành công.',
        type: StaylySnackBarType.success,
      );
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _errorMessage =
            provider.actionErrorMessage ?? 'Không thể lưu hạng phòng.';
      });
    }
  }

  InputDecoration _decoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      isDense: true,
      filled: true,
      fillColor: HostColors.canvas,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: HostColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: HostColors.border),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roomProvider = context.watch<HostRoomProvider>();
    final isSubmitting = roomProvider.isSubmitting;
    // Thao tác ảnh dùng cờ riêng isUpdatingImages; khóa luôn để bấm liên tiếp không hiện lỗi giả.
    final imageActionsLocked = isSubmitting || roomProvider.isUpdatingImages;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final totalImages = _existingImages.length + _pickedImages.length;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: HostColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHeader(isSubmitting),
          const Divider(height: 1, color: HostColors.border),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ..._buildBasicFields(),
                    const SizedBox(height: 12),
                    _buildFeatureChips(),
                    const SizedBox(height: 12),
                    ..._buildPolicyFields(),
                    TextFormField(
                      controller: _descController,
                      maxLines: 3,
                      decoration: _decoration('Mô tả hạng phòng'),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Ảnh hạng phòng ($totalImages/${HostRoomProvider.maxRoomTypeImages})',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: HostColors.inkPrimary,
                          ),
                        ),
                        TextButton.icon(
                          onPressed:
                              isSubmitting ||
                                  totalImages >=
                                      HostRoomProvider.maxRoomTypeImages
                              ? null
                              : _pickImages,
                          icon: const Icon(
                            Icons.add_photo_alternate_outlined,
                            size: 18,
                          ),
                          label: const Text('Thêm ảnh'),
                        ),
                      ],
                    ),
                    if (_existingImages.isNotEmpty || _pickedImages.isNotEmpty)
                      SizedBox(
                        height: 76,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final img in _existingImages)
                              _buildExistingImageThumb(img, imageActionsLocked),
                            for (var i = 0; i < _pickedImages.length; i++)
                              _buildPickedImageThumb(i, isSubmitting),
                          ],
                        ),
                      ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
                      _buildErrorBanner(),
                    ],
                    const SizedBox(height: 16),
                    _buildSubmitButton(isSubmitting),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isSubmitting) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 10, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _isEditing ? 'Chỉnh sửa hạng phòng' : 'Thêm hạng phòng mới',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: HostColors.inkPrimary,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Đóng',
            onPressed: isSubmitting
                ? null
                : () => Navigator.of(context).pop(false),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildBasicFields() {
    return [
      TextFormField(
        controller: _nameController,
        decoration: _decoration(
          'Tên hạng phòng *',
          hint: 'VD: Deluxe Ocean View',
        ),
        validator: (v) => (v == null || v.trim().isEmpty)
            ? 'Vui lòng nhập tên hạng phòng'
            : null,
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              decoration: _decoration('Giá / đêm (VNĐ) *'),
              validator: (v) {
                final parsed = double.tryParse((v ?? '').trim());
                if (parsed == null || parsed <= 0) {
                  return 'Giá > 0';
                }
                return null;
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextFormField(
              controller: _quantityController,
              keyboardType: TextInputType.number,
              decoration: _decoration('Số lượng phòng *'),
              validator: (v) {
                final parsed = int.tryParse((v ?? '').trim());
                if (parsed == null || parsed < 1) {
                  return 'Nhập >= 1';
                }
                return null;
              },
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _maxGuestsController,
              keyboardType: TextInputType.number,
              decoration: _decoration('Khách tối đa *'),
              validator: (v) {
                final parsed = int.tryParse((v ?? '').trim());
                if (parsed == null || parsed < 1) {
                  return 'Nhập >= 1';
                }
                return null;
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextFormField(
              controller: _bedsController,
              keyboardType: TextInputType.number,
              decoration: _decoration('Số giường *'),
              validator: (v) {
                final parsed = int.tryParse((v ?? '').trim());
                if (parsed == null || parsed < 1) {
                  return 'Nhập >= 1';
                }
                return null;
              },
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _bedTypeController,
              decoration: _decoration('Loại giường', hint: 'VD: 1 giường King'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextFormField(
              controller: _areaController,
              keyboardType: TextInputType.number,
              decoration: _decoration('Diện tích (m²)', hint: 'VD: 35'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _viewController,
        decoration: _decoration(
          'Hướng nhìn',
          hint: 'VD: Hướng biển, Hướng phố',
        ),
      ),
    ];
  }

  Widget _buildFeatureChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilterChip(
          label: const Text('Bao gồm bữa sáng'),
          selected: _coBuaSang,
          onSelected: (v) => setState(() => _coBuaSang = v),
          selectedColor: HostColors.brandTint,
        ),
        FilterChip(
          label: const Text('Có ban công'),
          selected: _coBanCong,
          onSelected: (v) => setState(() => _coBanCong = v),
          selectedColor: HostColors.brandTint,
        ),
        FilterChip(
          label: const Text('Có bồn tắm'),
          selected: _coBonTam,
          onSelected: (v) => setState(() => _coBonTam = v),
          selectedColor: HostColors.brandTint,
        ),
        FilterChip(
          label: const Text('Phòng tắm riêng'),
          selected: _phongTamRieng,
          onSelected: (v) => setState(() => _phongTamRieng = v),
          selectedColor: HostColors.brandTint,
        ),
      ],
    );
  }

  List<Widget> _buildPolicyFields() {
    return [
      TextFormField(
        controller: _childSurchargeController,
        keyboardType: TextInputType.number,
        decoration: _decoration('Phụ thu trẻ em 6–11 tuổi (VNĐ/đêm)'),
      ),
      const SizedBox(height: 8),
      Material(
        type: MaterialType.transparency,
        child: SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Cho phép thú cưng',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          value: _choPhepThuCung,
          onChanged: (v) => setState(() => _choPhepThuCung = v),
        ),
      ),
      if (_choPhepThuCung) ...[
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _maxPetsController,
                keyboardType: TextInputType.number,
                decoration: _decoration('Thú cưng tối đa'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                controller: _petSurchargeController,
                keyboardType: TextInputType.number,
                decoration: _decoration('Phụ thu thú cưng (VNĐ/đêm)'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
      ],
      if (_isEditing)
        Material(
          type: MaterialType.transparency,
          child: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Mở bán hạng phòng này',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Tắt nếu muốn tạm ẩn khỏi khách đặt mới.',
              style: TextStyle(fontSize: 12),
            ),
            value: _isActive,
            onChanged: (v) => setState(() => _isActive = v),
          ),
        ),
    ];
  }

  Widget _buildExistingImageThumb(
    RoomTypeImageModel img,
    bool imageActionsLocked,
  ) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Stack(
        children: [
          StaylyNetworkImage(
            imageUrl: img.urlAnh,
            width: 76,
            height: 76,
            borderRadius: BorderRadius.circular(10),
          ),
          Positioned(
            left: 2,
            bottom: 2,
            child: Tooltip(
              message: img.laAnhDaiDien
                  ? 'Ảnh đại diện'
                  : 'Đặt làm ảnh đại diện',
              child: GestureDetector(
                onTap: imageActionsLocked || img.laAnhDaiDien
                    ? null
                    : () => _setPrimaryExistingImage(img),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    img.laAnhDaiDien
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    size: 14,
                    color: img.laAnhDaiDien ? Colors.amber : Colors.white,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: Tooltip(
              message: 'Xóa ảnh',
              child: GestureDetector(
                onTap: imageActionsLocked
                    ? null
                    : () => _deleteExistingImage(img),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPickedImageThumb(int i, bool isSubmitting) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: FutureBuilder<Uint8List>(
              future: _pickedImages[i].readAsBytes(),
              builder: (_, snap) {
                if (!snap.hasData) {
                  return Container(
                    width: 76,
                    height: 76,
                    color: HostColors.neutralTint,
                  );
                }
                return Image.memory(
                  snap.data!,
                  width: 76,
                  height: 76,
                  fit: BoxFit.cover,
                );
              },
            ),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: GestureDetector(
              onTap: isSubmitting
                  ? null
                  : () => setState(() => _pickedImages.removeAt(i)),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: HostColors.dangerTint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        _errorMessage!,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: HostColors.danger,
        ),
      ),
    );
  }

  Widget _buildSubmitButton(bool isSubmitting) {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: FilledButton(
        onPressed: isSubmitting ? null : _submit,
        style: FilledButton.styleFrom(
          backgroundColor: HostColors.brand,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: isSubmitting
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                _isEditing ? 'Lưu thay đổi' : 'Tạo hạng phòng',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
      ),
    );
  }
}
