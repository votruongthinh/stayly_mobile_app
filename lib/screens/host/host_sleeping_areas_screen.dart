import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/host/host_room_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:app_stayly/widgets/room/room_guest_selector.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class HostSleepingAreasScreen extends StatefulWidget {
  const HostSleepingAreasScreen({super.key, required this.roomId});

  final int roomId;

  @override
  State<HostSleepingAreasScreen> createState() =>
      _HostSleepingAreasScreenState();
}

class _EditableArea {
  _EditableArea({
    required String name,
    this.type = SleepingAreaModel.bedroom,
    this.privateBath = false,
    Map<String, int>? beds,
  }) : nameController = TextEditingController(text: name),
       beds = beds ?? <String, int>{};

  factory _EditableArea.fromModel(SleepingAreaModel area) => _EditableArea(
    name: area.tenKhuVuc,
    type: area.loaiKhuVuc,
    privateBath: area.coPhongTamRieng,
    beds: {for (final bed in area.giuong) bed.loaiGiuong: bed.soLuong},
  );

  final TextEditingController nameController;
  String type;
  bool privateBath;
  final Map<String, int> beds;

  SleepingAreaModel toModel() => SleepingAreaModel(
    tenKhuVuc: nameController.text.trim(),
    loaiKhuVuc: type,
    coPhongTamRieng: type == SleepingAreaModel.bedroom && privateBath,
    giuong: [
      for (final bedType in SleepingBedModel.bedTypes)
        if ((beds[bedType] ?? 0) > 0)
          SleepingBedModel(loaiGiuong: bedType, soLuong: beds[bedType]!),
    ],
  );
}

class _HostSleepingAreasScreenState extends State<HostSleepingAreasScreen> {
  static const int _maxAreas = 20;
  static const int _maxBedsPerType = 20;
  static const Map<String, String> _areaTypeLabels = {
    SleepingAreaModel.bedroom: 'Phòng ngủ',
    SleepingAreaModel.livingRoom: 'Phòng khách',
    SleepingAreaModel.other: 'Khu vực khác',
  };

  final List<_EditableArea> _areas = [];
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    for (final area in _areas) {
      area.nameController.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final provider = context.read<HostRoomProvider>();
    if (provider.selectedRoom?.id != widget.roomId) {
      await provider.fetchRoomDetail(widget.roomId);
    }
    if (!mounted) return;
    final room = provider.selectedRoom;
    setState(() {
      if (room != null && room.id == widget.roomId) {
        _areas.addAll(room.khuVucNgu.map(_EditableArea.fromModel));
      }
      _isLoaded = true;
    });
  }

  String _nextName(String type) {
    final base = _areaTypeLabels[type]!;
    final sameType = _areas.where((area) => area.type == type).length;
    // Phòng khách thường chỉ có một nên không đánh số cho khu vực đầu tiên.
    if (type == SleepingAreaModel.livingRoom && sameType == 0) return base;
    return '$base ${sameType + 1}';
  }

  void _addArea(String type) {
    if (_areas.length >= _maxAreas) {
      _showMessage('Tối đa $_maxAreas khu vực ngủ.', isError: true);
      return;
    }
    setState(
      () => _areas.add(_EditableArea(name: _nextName(type), type: type)),
    );
  }

  void _removeArea(int index) {
    setState(() => _areas.removeAt(index).nameController.dispose());
  }

  String? _validate(List<SleepingAreaModel> areas) {
    final names = <String>{};
    for (final area in areas) {
      if (area.tenKhuVuc.isEmpty) return 'Vui lòng đặt tên cho mọi khu vực.';
      if (!names.add(area.tenKhuVuc.toLowerCase())) {
        return 'Tên khu vực bị trùng: "${area.tenKhuVuc}".';
      }
      if (area.giuong.isEmpty) {
        return 'Mỗi khu vực cần ít nhất 1 giường ("${area.tenKhuVuc}").';
      }
    }
    return null;
  }

