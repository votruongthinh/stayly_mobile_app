import 'dart:typed_data';

import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/host/host_room_payload.dart';
import 'package:app_stayly/models/location/location_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/host/host_room_provider.dart';
import 'package:app_stayly/providers/location/location_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_confirm_dialog.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

class HostRoomFormScreen extends StatefulWidget {
  const HostRoomFormScreen({super.key, this.roomId});

  final int? roomId;

  bool get isEditing => roomId != null;

  @override
  State<HostRoomFormScreen> createState() => _HostRoomFormScreenState();
}

class _HostRoomFormScreenState extends State<HostRoomFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _childSurchargeController = TextEditingController(text: '0');
  final _petSurchargeController = TextEditingController(text: '0');
  final _descController = TextEditingController();
  final _guestsController = TextEditingController(text: '2');
  final _bedroomsController = TextEditingController(text: '1');
  final _bedsController = TextEditingController(text: '1');
  final _bathroomsController = TextEditingController(text: '1');
  final _maxPetsController = TextEditingController(text: '1');
  final _areaController = TextEditingController();
  final _floorsController = TextEditingController();
  final _floorPositionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  int? _selectedLocationId;
  int? _selectedBusinessTypeId;
  bool _mayGiat = false;
  bool _banLa = false;
  bool _tiVi = true;
  bool _dieuHoa = true;
  bool _wifi = true;
  bool _bep = false;
  bool _doXe = false;
  bool _hoBoi = false;
  bool _hoBoiRieng = false;
  bool _chuNhaOCung = false;
  bool _tuLanh = false;
  bool _dungCuNauAn = false;
  bool _bbq = false;
  bool _khuVuiChoiTreEm = false;
  bool _tienIchTreEm = false;
  bool _phongKhach = false;
  bool _phongAn = false;
  bool _banCong = false;
  bool _sanVuon = false;
  LocationModel? _currentLocation;
  bool _choPhepThuCung = false;

  final List<XFile> _pickedImages = [];
  final List<String> _pickedFingerprints = [];
  List<BusinessTypeModel> _businessTypes = const [];
  bool _isBootstrapping = true;
  String? _bootstrapError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initializeForm());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _childSurchargeController.dispose();
    _petSurchargeController.dispose();
    _descController.dispose();
    _guestsController.dispose();
    _bedroomsController.dispose();
    _bedsController.dispose();
    _bathroomsController.dispose();
    _maxPetsController.dispose();
    _areaController.dispose();
    _floorsController.dispose();
    _floorPositionController.dispose();
    super.dispose();
  }

  Future<void> _initializeForm() async {
    if (!mounted) return;
    setState(() {
      _isBootstrapping = true;
      _bootstrapError = null;
    });

    final roomProvider = Provider.of<HostRoomProvider?>(context, listen: false);
    final locationProvider = Provider.of<LocationProvider?>(
      context,
      listen: false,
    );

    try {
      await locationProvider?.fetchLocations(popular: false);

      RoomModel? existingRoom;
      if (widget.roomId != null && roomProvider != null) {
        await roomProvider.fetchRoomDetail(widget.roomId!);
        final loaded = roomProvider.selectedRoom;
        if (loaded == null || loaded.id != widget.roomId) {
          // Không điền form bằng phòng khác hay giá trị mặc định: lưu lúc này sẽ ghi đè dữ liệu thật.
          if (!mounted) return;
          setState(() {
            _isBootstrapping = false;
            _bootstrapError =
                'Không tải được thông tin phòng: ${roomProvider.detailErrorMessage ?? 'vui lòng thử lại.'}';
          });
          return;
        }
        existingRoom = loaded;
      }

      final typesMap = <int, BusinessTypeModel>{};
      try {
        final businessTypes = roomProvider != null
            ? await roomProvider.fetchBusinessTypes()
            : const <BusinessTypeModel>[];
        for (final type in businessTypes) {
          if (type.id > 0) {
            typesMap[type.id] = type;
          }
        }
      } catch (_) {}

      final seedRoom = existingRoom;
      if (seedRoom != null && seedRoom.loaiHinhId > 0) {
        typesMap.putIfAbsent(
          seedRoom.loaiHinhId,
          () => BusinessTypeModel(
            id: seedRoom.loaiHinhId,
            tenLoai: seedRoom.tenLoaiHinh?.trim().isNotEmpty == true
                ? seedRoom.tenLoaiHinh!.trim()
                : 'Loại hình lưu trú',
            hoTroLoaiPhong: seedRoom.hoTroLoaiPhong,
          ),
        );
      }

      if (typesMap.isEmpty) {
        for (final room in roomProvider?.rooms ?? const <RoomModel>[]) {
          if (room.loaiHinhId > 0) {
            typesMap.putIfAbsent(
              room.loaiHinhId,
              () => BusinessTypeModel(
                id: room.loaiHinhId,
                tenLoai: room.tenLoaiHinh?.trim().isNotEmpty == true
                    ? room.tenLoaiHinh!.trim()
                    : 'Loại hình lưu trú',
                hoTroLoaiPhong: room.hoTroLoaiPhong,
              ),
            );
          }
        }
      }

      final options = typesMap.values.toList()
        ..sort((a, b) => a.id.compareTo(b.id));

      if (!mounted) return;
      if (existingRoom != null) {
        _seedFromRoom(existingRoom);
      }

      setState(() {
        _businessTypes = options;
        if (_selectedBusinessTypeId == null && options.isNotEmpty) {
          _selectedBusinessTypeId = options.first.id;
        }
        final locations =
            locationProvider?.locations ?? const <LocationModel>[];
        if (_selectedLocationId == null && locations.isNotEmpty) {
          _selectedLocationId = locations.first.id;
        }
        _isBootstrapping = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isBootstrapping = false;
        _bootstrapError = 'Không thể khởi tạo dữ liệu biểu mẫu phòng.';
      });
    }
  }

  void _seedFromRoom(RoomModel room) {
    _nameController.text = room.tenPhong;
    _priceController.text = room.giaTien.round().toString();
    _childSurchargeController.text = room.phuThuTreEm.round().toString();
    _petSurchargeController.text = room.phuThuThuCung.round().toString();
    _descController.text = room.moTa ?? '';
    _guestsController.text = (room.khach ?? 1).toString();
    _bedroomsController.text = (room.phongNgu ?? 1).toString();
    _bedsController.text = (room.giuong ?? 1).toString();
    _bathroomsController.text = (room.phongTam ?? 1).toString();
    _selectedLocationId = room.viTriId > 0 ? room.viTriId : null;
    _currentLocation = room.viTriId > 0
        ? LocationModel(
            id: room.viTriId,
            tenViTri: room.tenViTri?.trim().isNotEmpty == true
                ? room.tenViTri!.trim()
                : 'Vị trí hiện tại',
            tinhThanh: room.tinhThanh ?? '',
            quocGia: room.quocGia ?? '',
          )
        : null;
    _selectedBusinessTypeId = room.loaiHinhId > 0 ? room.loaiHinhId : null;
    _mayGiat = room.mayGiat ?? false;
    _banLa = room.banLa ?? false;
    _tiVi = room.tiVi ?? false;
    _dieuHoa = room.dieuHoa ?? false;
    _wifi = room.wifi ?? false;
    _bep = room.bep ?? false;
    _doXe = room.doXe ?? false;
    _hoBoi = room.hoBoi ?? false;
    _hoBoiRieng = room.hoBoiRieng;
    _chuNhaOCung = room.chuNhaOCung;
    _tuLanh = room.tuLanh;
    _dungCuNauAn = room.dungCuNauAn;
    _bbq = room.bbq;
    _khuVuiChoiTreEm = room.khuVuiChoiTreEm;
    _tienIchTreEm = room.tienIchTreEm;
    _phongKhach = room.phongKhach;
    _phongAn = room.phongAn;
    _banCong = room.banCong;
    _sanVuon = room.sanVuon;
    _areaController.text = _formatOptionalNumber(room.dienTich);
    _floorsController.text = room.soTang?.toString() ?? '';
    _floorPositionController.text = room.viTriTang?.toString() ?? '';
    _choPhepThuCung = room.choPhepThuCung;
    _maxPetsController.text =
        (room.soThuCungToiDa > 0 ? room.soThuCungToiDa : 1).toString();
  }

  Future<void> _pickImages(int existingCount) async {
    final remaining =
        HostRoomProvider.maxRoomImages - existingCount - _pickedImages.length;
    if (remaining <= 0) {
      ScaffoldMessenger.of(context).showStaylySnackBar(
        'Phòng đã đạt tối đa ${HostRoomProvider.maxRoomImages} hình ảnh. Vui lòng xóa bớt ảnh cũ trước khi thêm mới.',
        type: StaylySnackBarType.warning,
      );
      return;
    }

    final files = await _picker.pickMultiImage(
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (files.isEmpty || !mounted) return;

    final selection = await HostRoomProvider.filterSelectableImages(
      candidates: files,
      availableSlots: remaining,
      existingFingerprints: _pickedFingerprints.toSet(),
    );
    if (!mounted) return;

    if (selection.acceptedFiles.isNotEmpty) {
      setState(() {
        _pickedImages.addAll(selection.acceptedFiles);
        _pickedFingerprints.addAll(selection.acceptedFingerprints);
      });
    }

    if (selection.hasSkipped) {
      ScaffoldMessenger.of(context).showStaylySnackBar(
        selection.buildSummaryMessage(),
        type: StaylySnackBarType.warning,
      );
    }
  }

  Future<void> _setExistingPrimaryImage(RoomImageModel image) async {
    if (widget.roomId == null) return;
    final provider = context.read<HostRoomProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final success = await provider.setPrimaryImage(
      roomId: widget.roomId!,
      imageId: image.maHinhAnh,
    );
    if (!mounted) return;

    messenger.showStaylySnackBar(
      success
          ? 'Đã đặt làm ảnh đại diện chính.'
          : (provider.actionErrorMessage ?? 'Không thể đặt ảnh đại diện.'),
      type: success ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  Future<void> _confirmAndDeleteExistingImage(RoomImageModel image) async {
    if (widget.roomId == null) return;
    final confirmed = (await StaylyConfirmDialog.show(
      context,
      title: 'Xóa hình ảnh',
      message: image.laAnhDaiDien
          ? 'Đây đang là ảnh đại diện chính của phòng. Nếu xóa, ảnh kế tiếp sẽ trở thành ảnh đại diện.'
          : 'Bạn có chắc chắn muốn xóa hình ảnh này khỏi phòng?',
      confirmLabel: 'Xóa ảnh',
      cancelLabel: 'Hủy',
      isDestructive: true,
    ))?.confirmed;

    if (confirmed != true || !mounted) return;

    final provider = context.read<HostRoomProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final success = await provider.deleteRoomImage(
      roomId: widget.roomId!,
      imageId: image.maHinhAnh,
    );
    if (!mounted) return;

    messenger.showStaylySnackBar(
      success
          ? 'Đã xóa hình ảnh khỏi phòng.'
          : (provider.actionErrorMessage ?? 'Không thể xóa hình ảnh.'),
      type: success ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  Future<void> _openImagesManager() async {
    if (widget.roomId == null) return;
    await context.push('/host/rooms/${widget.roomId}/images');
    if (!mounted) return;
    await Provider.of<HostRoomProvider?>(
      context,
      listen: false,
    )?.fetchRoomDetail(widget.roomId!);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedLocationId == null) {
      _showError('Vui lòng chọn vị trí cho phòng.');
      return;
    }
    if (_selectedBusinessTypeId == null) {
      _showError('Chưa có loại hình kinh doanh khả dụng.');
      return;
    }

    final maxPets = _choPhepThuCung
        ? (int.tryParse(_maxPetsController.text.trim()) ?? 0)
        : 0;
    if (_choPhepThuCung && (maxPets < 1 || maxPets > 255)) {
      _showError('Khi cho phép thú cưng, số lượng tối đa phải từ 1 đến 255.');
      return;
    }

    final childSurcharge =
        num.tryParse(_childSurchargeController.text.trim()) ?? 0;
    final petSurcharge = num.tryParse(_petSurchargeController.text.trim()) ?? 0;

    final isWholeUnit = !_isSelectedHotel;
    final payload = HostRoomPayload(
      tenPhong: _nameController.text.trim(),
      khach: int.parse(_guestsController.text.trim()),
      phongNgu: int.parse(_bedroomsController.text.trim()),
      giuong: int.parse(_bedsController.text.trim()),
      phongTam: int.parse(_bathroomsController.text.trim()),
      moTa: _descController.text.trim(),
      giaTien: num.parse(_priceController.text.trim()),
      phuThuTreEm: childSurcharge < 0 ? 0 : childSurcharge,
      phuThuThuCung: _choPhepThuCung && petSurcharge > 0 ? petSurcharge : 0,
      mayGiat: _mayGiat,
      banLa: _banLa,
      tiVi: _tiVi,
      dieuHoa: _dieuHoa,
      wifi: _wifi,
      bep: _bep,
      doXe: _doXe,
      hoBoi: _hoBoi,
      choPhepThuCung: _choPhepThuCung,
      soThuCungToiDa: maxPets,
      idViTri: _selectedLocationId!,
      loaiHinhId: _selectedBusinessTypeId!,
      // Chỉ gửi đặc điểm đúng loại hình; field không áp dụng gửi trống để xóa dữ liệu cũ.
      dienTich: isWholeUnit
          ? num.tryParse(_areaController.text.trim().replaceAll(',', '.'))
          : null,
      soTang: isWholeUnit && _hasFloorCount
          ? int.tryParse(_floorsController.text.trim())
          : null,
      viTriTang: isWholeUnit && _isSelectedApartment
          ? int.tryParse(_floorPositionController.text.trim())
          : null,
      hoBoiRieng: _hoBoi && _hoBoiRieng,
      chuNhaOCung: _isSelectedHomestay && _chuNhaOCung,
      tuLanh: _tuLanh,
      dungCuNauAn: _dungCuNauAn,
      bbq: _bbq,
      khuVuiChoiTreEm: _khuVuiChoiTreEm,
      tienIchTreEm: _tienIchTreEm,
      phongKhach: isWholeUnit && _phongKhach,
      phongAn: isWholeUnit && _phongAn,
      banCong: isWholeUnit && _banCong,
      sanVuon: isWholeUnit && _sanVuon,
    );

    if (!await _confirmDropRoomTypesIfNeeded()) return;
    if (!mounted) return;

    final provider = context.read<HostRoomProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final result = widget.isEditing
        ? await provider.updateRoom(
            roomId: widget.roomId!,
            payload: payload,
            newImages: _pickedImages,
          )
        : await provider.createRoom(payload: payload, images: _pickedImages);

    if (!mounted) return;

    if (result != null) {
      final isNewHotel = !widget.isEditing && result.isHotel;
      messenger.showStaylySnackBar(
        widget.isEditing
            ? 'Cập nhật phòng thành công.'
            : (isNewHotel
                  ? 'Đã tạo chỗ nghỉ. Hãy thêm các hạng phòng; chỗ nghỉ sẽ mở bán sau khi Quản trị viên duyệt.'
                  : 'Đã tạo phòng. Phòng sẽ hiển thị cho khách sau khi Quản trị viên duyệt.'),
        type: StaylySnackBarType.success,
      );
      if (isNewHotel) {
        context.pushReplacement('/host/rooms/${result.id}/room-types');
      } else if (context.canPop()) {
        context.pop(result);
      } else {
        context.go('/host/rooms/${result.id}');
      }
    } else {
      _showError(
        provider.actionErrorMessage ?? 'Không thể lưu thông tin phòng.',
      );
    }
  }

  /// Backend xóa mềm toàn bộ hạng phòng khi khách sạn đổi sang loại hình không hỗ trợ hạng phòng,
  /// nên phải hỏi host trước. Trả về `true` nếu được phép lưu tiếp.
  Future<bool> _confirmDropRoomTypesIfNeeded() async {
    if (!widget.isEditing || _isSelectedHotel) return true;
    final room = context.read<HostRoomProvider>().selectedRoom;
    if (room == null || room.id != widget.roomId || !room.isHotel) return true;
    final typeCount = room.loaiPhongs.length;
    if (typeCount == 0) return true;

    final confirmed = (await StaylyConfirmDialog.show(
      context,
      title: 'Đổi loại hình kinh doanh?',
      message:
          'Loại hình mới không hỗ trợ hạng phòng. Khi lưu, $typeCount hạng phòng '
          'hiện có (kèm ảnh) sẽ bị xóa và không tự khôi phục nếu đổi lại loại hình có hạng phòng. '
          'Hệ thống sẽ từ chối nếu chỗ nghỉ đang có đơn đặt hoạt động.',
      confirmLabel: 'Đổi và xóa hạng phòng',
      cancelLabel: 'Hủy',
      isDestructive: true,
    ))?.confirmed;
    return confirmed == true;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showStaylySnackBar(message, type: StaylySnackBarType.error);
  }

  bool get _isSelectedHotel {
    for (final item in _businessTypes) {
      if (item.id == _selectedBusinessTypeId) {
        return item.hoTroLoaiPhong;
      }
    }
    return _selectedBusinessTypeId == 4;
  }

  // Mã loại hình theo bảng LoaiHinhKinhDoanh: 1 Apartment, 2 House, 3 Villa, 5 Homestay.
  bool get _isSelectedApartment => _selectedBusinessTypeId == 1;
  bool get _hasFloorCount =>
      _selectedBusinessTypeId == 2 || _selectedBusinessTypeId == 3;
  bool get _isSelectedHomestay => _selectedBusinessTypeId == 5;

  /// Chỗ ở đang sửa đã khai bố trí giường: số phòng ngủ/giường do backend tự tính.
  bool _hasSleepingAreas(HostRoomProvider? provider) {
    final room = provider?.selectedRoom;
    return widget.isEditing &&
        room != null &&
        room.id == widget.roomId &&
        room.khuVucNgu.isNotEmpty;
  }

  static String _formatOptionalNumber(double? value) {
    if (value == null) return '';
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toString();
  }

  String? _optionalRangeValidator(
    String? value, {
    required num min,
    required num max,
    bool integer = true,
  }) {
    final raw = (value ?? '').trim().replaceAll(',', '.');
    if (raw.isEmpty) return null;
    final parsed = integer ? int.tryParse(raw) : num.tryParse(raw);
    if (parsed == null || parsed < min || parsed > max) {
      return 'Nhập số từ $min đến $max';
    }
    return null;
  }

  /// Chỗ nghỉ đặt theo hạng phòng: sức chứa, giường, phòng tắm khai trong từng hạng phòng;
  /// giá & số khách hiển thị cho khách tự đồng bộ từ các hạng phòng đang mở bán.
  Widget _buildRoomTypeCapacitySummary(HostRoomProvider? roomProvider) {
    final room = roomProvider?.selectedRoom;
    final types = widget.isEditing && room?.id == widget.roomId
        ? (roomProvider?.roomTypes ?? const <RoomTypeModel>[])
              .where((t) => t.isActive)
              .toList()
        : const <RoomTypeModel>[];
    final summary = types.isEmpty
        ? 'Chưa có hạng phòng nào đang mở bán'
        : '${types.length} hạng phòng · '
              '${types.fold<int>(0, (sum, t) => sum + t.soLuongPhong)} phòng · '
              'tối đa ${types.map((t) => t.soKhachToiDa).reduce((a, b) => a > b ? a : b)} khách/phòng';
    return _sectionCard(
      title: 'Sức chứa & Kết cấu',
      children: [
        Text(
          summary,
          key: const ValueKey('host_room_type_capacity_summary'),
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: HostColors.inkPrimary,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Số khách tối đa, loại giường, diện tích và số phòng được khai báo trong từng hạng phòng. '
          'Giá và sức chứa hiển thị cho khách tự đồng bộ từ các hạng phòng đang mở bán.',
          style: TextStyle(fontSize: 12.5, color: HostColors.inkSecondary),
        ),
      ],
    );
  }

  Widget _buildSpaceSection(HostRoomProvider? roomProvider) {
    final isWholeUnit = !_isSelectedHotel;
    return _sectionCard(
      title: 'Không gian & đặc điểm',
      children: [
        if (isWholeUnit)
          TextFormField(
            key: const ValueKey('host_room_area_field'),
            controller: _areaController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: _inputDecoration('Diện tích toàn căn (m²)'),
            validator: (v) =>
                _optionalRangeValidator(v, min: 1, max: 99999, integer: false),
          ),
        if (isWholeUnit && _isSelectedApartment) ...[
          const SizedBox(height: 10),
          TextFormField(
            key: const ValueKey('host_room_floor_position_field'),
            controller: _floorPositionController,
            keyboardType: const TextInputType.numberWithOptions(signed: true),
            decoration: _inputDecoration('Căn hộ ở tầng'),
            validator: (v) => _optionalRangeValidator(v, min: -5, max: 200),
          ),
        ],
        if (isWholeUnit && _hasFloorCount) ...[
          const SizedBox(height: 10),
          TextFormField(
            key: const ValueKey('host_room_floors_field'),
            controller: _floorsController,
            keyboardType: TextInputType.number,
            decoration: _inputDecoration('Số tầng của nhà'),
            validator: (v) => _optionalRangeValidator(v, min: 1, max: 100),
          ),
        ],
        if (isWholeUnit) ...[
          const SizedBox(height: 12),
          const Text(
            'Không gian trong chỗ ở',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: HostColors.inkPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _amenityChip('Phòng khách', _phongKhach, (v) => _phongKhach = v),
              _amenityChip('Phòng ăn', _phongAn, (v) => _phongAn = v),
              _amenityChip('Ban công', _banCong, (v) => _banCong = v),
              _amenityChip('Sân vườn', _sanVuon, (v) => _sanVuon = v),
            ],
          ),
        ],
        if (_isSelectedHomestay)
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Chủ nhà sống cùng',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: HostColors.inkPrimary,
                ),
              ),
              subtitle: const Text(
                'Khách sẽ dùng chung một số không gian với gia đình bạn.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: HostColors.inkSecondary,
                ),
              ),
              value: _chuNhaOCung,
              onChanged: (value) => setState(() => _chuNhaOCung = value),
            ),
          ),
        if (isWholeUnit && widget.isEditing && widget.roomId != null) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _openSleepingAreas(roomProvider),
            style: OutlinedButton.styleFrom(
              foregroundColor: HostColors.brand,
              side: const BorderSide(color: HostColors.brand),
            ),
            icon: const Icon(Icons.bed_outlined, size: 18),
            label: const Text('Sắp xếp chỗ ngủ'),
          ),
        ] else if (isWholeUnit) ...[
          const SizedBox(height: 8),
          const Text(
            'Sau khi tạo chỗ ở, bạn có thể khai báo loại giường cho từng phòng ngủ.',
            style: TextStyle(fontSize: 12.5, color: HostColors.inkSecondary),
          ),
        ],
      ],
    );
  }

  Future<void> _openSleepingAreas(HostRoomProvider? provider) async {
    await context.push('/host/rooms/${widget.roomId}/sleeping-areas');
    if (!mounted) return;
    final room = provider?.selectedRoom;
    if (room == null || room.id != widget.roomId) return;
    // Backend đã tính lại số phòng ngủ/giường từ bố trí giường vừa lưu.
    setState(() {
      _bedroomsController.text = (room.phongNgu ?? 0).toString();
      _bedsController.text = (room.giuong ?? 1).toString();
    });
  }

  String? _positiveIntValidator(String? value, {int min = 1}) {
    final parsed = int.tryParse((value ?? '').trim());
    if (parsed == null || parsed < min) {
      return 'Nhập số >= $min';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final roomProvider = Provider.of<HostRoomProvider?>(context);
    final locationProvider = Provider.of<LocationProvider?>(context);
    final loadedLocations =
        locationProvider?.locations ?? const <LocationModel>[];
    // Danh sách địa điểm có thể thiếu vị trí của phòng (ví dụ chỉ có địa điểm phổ biến).
    final current = _currentLocation;
    final locations =
        current != null && !loadedLocations.any((l) => l.id == current.id)
        ? [...loadedLocations, current]
        : loadedLocations;
    final isSubmitting = roomProvider?.isSubmitting ?? false;

    return Scaffold(
      backgroundColor: HostColors.canvas,
      appBar: StaylyAppBar(
        title: widget.isEditing ? 'Chỉnh sửa phòng' : 'Thêm phòng mới',
      ),
      body: _isBootstrapping
          ? const Center(
              child: CircularProgressIndicator(color: HostColors.brand),
            )
          : _bootstrapError != null
          ? _buildBootstrapError()
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                children: [
                  _buildBasicInfoSection(),
                  const SizedBox(height: 14),
                  _buildLocationSection(locations),
                  const SizedBox(height: 14),
                  if (_isSelectedHotel)
                    _buildRoomTypeCapacitySummary(roomProvider)
                  else
                    _buildCapacitySection(roomProvider),
                  if (!_isSelectedHotel || _isSelectedHomestay) ...[
                    const SizedBox(height: 14),
                    _buildSpaceSection(roomProvider),
                  ],
                  const SizedBox(height: 14),
                  _buildAmenitiesSection(),
                  const SizedBox(height: 14),
                  _buildPetPolicySection(),
                  const SizedBox(height: 14),
                  _buildImagesSection(
                    roomProvider: roomProvider,
                    isSubmitting: isSubmitting,
                  ),
                  const SizedBox(height: 20),
                  _buildSubmitButton(isSubmitting),
                ],
              ),
            ),
    );
  }

  Widget _buildBootstrapError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_bootstrapError!),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _initializeForm,
            style: FilledButton.styleFrom(backgroundColor: HostColors.brand),
            child: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }

  Widget _buildBasicInfoSection() {
    return _sectionCard(
      title: 'Thông tin cơ bản',
      children: [
        TextFormField(
          controller: _nameController,
          decoration: _inputDecoration('Tên phòng *'),
          validator: (v) => (v == null || v.trim().isEmpty)
              ? 'Vui lòng nhập tên phòng'
              : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _priceController,
          keyboardType: TextInputType.number,
          decoration: _inputDecoration('Giá mỗi đêm (VNĐ) *'),
          validator: (v) {
            final parsed = num.tryParse((v ?? '').trim());
            if (parsed == null || parsed <= 0) {
              return 'Vui lòng nhập giá tiền lớn hơn 0';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: const ValueKey('host_room_child_surcharge_field'),
          controller: _childSurchargeController,
          keyboardType: TextInputType.number,
          decoration: _inputDecoration(
            'Phụ thu trẻ em 6–11 tuổi (VNĐ/đêm, 0 = miễn phí)',
          ),
          validator: (v) {
            final text = (v ?? '').trim();
            if (text.isEmpty) return null;
            final parsed = num.tryParse(text);
            if (parsed == null || !parsed.isFinite || parsed < 0) {
              return 'Phụ thu phải là số >= 0';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: const ValueKey('host_room_pet_surcharge_field'),
          controller: _petSurchargeController,
          enabled: _choPhepThuCung,
          keyboardType: TextInputType.number,
          decoration: _inputDecoration(
            _choPhepThuCung
                ? 'Phụ thu thú cưng (VNĐ/đêm, 0 = miễn phí)'
                : 'Phụ thu thú cưng (bật cho phép thú cưng bên dưới)',
          ),
          validator: (v) {
            if (!_choPhepThuCung) return null;
            final text = (v ?? '').trim();
            if (text.isEmpty) return null;
            final parsed = num.tryParse(text);
            if (parsed == null || !parsed.isFinite || parsed < 0) {
              return 'Phụ thu phải là số >= 0';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _descController,
          maxLines: 3,
          decoration: _inputDecoration('Mô tả phòng *'),
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'Vui lòng nhập mô tả' : null,
        ),
      ],
    );
  }

  Widget _buildLocationSection(List<LocationModel> locations) {
    return _sectionCard(
      title: 'Vị trí & Loại hình',
      children: [
        DropdownButtonFormField<int>(
          initialValue: locations.any((l) => l.id == _selectedLocationId)
              ? _selectedLocationId
              : null,
          decoration: _inputDecoration('Vị trí *'),
          isExpanded: true,
          items: locations
              .map(
                (loc) => DropdownMenuItem<int>(
                  value: loc.id,
                  child: Text(loc.tenHienThi, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (value) => setState(() => _selectedLocationId = value),
          validator: (v) => v == null ? 'Chọn vị trí' : null,
        ),
        const SizedBox(height: 12),
        if (_businessTypes.isEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: HostColors.warningTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Chưa có danh sách loại hình kinh doanh khả dụng.',
              style: TextStyle(
                fontSize: 12.5,
                color: HostColors.warning,
                fontWeight: FontWeight.w600,
              ),
            ),
          )
        else
          DropdownButtonFormField<int>(
            initialValue:
                _businessTypes.any((t) => t.id == _selectedBusinessTypeId)
                ? _selectedBusinessTypeId
                : null,
            decoration: _inputDecoration('Loại hình kinh doanh *'),
            items: _businessTypes
                .map(
                  (t) => DropdownMenuItem<int>(
                    value: t.id,
                    child: Text(
                      formatAccommodationTypeLabel(
                        rawName: t.tenLoai,
                        categoryId: t.id,
                        fallback: t.tenLoai,
                      ),
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _selectedBusinessTypeId = value),
            validator: (v) => v == null ? 'Chọn loại hình' : null,
          ),
        if (_isSelectedHotel) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: HostColors.brandTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.meeting_room_outlined,
                      size: 18,
                      color: HostColors.brand,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Loại hình này đặt theo hạng phòng (Standard, Deluxe, Suite...). Giá & sức chứa cơ sở sẽ tự đồng bộ từ các hạng phòng đang mở bán.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: HostColors.inkPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (widget.isEditing && widget.roomId != null) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () =>
                        context.push('/host/rooms/${widget.roomId}/room-types'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: HostColors.brand,
                      side: const BorderSide(color: HostColors.brand),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.tune_rounded, size: 16),
                    label: const Text('Quản lý hạng phòng'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCapacitySection(HostRoomProvider? roomProvider) {
    return _sectionCard(
      title: 'Sức chứa & Kết cấu',
      children: [
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _guestsController,
                keyboardType: TextInputType.number,
                decoration: _inputDecoration('Số khách *'),
                validator: (v) => _positiveIntValidator(v),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                controller: _bedroomsController,
                keyboardType: TextInputType.number,
                readOnly: _hasSleepingAreas(roomProvider),
                decoration: _inputDecoration('Phòng ngủ *').copyWith(
                  helperText: _hasSleepingAreas(roomProvider)
                      ? 'Tự tính từ bố trí chỗ ngủ'
                      : null,
                ),
                validator: (v) => _positiveIntValidator(v, min: 0),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _bedsController,
                keyboardType: TextInputType.number,
                readOnly: _hasSleepingAreas(roomProvider),
                decoration: _inputDecoration('Giường *').copyWith(
                  helperText: _hasSleepingAreas(roomProvider)
                      ? 'Tự tính từ bố trí chỗ ngủ'
                      : null,
                ),
                validator: (v) => _positiveIntValidator(v),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                controller: _bathroomsController,
                keyboardType: TextInputType.number,
                decoration: _inputDecoration('Phòng tắm *'),
                validator: (v) => _positiveIntValidator(v),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAmenitiesSection() {
    return _sectionCard(
      title: 'Tiện nghi',
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _amenityChip('Wifi', _wifi, (v) => _wifi = v),
            _amenityChip('Điều hòa', _dieuHoa, (v) => _dieuHoa = v),
            _amenityChip('Tivi', _tiVi, (v) => _tiVi = v),
            _amenityChip('Bếp', _bep, (v) => _bep = v),
            _amenityChip('Máy giặt', _mayGiat, (v) => _mayGiat = v),
            _amenityChip('Đỗ xe', _doXe, (v) => _doXe = v),
            _amenityChip('Hồ bơi', _hoBoi, (v) => _hoBoi = v),
            _amenityChip('Bàn là', _banLa, (v) => _banLa = v),
            _amenityChip('Tủ lạnh', _tuLanh, (v) => _tuLanh = v),
            _amenityChip(
              'Dụng cụ nấu ăn',
              _dungCuNauAn,
              (v) => _dungCuNauAn = v,
            ),
            _amenityChip('Khu BBQ', _bbq, (v) => _bbq = v),
            _amenityChip(
              'Khu vui chơi trẻ em',
              _khuVuiChoiTreEm,
              (v) => _khuVuiChoiTreEm = v,
            ),
            _amenityChip(
              'Nôi, ghế ăn trẻ em',
              _tienIchTreEm,
              (v) => _tienIchTreEm = v,
            ),
          ],
        ),
        if (_hoBoi)
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Hồ bơi riêng',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: HostColors.inkPrimary,
                ),
              ),
              subtitle: const Text(
                'Tắt nếu hồ bơi dùng chung với tòa nhà hoặc khu nghỉ dưỡng.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: HostColors.inkSecondary,
                ),
              ),
              value: _hoBoiRieng,
              onChanged: (value) => setState(() => _hoBoiRieng = value),
            ),
          ),
      ],
    );
  }

  Widget _buildPetPolicySection() {
    return _sectionCard(
      title: 'Chính sách thú cưng',
      children: [
        Material(
          type: MaterialType.transparency,
          child: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Cho phép mang theo thú cưng',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: HostColors.inkPrimary,
              ),
            ),
            subtitle: const Text(
              'Thú cưng không tính vào số lượng khách người tối đa.',
              style: TextStyle(fontSize: 12.5, color: HostColors.inkSecondary),
            ),
            value: _choPhepThuCung,
            onChanged: (value) {
              setState(() {
                _choPhepThuCung = value;
                if (value &&
                    (int.tryParse(_maxPetsController.text.trim()) ?? 0) < 1) {
                  _maxPetsController.text = '1';
                }
                if (!value) {
                  _petSurchargeController.text = '0';
                }
              });
            },
          ),
        ),
        if (_choPhepThuCung) ...[
          const SizedBox(height: 8),
          TextFormField(
            controller: _maxPetsController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Số thú cưng tối đa *',
              hintText: 'Ví dụ: 1 hoặc 2',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (!_choPhepThuCung) return null;
              final parsed = int.tryParse((value ?? '').trim());
              if (parsed == null || parsed < 1 || parsed > 255) {
                return 'Nhập số nguyên từ 1 đến 255';
              }
              return null;
            },
          ),
        ],
      ],
    );
  }

  Widget _buildSubmitButton(bool isSubmitting) {
    return SizedBox(
      height: 48,
      child: FilledButton(
        onPressed: isSubmitting || _businessTypes.isEmpty ? null : _submit,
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
            : Text(
                widget.isEditing ? 'Lưu thay đổi' : 'Tạo phòng',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }

  Widget _buildImagesSection({
    required HostRoomProvider? roomProvider,
    required bool isSubmitting,
  }) {
    final selectedRoom = roomProvider?.selectedRoom;
    final List<RoomImageModel> existingImages;
    if (!widget.isEditing) {
      existingImages = const [];
    } else if (roomProvider != null &&
        roomProvider.selectedRoom?.id == widget.roomId) {
      existingImages = roomProvider.roomImages.isNotEmpty
          ? roomProvider.roomImages
          : (selectedRoom?.danhSachAnhPhong ?? const []);
    } else {
      existingImages = roomProvider?.roomImages ?? const [];
    }

    final existingCount = existingImages.length;
    final totalCount = existingCount + _pickedImages.length;
    final remainingSlots = (HostRoomProvider.maxRoomImages - totalCount).clamp(
      0,
      HostRoomProvider.maxRoomImages,
    );
    final isBusy = isSubmitting || (roomProvider?.isUpdatingImages ?? false);

    return _sectionCard(
      title: 'Hình ảnh phòng ($totalCount/${HostRoomProvider.maxRoomImages})',
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: remainingSlots == 0
                ? HostColors.warningTint
                : HostColors.canvas,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: remainingSlots == 0
                  ? HostColors.warning.withValues(alpha: 0.4)
                  : HostColors.border,
            ),
          ),
          child: Row(
            children: [
              Icon(
                remainingSlots == 0
                    ? Icons.warning_amber_rounded
                    : Icons.photo_library_outlined,
                size: 17,
                color: remainingSlots == 0
                    ? HostColors.warning
                    : HostColors.inkSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.isEditing
                      ? 'Hiện có $existingCount ảnh • Ảnh mới: ${_pickedImages.length} • Còn thêm được $remainingSlots ảnh (tối đa ${HostRoomProvider.maxRoomImages} ảnh/phòng, <= 5 MB/ảnh).'
                      : 'Đã chọn ${_pickedImages.length}/${HostRoomProvider.maxRoomImages} ảnh • Còn thêm được $remainingSlots ảnh (tối đa 5 MB/ảnh).',
                  style: TextStyle(
                    fontSize: 12,
                    color: remainingSlots == 0
                        ? HostColors.warning
                        : HostColors.inkSecondary,
                    fontWeight: remainingSlots == 0
                        ? FontWeight.w600
                        : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (widget.isEditing) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Ảnh hiện có của phòng',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: HostColors.inkPrimary,
                  ),
                ),
              ),
              TextButton(
                onPressed: isBusy ? null : _openImagesManager,
                style: TextButton.styleFrom(
                  foregroundColor: HostColors.brand,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Quản lý thứ tự →',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (existingImages.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              decoration: BoxDecoration(
                color: HostColors.canvas,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: HostColors.border),
              ),
              child: const Text(
                'Phòng hiện chưa có hình ảnh nào.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: HostColors.inkSecondary,
                ),
              ),
            )
          else
            SizedBox(
              height: 126,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: existingImages.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, index) {
                  final image = existingImages[index];
                  return _buildExistingImageTile(image, isBusy: isBusy);
                },
              ),
            ),
        ],
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: isBusy ? null : () => _pickImages(existingCount),
          style: OutlinedButton.styleFrom(
            foregroundColor: HostColors.brand,
            side: BorderSide(
              color: remainingSlots > 0 ? HostColors.brand : HostColors.border,
            ),
          ),
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text(
            widget.isEditing
                ? 'Chọn thêm ảnh mới ($remainingSlots slot trống)'
                : 'Chọn ảnh từ thư viện ($remainingSlots slot trống)',
          ),
        ),
        if (_pickedImages.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 86,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _pickedImages.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final file = _pickedImages[index];
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: FutureBuilder<Uint8List>(
                        future: file.readAsBytes(),
                        builder: (_, snapshot) {
                          if (!snapshot.hasData) {
                            return Container(
                              width: 86,
                              height: 86,
                              color: HostColors.neutralTint,
                            );
                          }
                          return Image.memory(
                            snapshot.data!,
                            width: 86,
                            height: 86,
                            fit: BoxFit.cover,
                          );
                        },
                      ),
                    ),
                    Positioned(
                      left: 4,
                      bottom: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: HostColors.brand,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Mới',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: isBusy
                            ? null
                            : () => setState(() {
                                _pickedImages.removeAt(index);
                                if (index < _pickedFingerprints.length) {
                                  _pickedFingerprints.removeAt(index);
                                }
                              }),
                        child: Container(
                          padding: const EdgeInsets.all(2),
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
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildExistingImageTile(RoomImageModel image, {required bool isBusy}) {
    final uri = Uri.tryParse(image.urlAnh.trim());
    final hasValidUrl =
        uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;

    return SizedBox(
      width: 104,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: image.laAnhDaiDien
                        ? HostColors.brand
                        : HostColors.border,
                    width: image.laAnhDaiDien ? 1.5 : 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: hasValidUrl
                      ? CachedNetworkImage(
                          imageUrl: image.urlAnh.trim(),
                          memCacheWidth: networkImageCacheWidth(context, 104),
                          width: 104,
                          height: 88,
                          fit: BoxFit.cover,
                          placeholder: (_, _) => Container(
                            width: 104,
                            height: 88,
                            color: HostColors.neutralTint,
                          ),
                          errorWidget: (_, _, _) => Container(
                            width: 104,
                            height: 88,
                            color: HostColors.neutralTint,
                            child: const Icon(
                              Icons.broken_image_outlined,
                              color: HostColors.inkSecondary,
                            ),
                          ),
                        )
                      : Container(
                          width: 104,
                          height: 88,
                          color: HostColors.neutralTint,
                          child: const Icon(
                            Icons.image_outlined,
                            color: HostColors.inkSecondary,
                          ),
                        ),
                ),
              ),
              if (image.laAnhDaiDien)
                Positioned(
                  left: 4,
                  bottom: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: HostColors.brand,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Ảnh chính',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 4,
                right: 4,
                child: GestureDetector(
                  onTap: isBusy
                      ? null
                      : () => _confirmAndDeleteExistingImage(image),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (!image.laAnhDaiDien)
            SizedBox(
              height: 26,
              child: OutlinedButton(
                onPressed: isBusy
                    ? null
                    : () => _setExistingPrimaryImage(image),
                style: OutlinedButton.styleFrom(
                  foregroundColor: HostColors.brand,
                  side: const BorderSide(color: HostColors.border),
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Đặt ảnh chính',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
                ),
              ),
            )
          else
            const SizedBox(
              height: 26,
              child: Center(
                child: Text(
                  'Ảnh đại diện',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: HostColors.brand,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sectionCard({required String title, required List<Widget> children}) {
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
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: HostColors.inkPrimary,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _amenityChip(
    String label,
    bool value,
    void Function(bool next) onToggle,
  ) {
    return FilterChip(
      label: Text(label),
      selected: value,
      onSelected: (next) => setState(() => onToggle(next)),
      selectedColor: HostColors.brandTint,
      checkmarkColor: HostColors.brand,
      backgroundColor: HostColors.canvas,
      side: BorderSide(color: value ? HostColors.brand : HostColors.border),
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: value ? FontWeight.w700 : FontWeight.w500,
        color: value ? HostColors.brand : HostColors.inkPrimary,
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(
        fontSize: 13.5,
        color: HostColors.inkSecondary,
      ),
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
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: HostColors.brand),
      ),
    );
  }
}
