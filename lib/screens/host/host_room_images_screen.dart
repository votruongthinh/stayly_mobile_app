import 'package:app_stayly/models/host/host_room_payload.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/host/host_room_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_confirm_dialog.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

class HostRoomImagesScreen extends StatefulWidget {
  const HostRoomImagesScreen({super.key, required this.roomId});

  final int roomId;

  @override
  State<HostRoomImagesScreen> createState() => _HostRoomImagesScreenState();
}

class _HostRoomImagesScreenState extends State<HostRoomImagesScreen> {
  final ImagePicker _picker = ImagePicker();
  List<RoomImageModel>? _reorderingDraft;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<HostRoomProvider?>(
        context,
        listen: false,
      )?.fetchRoomImages(widget.roomId);
    });
  }

  Future<void> _pickAndUploadImages() async {
    final provider = context.read<HostRoomProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final currentCount = _reorderingDraft?.length ?? provider.roomImages.length;
    final remaining = HostRoomProvider.maxRoomImages - currentCount;

    if (remaining <= 0) {
      messenger.showStaylySnackBar(
        'Phòng đã đạt tối đa ${HostRoomProvider.maxRoomImages} hình ảnh. Vui lòng xóa bớt ảnh cũ trước khi thêm mới.',
        type: StaylySnackBarType.warning,
      );
      return;
    }

    final picked = await _picker.pickMultiImage(
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (picked.isEmpty || !mounted) return;

    final selection = await HostRoomProvider.filterSelectableImages(
      candidates: picked,
      availableSlots: remaining,
    );
    if (!mounted) return;

    if (selection.acceptedFiles.isEmpty) {
      messenger.showStaylySnackBar(
        selection.buildSummaryMessage(),
        type: StaylySnackBarType.warning,
      );
      return;
    }

    final success = await provider.addRoomImages(
      roomId: widget.roomId,
      images: selection.acceptedFiles,
    );
    if (!mounted) return;

    setState(() => _reorderingDraft = null);
    final successText = selection.hasSkipped
        ? 'Đã thêm ${selection.acceptedFiles.length} ảnh. ${selection.buildSummaryMessage()}'
        : 'Đã thêm ${selection.acceptedFiles.length} hình ảnh mới.';
    messenger.showStaylySnackBar(
      success
          ? successText
          : (provider.actionErrorMessage ?? 'Không thể tải ảnh lên.'),
      type: success ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  Future<void> _setPrimary(RoomImageModel image) async {
    final provider = context.read<HostRoomProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final success = await provider.setPrimaryImage(
      roomId: widget.roomId,
      imageId: image.maHinhAnh,
    );
    if (!mounted) return;

    setState(() => _reorderingDraft = null);
    messenger.showStaylySnackBar(
      success
          ? 'Đã đặt làm ảnh đại diện chính.'
          : (provider.actionErrorMessage ?? 'Không thể đặt ảnh đại diện.'),
      type: success ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  Future<void> _confirmAndDeleteImage(RoomImageModel image) async {
    final confirmed = (await StaylyConfirmDialog.show(
      context,
      title: 'Xóa hình ảnh',
      message: 'Bạn có chắc chắn muốn xóa hình ảnh này khỏi phòng?',
      confirmLabel: 'Xóa ảnh',
      cancelLabel: 'Hủy',
      isDestructive: true,
    ))?.confirmed;

    if (confirmed != true || !mounted) return;

    final provider = context.read<HostRoomProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final success = await provider.deleteRoomImage(
      roomId: widget.roomId,
      imageId: image.maHinhAnh,
    );
    if (!mounted) return;

    setState(() => _reorderingDraft = null);
    messenger.showStaylySnackBar(
      success
          ? 'Đã xóa hình ảnh.'
          : (provider.actionErrorMessage ?? 'Không thể xóa hình ảnh.'),
      type: success ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  void _moveImage(List<RoomImageModel> current, int index, int delta) {
    final nextIndex = index + delta;
    if (nextIndex < 0 || nextIndex >= current.length) return;
    final list = List<RoomImageModel>.from(current);
    final item = list.removeAt(index);
    list.insert(nextIndex, item);
    setState(() => _reorderingDraft = list);
  }

  Future<void> _saveOrder() async {
    final draft = _reorderingDraft;
    if (draft == null || draft.isEmpty) return;

    final provider = context.read<HostRoomProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final orders = [
      for (var i = 0; i < draft.length; i++)
        RoomImageOrderInput(maHinhAnh: draft[i].maHinhAnh, thuTu: i + 1),
    ];

    final success = await provider.reorderImages(
      roomId: widget.roomId,
      orders: orders,
    );
    if (!mounted) return;

    if (success) {
      setState(() => _reorderingDraft = null);
    }
    messenger.showStaylySnackBar(
      success
          ? 'Đã lưu thứ tự hiển thị ảnh.'
          : (provider.actionErrorMessage ?? 'Không thể lưu thứ tự ảnh.'),
      type: success ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<HostRoomProvider?>(context);
    final images = _reorderingDraft ?? provider?.roomImages ?? const [];
    final isBusy = provider?.isUpdatingImages ?? false;

    return Scaffold(
      backgroundColor: HostColors.canvas,
      appBar: StaylyAppBar(
        title: 'Quản lý hình ảnh',
        actions: [
          if (_reorderingDraft != null)
            TextButton(
              onPressed: isBusy ? null : _saveOrder,
              style: TextButton.styleFrom(foregroundColor: HostColors.brand),
              child: const Text(
                'Lưu thứ tự',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          IconButton(
            tooltip: 'Thêm ảnh',
            icon: const Icon(
              Icons.add_photo_alternate_outlined,
              color: HostColors.brand,
            ),
            onPressed: isBusy ? null : _pickAndUploadImages,
          ),
        ],
      ),
      body: provider == null
          ? const SizedBox.shrink()
          : Column(
              children: [
                if (isBusy)
                  const LinearProgressIndicator(
                    minHeight: 2,
                    color: HostColors.brand,
                  ),
                _ImageLimitBanner(imageCount: images.length),
                Expanded(
                  child: images.isEmpty && !isBusy
                      ? _EmptyImagesView(onUpload: _pickAndUploadImages)
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                          itemCount: images.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, index) {
                            final image = images[index];
                            return _RoomImageTile(
                              image: image,
                              index: index,
                              imageCount: images.length,
                              isBusy: isBusy,
                              onSetPrimary: () => _setPrimary(image),
                              onMove: (delta) =>
                                  _moveImage(images, index, delta),
                              onDelete: () => _confirmAndDeleteImage(image),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

class _ImageLimitBanner extends StatelessWidget {
  const _ImageLimitBanner({required this.imageCount});

  final int imageCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: HostColors.surface,
        border: Border(bottom: BorderSide(color: HostColors.border)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.photo_library_outlined,
            size: 16,
            color: HostColors.inkSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Tổng số ảnh: $imageCount/${HostRoomProvider.maxRoomImages} • Còn thêm được ${(HostRoomProvider.maxRoomImages - imageCount).clamp(0, HostRoomProvider.maxRoomImages)} ảnh (<= 5 MB/ảnh)',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: HostColors.inkSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyImagesView extends StatelessWidget {
  const _EmptyImagesView({required this.onUpload});

  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.photo_library_outlined,
              size: 48,
              color: HostColors.inkSecondary,
            ),
            const SizedBox(height: 12),
            const Text(
              'Phòng chưa có hình ảnh nào',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onUpload,
              style: FilledButton.styleFrom(backgroundColor: HostColors.brand),
              icon: const Icon(Icons.upload_rounded, size: 18),
              label: const Text('Tải ảnh lên'),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoomImageTile extends StatelessWidget {
  const _RoomImageTile({
    required this.image,
    required this.index,
    required this.imageCount,
    required this.isBusy,
    required this.onSetPrimary,
    required this.onMove,
    required this.onDelete,
  });

  final RoomImageModel image;
  final int index;
  final int imageCount;
  final bool isBusy;
  final VoidCallback onSetPrimary;

  /// -1 = lên, 1 = xuống.
  final ValueChanged<int> onMove;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: HostColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: image.laAnhDaiDien ? HostColors.brand : HostColors.border,
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: CachedNetworkImage(
              imageUrl: image.urlAnh,
              memCacheWidth: networkImageCacheWidth(context, 84),
              width: 84,
              height: 84,
              fit: BoxFit.cover,
              placeholder: (_, _) => Container(color: HostColors.neutralTint),
              errorWidget: (_, _, _) => Container(
                color: HostColors.neutralTint,
                child: const Icon(Icons.broken_image),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Ảnh ${index + 1}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: HostColors.inkPrimary,
                      ),
                    ),
                    if (image.laAnhDaiDien) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: HostColors.brandTint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Ảnh đại diện',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: HostColors.brand,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                _ImageActions(
                  showSetPrimary: !image.laAnhDaiDien,
                  canMoveUp: index > 0 && !isBusy,
                  canMoveDown: index < imageCount - 1 && !isBusy,
                  isBusy: isBusy,
                  onSetPrimary: onSetPrimary,
                  onMove: onMove,
                  onDelete: onDelete,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ImageActions extends StatelessWidget {
  const _ImageActions({
    required this.showSetPrimary,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.isBusy,
    required this.onSetPrimary,
    required this.onMove,
    required this.onDelete,
  });

  final bool showSetPrimary;
  final bool canMoveUp;
  final bool canMoveDown;
  final bool isBusy;
  final VoidCallback onSetPrimary;
  final ValueChanged<int> onMove;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        if (showSetPrimary)
          OutlinedButton(
            onPressed: isBusy ? null : onSetPrimary,
            style: OutlinedButton.styleFrom(
              foregroundColor: HostColors.brand,
              side: const BorderSide(color: HostColors.border),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: Size.zero,
            ),
            child: const Text('Đặt ảnh chính', style: TextStyle(fontSize: 12)),
          ),
        IconButton(
          tooltip: 'Lên',
          icon: const Icon(Icons.arrow_upward_rounded, size: 18),
          onPressed: canMoveUp ? () => onMove(-1) : null,
        ),
        IconButton(
          tooltip: 'Xuống',
          icon: const Icon(Icons.arrow_downward_rounded, size: 18),
          onPressed: canMoveDown ? () => onMove(1) : null,
        ),
        IconButton(
          tooltip: 'Xóa ảnh',
          icon: const Icon(
            Icons.delete_outline_rounded,
            size: 19,
            color: HostColors.danger,
          ),
          onPressed: isBusy ? null : onDelete,
        ),
      ],
    );
  }
}