  Future<void> _save() async {
    final areas = _areas.map((area) => area.toModel()).toList();
    final error = _validate(areas);
    if (error != null) {
      _showMessage(error, isError: true);
      return;
    }
    final provider = context.read<HostRoomProvider>();
    final saved = await provider.saveSleepingAreas(
      roomId: widget.roomId,
      areas: areas,
    );
    if (!mounted) return;
    if (!saved) {
      _showMessage(
        provider.actionErrorMessage ?? 'Không thể lưu bố trí chỗ ngủ.',
        isError: true,
      );
      return;
    }
    _showMessage('Đã lưu bố trí chỗ ngủ.');
    await Navigator.of(context).maybePop();
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showStaylySnackBar(
      message,
      type: isError ? StaylySnackBarType.error : StaylySnackBarType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HostRoomProvider>();
    final room = provider.selectedRoom?.id == widget.roomId
        ? provider.selectedRoom
        : null;

    return Scaffold(
      backgroundColor: HostColors.canvas,
      appBar: const StaylyAppBar(title: 'Sắp xếp chỗ ngủ'),
      body: !_isLoaded
          ? const Center(
              child: CircularProgressIndicator(color: HostColors.brand),
            )
          : room == null
          ? Center(
              child: Text(
                provider.detailErrorMessage ??
                    'Không tải được thông tin chỗ ở.',
              ),
            )
          : room.isHotel
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Chỗ nghỉ đặt theo hạng phòng khai báo loại giường trong từng hạng phòng.',
                textAlign: TextAlign.center,
              ),
            )
          : _buildEditor(room, provider.isSubmitting),
    );
  }

  Widget _buildEditor(RoomModel room, bool isSubmitting) {
    final suggested = _areas.fold<int>(
      0,
      (sum, area) => sum + area.toModel().sleeps,
    );
    final declared = room.khach ?? 0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _CapacitySummary(
          suggested: suggested,
          declared: declared,
          showWarning: _areas.isNotEmpty && declared > suggested,
        ),
        const SizedBox(height: 14),
        if (_areas.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Chưa khai báo khu vực ngủ. Thêm từng phòng ngủ và loại giường để khách biết chính xác nơi mình sẽ ngủ.',
              style: TextStyle(fontSize: 13, color: HostColors.inkSecondary),
            ),
          ),
        for (var i = 0; i < _areas.length; i++) ...[
          _buildAreaCard(i, _areas[i]),
          const SizedBox(height: 12),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => _addArea(SleepingAreaModel.bedroom),
              icon: const Icon(Icons.bed_outlined, size: 18),
              label: const Text('Thêm phòng ngủ'),
            ),
            OutlinedButton.icon(
              onPressed: () => _addArea(SleepingAreaModel.livingRoom),
              icon: const Icon(Icons.weekend_outlined, size: 18),
              label: const Text('Thêm khu vực khác'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 48,
          child: FilledButton(
            onPressed: isSubmitting ? null : _save,
            style: FilledButton.styleFrom(
              backgroundColor: HostColors.brand,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Lưu bố trí chỗ ngủ',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildAreaCard(int index, _EditableArea area) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HostColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HostColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: ValueKey('sleeping_area_name_$index'),
                  controller: area.nameController,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Tên khu vực',
                    counterText: '',
                    isDense: true,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Xóa khu vực',
                onPressed: () => _removeArea(index),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: HostColors.danger,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              for (final entry in _areaTypeLabels.entries)
                ChoiceChip(
                  label: Text(entry.value),
                  selected: area.type == entry.key,
                  onSelected: (_) => setState(() => area.type = entry.key),
                ),
            ],
          ),
          if (area.type == SleepingAreaModel.bedroom)
            Material(
              type: MaterialType.transparency,
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Phòng tắm riêng trong phòng',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                value: area.privateBath,
                onChanged: (value) => setState(() => area.privateBath = value),
              ),
            ),
          const Divider(height: 20),
          for (final bedType in SleepingBedModel.bedTypes)
            _buildBedCounter(area, bedType),
        ],
      ),
    );
  }

  Widget _buildBedCounter(_EditableArea area, String bedType) {
    final name = SleepingBedModel.typeName(bedType);
    final count = area.beds[bedType] ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: GuestCounterRow(
        title: name,
        subtitle: SleepingBedModel.typeSize(bedType) ?? 'Kích thước tùy loại',
        value: count,
        decrementTooltip: 'Bớt ${SleepingBedModel.typeNoun(bedType)}',
        incrementTooltip: 'Thêm ${SleepingBedModel.typeNoun(bedType)}',
        onDecrement: count > 0
            ? () => setState(() {
                if (count == 1) {
                  area.beds.remove(bedType);
                } else {
                  area.beds[bedType] = count - 1;
                }
              })
            : null,
        onIncrement: count < _maxBedsPerType
            ? () => setState(() => area.beds[bedType] = count + 1)
            : null,
      ),
    );
  }
}

class _CapacitySummary extends StatelessWidget {
  const _CapacitySummary({
    required this.suggested,
    required this.declared,
    required this.showWarning,
  });

  final int suggested;
  final int declared;
  final bool showWarning;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HostColors.brandTint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sức chứa gợi ý theo giường: $suggested khách',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: HostColors.inkPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Sức chứa bạn đã khai: $declared khách',
            style: const TextStyle(fontSize: 13, color: HostColors.inkPrimary),
          ),
          const SizedBox(height: 6),
          const Text(
            'Giường đơn, sofa giường, giường phụ tính 1 người; giường đôi, Queen, King, Super King, giường tầng tính 2 người. '
            'Khi đặt phòng, hệ thống vẫn dùng số khách bạn khai ở phần thông tin chỗ ở.',
            style: TextStyle(fontSize: 12, color: HostColors.inkSecondary),
          ),
          if (showWarning) ...[
            const SizedBox(height: 8),
            Text(
              'Số khách đã khai ($declared) nhiều hơn số chỗ ngủ theo giường ($suggested). '
              'Hãy bổ sung giường hoặc kiểm tra lại sức chứa.',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: HostColors.warning,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
