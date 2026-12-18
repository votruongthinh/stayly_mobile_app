import 'package:app_stayly/models/host/host_room_payload.dart';
import 'package:app_stayly/models/host/host_room_type_payload.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/services/room_service.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

class HostRoomProvider extends ChangeNotifier {
  static const int maxRoomImages = RoomService.maxRoomImages;
  static const int maxRoomTypeImages = RoomService.maxRoomTypeImages;

  static Future<RoomImageSelectionResult> filterSelectableImages({
    required List<XFile> candidates,
    required int availableSlots,
    Set<String> existingFingerprints = const {},
  }) {
    return RoomService.filterSelectableImages(
      candidates: candidates,
      availableSlots: availableSlots,
      existingFingerprints: existingFingerprints,
    );
  }

  HostRoomProvider({RoomService? roomService})
    : _roomService = roomService ?? RoomService();

  final RoomService _roomService;

  Future<List<BusinessTypeModel>> fetchBusinessTypes() {
    return _roomService.getBusinessTypes();
  }

  List<RoomModel> _rooms = const [];
  RoomModel? _selectedRoom;
  List<RoomImageModel> _roomImages = const [];
  List<RoomTypeModel> _roomTypes = const [];
  int _totalItem = 0;
  int _totalPage = 0;
  int _page = 1;
  int _pageSize = 10;
  bool _isLoading = false;
  int _listRequestId = 0;

  VoidCallback? onDataChanged;
  bool _isLoadingDetail = false;
  bool _isLoadingRoomTypes = false;
  bool _isSubmitting = false;
  bool _isUpdatingImages = false;
  String? _errorMessage;
  String? _detailErrorMessage;
  String? _actionErrorMessage;
  int? _detailRoomId;
  Future<void>? _detailFuture;

  List<RoomModel> get rooms => _rooms;
  RoomModel? get selectedRoom => _selectedRoom;
  List<RoomImageModel> get roomImages => _roomImages;
  List<RoomTypeModel> get roomTypes => _roomTypes;
  int get totalItem => _totalItem;
  int get totalPage => _totalPage;
  int get page => _page;
  int get pageSize => _pageSize;
  bool get isLoading => _isLoading;
  bool get isLoadingDetail => _isLoadingDetail;
  bool get isLoadingRoomTypes => _isLoadingRoomTypes;
  bool get isSubmitting => _isSubmitting;
  bool get isUpdatingImages => _isUpdatingImages;
  String? get errorMessage => _errorMessage;
  String? get detailErrorMessage => _detailErrorMessage;
  String? get actionErrorMessage => _actionErrorMessage;

  int? _activeUserId;

  void syncAuthSession({required bool isAuthenticated, int? userId}) {
    if (!isAuthenticated || userId == null) {
      if (_activeUserId != null ||
          _rooms.isNotEmpty ||
          _selectedRoom != null ||
          _roomImages.isNotEmpty) {
        clear();
      }
      return;
    }
    if (_activeUserId != userId) {
      clear();
      _activeUserId = userId;
    }
  }

  void clear() {
    _activeUserId = null;
    _listRequestId++;
    _rooms = const [];
    _selectedRoom = null;
    _roomImages = const [];
    _roomTypes = const [];
    _totalItem = 0;
    _totalPage = 0;
    _page = 1;
    _pageSize = 10;
    _isLoading = false;
    _isLoadingDetail = false;
    _isLoadingRoomTypes = false;
    _isSubmitting = false;
    _isUpdatingImages = false;
    _errorMessage = null;
    _detailErrorMessage = null;
    _actionErrorMessage = null;
    notifyListeners();
  }

  Future<void> fetchRooms({
    int page = 1,
    int pageSize = 10,
    String? tenPhong,
    String? trangThai,
  }) async {
    final targetPage = page == _page + 1 ? page : 1;
    final requestId = ++_listRequestId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _roomService.getMyRooms(
        page: targetPage,
        pageSize: pageSize,
        tenPhong: tenPhong,
        trangThai: trangThai,
      );
      // Bộ lọc đã đổi trong lúc chờ -> bỏ kết quả cũ.
      if (requestId != _listRequestId) return;
      _rooms = List<RoomModel>.unmodifiable(
        targetPage > 1 ? [..._rooms, ...result.items] : result.items,
      );
      _totalItem = result.totalItem;
      _totalPage = result.totalPage;
      _page = result.page;
      _pageSize = result.pageSize;
    } on RoomException catch (error) {
      if (requestId == _listRequestId) _errorMessage = error.message;
    } catch (_) {
      if (requestId == _listRequestId) {
        _errorMessage = 'Không thể tải danh sách phòng của Host.';
      }
    } finally {
      if (requestId == _listRequestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Tải chi tiết theo đúng [roomId]: gọi trùng phòng đang tải thì chờ chung,
  /// đổi sang phòng khác thì bỏ kết quả cũ về muộn (tránh form hiện nhầm phòng).
  Future<void> fetchRoomDetail(int roomId) {
    final inFlight = _detailFuture;
    if (_isLoadingDetail && _detailRoomId == roomId && inFlight != null) {
      return inFlight;
    }
    _detailRoomId = roomId;
    return _detailFuture = _loadRoomDetail(roomId);
  }

  Future<void> _loadRoomDetail(int roomId) async {
    bool isStale() => _detailRoomId != roomId;

    _isLoadingDetail = true;
    _detailErrorMessage = null;
    if (_selectedRoom?.id != roomId) {
      _selectedRoom = null;
      _roomImages = const [];
      _roomTypes = const [];
    }
    notifyListeners();
    try {
      final room = await _roomService.getRoomById(roomId);
      var types = const <RoomTypeModel>[];
      if (room.isHotel) {
        try {
          types = await _roomService.getRoomTypes(
            roomId,
            includeInactive: true,
          );
        } catch (_) {
          types = room.loaiPhongs;
        }
      }
      if (isStale()) return;
      _selectedRoom = room;
      _roomImages = List<RoomImageModel>.unmodifiable(room.danhSachAnhPhong);
      _roomTypes = List<RoomTypeModel>.unmodifiable(types);
    } on RoomException catch (error) {
      if (!isStale()) _detailErrorMessage = error.message;
    } catch (_) {
      if (!isStale()) _detailErrorMessage = 'Không thể tải chi tiết phòng.';
    } finally {
      if (!isStale()) {
        _isLoadingDetail = false;
        notifyListeners();
      }
    }
  }

  Future<RoomModel?> createRoom({
    required HostRoomPayload payload,
    List<XFile> images = const [],
  }) async {
    if (_isSubmitting) return null;

    _isSubmitting = true;
    _actionErrorMessage = null;
    notifyListeners();
    try {
      final created = await _roomService.createRoom(
        payload: payload,
        images: images,
      );
      _rooms = List<RoomModel>.unmodifiable([created, ..._rooms]);
      _totalItem += 1;
      _selectedRoom = created;
      _roomImages = List<RoomImageModel>.unmodifiable(created.danhSachAnhPhong);
      onDataChanged?.call();
      return created;
    } on RoomException catch (error) {
      _actionErrorMessage = error.message;
      return null;
    } catch (_) {
      _actionErrorMessage = 'Không thể tạo phòng mới.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<RoomModel?> updateRoom({
    required int roomId,
    required HostRoomPayload payload,
    List<XFile> newImages = const [],
  }) async {
    if (_isSubmitting) return null;

    _isSubmitting = true;
    _actionErrorMessage = null;
    notifyListeners();
    try {
      final updated = await _roomService.updateRoom(
        roomId: roomId,
        payload: payload,
        newImages: newImages,
      );
      _replaceRoomInState(updated);
      onDataChanged?.call();
      return updated;
    } on RoomException catch (error) {
      _actionErrorMessage = error.message;
      return null;
    } catch (_) {
      _actionErrorMessage = 'Không thể cập nhật thông tin phòng.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> deleteRoom(int roomId) async {
    if (_isSubmitting) return false;

    _isSubmitting = true;
    _actionErrorMessage = null;
    notifyListeners();
    try {
      await _roomService.deleteRoom(roomId);
      final nextRooms = _rooms.where((room) => room.id != roomId).toList();
      if (nextRooms.length != _rooms.length) {
        _totalItem = _totalItem > 0 ? _totalItem - 1 : 0;
      }
      _rooms = List<RoomModel>.unmodifiable(nextRooms);
      if (_selectedRoom?.id == roomId) {
        _selectedRoom = null;
        _roomImages = const [];
      }
      onDataChanged?.call();
      return true;
    } on RoomException catch (error) {
      _actionErrorMessage = error.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Không thể xóa phòng.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> fetchRoomImages(int roomId) async {
    if (_isUpdatingImages) return;

    _isUpdatingImages = true;
    _actionErrorMessage = null;
    notifyListeners();
    try {
      final images = await _roomService.getRoomImages(roomId);
      _roomImages = List<RoomImageModel>.unmodifiable(images);
    } on RoomException catch (error) {
      _actionErrorMessage = error.message;
    } catch (_) {
      _actionErrorMessage = 'Không thể tải danh sách hình ảnh phòng.';
    } finally {
      _isUpdatingImages = false;
      notifyListeners();
    }
  }

  Future<bool> addRoomImages({
    required int roomId,
    required List<XFile> images,
  }) async {
    return _runImageMutation(
      fallbackError: 'Không thể tải thêm hình ảnh cho phòng.',
      operation: () async {
        final nextImages = await _roomService.addRoomImages(
          roomId: roomId,
          images: images,
        );
        _roomImages = List<RoomImageModel>.unmodifiable(nextImages);
        await _syncSelectedRoomSilently(roomId);
      },
    );
  }

  Future<bool> setPrimaryImage({
    required int roomId,
    required int imageId,
  }) async {
    return _runImageMutation(
      fallbackError: 'Không thể đặt ảnh đại diện cho phòng.',
      operation: () async {
        await _roomService.setPrimaryRoomImage(
          roomId: roomId,
          imageId: imageId,
        );
        final refreshed = await _roomService.getRoomImages(roomId);
        _roomImages = List<RoomImageModel>.unmodifiable(refreshed);
        await _syncSelectedRoomSilently(roomId);
      },
    );
  }

  Future<bool> reorderImages({
    required int roomId,
    required List<RoomImageOrderInput> orders,
  }) async {
    return _runImageMutation(
      fallbackError: 'Không thể cập nhật thứ tự ảnh phòng.',
      operation: () async {
        final reordered = await _roomService.updateRoomImagesOrder(
          roomId: roomId,
          orders: orders,
        );
        _roomImages = List<RoomImageModel>.unmodifiable(reordered);
        await _syncSelectedRoomSilently(roomId);
      },
    );
  }

  Future<bool> deleteRoomImage({
    required int roomId,
    required int imageId,
  }) async {
    return _runImageMutation(
      fallbackError: 'Không thể xóa hình ảnh khỏi phòng.',
      operation: () async {
        await _roomService.deleteRoomImage(roomId: roomId, imageId: imageId);
        final refreshed = await _roomService.getRoomImages(roomId);
        _roomImages = List<RoomImageModel>.unmodifiable(refreshed);
        await _syncSelectedRoomSilently(roomId);
      },
    );
  }

  Future<void> fetchRoomTypes(int roomId, {bool includeInactive = true}) async {
    if (_isLoadingRoomTypes) return;
    _isLoadingRoomTypes = true;
    _actionErrorMessage = null;
    notifyListeners();
    try {
      final types = await _roomService.getRoomTypes(
        roomId,
        includeInactive: includeInactive,
      );
      _roomTypes = List<RoomTypeModel>.unmodifiable(types);
    } on RoomException catch (error) {
      _actionErrorMessage = error.message;
    } catch (_) {
      _actionErrorMessage = 'Không thể tải danh sách hạng phòng.';
    } finally {
      _isLoadingRoomTypes = false;
      notifyListeners();
    }
  }

  Future<bool> saveSleepingAreas({
    required int roomId,
    required List<SleepingAreaModel> areas,
  }) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    _actionErrorMessage = null;
    notifyListeners();
    try {
      await _roomService.replaceSleepingAreas(roomId: roomId, areas: areas);
      await _syncSelectedRoomSilently(roomId);
      return true;
    } on RoomException catch (error) {
      _actionErrorMessage = error.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Không thể lưu bố trí chỗ ngủ.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<RoomTypeModel?> createRoomType({
    required int roomId,
    required HostRoomTypePayload payload,
    List<XFile> images = const [],
  }) async {
    if (_isSubmitting) return null;
    _isSubmitting = true;
    _actionErrorMessage = null;
    notifyListeners();
    try {
      final created = await _roomService.createRoomType(
        roomId: roomId,
        payload: payload,
        images: images,
      );
      final refreshed = await _roomService.getRoomTypes(
        roomId,
        includeInactive: true,
      );
      _roomTypes = List<RoomTypeModel>.unmodifiable(refreshed);
      await _syncSelectedRoomSilently(roomId);
      return created;
    } on RoomException catch (error) {
      _actionErrorMessage = error.message;
      return null;
    } catch (_) {
      _actionErrorMessage = 'Không thể tạo hạng phòng mới.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<RoomTypeModel?> updateRoomType({
    required int roomId,
    required int roomTypeId,
    required HostRoomTypePayload payload,
    List<XFile> newImages = const [],
  }) async {
    if (_isSubmitting) return null;
    _isSubmitting = true;
    _actionErrorMessage = null;
    notifyListeners();
    try {
      final updated = await _roomService.updateRoomType(
        roomId: roomId,
        roomTypeId: roomTypeId,
        payload: payload,
        newImages: newImages,
      );
      final refreshed = await _roomService.getRoomTypes(
        roomId,
        includeInactive: true,
      );
      _roomTypes = List<RoomTypeModel>.unmodifiable(refreshed);
      await _syncSelectedRoomSilently(roomId);
      return updated;
    } on RoomException catch (error) {
      _actionErrorMessage = error.message;
      return null;
    } catch (_) {
      _actionErrorMessage = 'Không thể cập nhật hạng phòng.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> deleteRoomType({
    required int roomId,
    required int roomTypeId,
  }) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    _actionErrorMessage = null;
    notifyListeners();
    try {
      await _roomService.deleteRoomType(roomId: roomId, roomTypeId: roomTypeId);
      _roomTypes = List<RoomTypeModel>.unmodifiable(
        _roomTypes.where((rt) => rt.id != roomTypeId),
      );
      await _syncSelectedRoomSilently(roomId);
      return true;
    } on RoomException catch (error) {
      _actionErrorMessage = error.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Không thể xóa hạng phòng.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> deleteRoomTypeImage({
    required int roomId,
    required int roomTypeId,
    required int imageId,
  }) {
    return _runRoomTypeImageMutation(
      roomId: roomId,
      fallbackError: 'Không thể xóa ảnh hạng phòng.',
      action: () => _roomService.deleteRoomTypeImage(
        roomId: roomId,
        roomTypeId: roomTypeId,
        imageId: imageId,
      ),
    );
  }

  Future<bool> setPrimaryRoomTypeImage({
    required int roomId,
    required int roomTypeId,
    required int imageId,
  }) {
    return _runRoomTypeImageMutation(
      roomId: roomId,
      fallbackError: 'Không thể đặt ảnh đại diện cho hạng phòng.',
      action: () => _roomService.setPrimaryRoomTypeImage(
        roomId: roomId,
        roomTypeId: roomTypeId,
        imageId: imageId,
      ),
    );
  }

  /// Chạy thao tác ảnh hạng phòng rồi tải lại danh sách hạng phòng để ảnh bìa và thứ tự khớp backend.
  Future<bool> _runRoomTypeImageMutation({
    required int roomId,
    required String fallbackError,
    required Future<void> Function() action,
  }) async {
    if (_isUpdatingImages) return false;
    _isUpdatingImages = true;
    _actionErrorMessage = null;
    notifyListeners();
    try {
      await action();
      final refreshed = await _roomService.getRoomTypes(
        roomId,
        includeInactive: true,
      );
      _roomTypes = List<RoomTypeModel>.unmodifiable(refreshed);
      await _syncSelectedRoomSilently(roomId);
      return true;
    } on RoomException catch (error) {
      _actionErrorMessage = error.message;
      return false;
    } catch (_) {
      _actionErrorMessage = fallbackError;
      return false;
    } finally {
      _isUpdatingImages = false;
      notifyListeners();
    }
  }

  Future<bool> _runImageMutation({
    required String fallbackError,
    required Future<void> Function() operation,
  }) async {
    if (_isUpdatingImages) return false;

    _isUpdatingImages = true;
    _actionErrorMessage = null;
    notifyListeners();
    try {
      await operation();
      return true;
    } on RoomException catch (error) {
      _actionErrorMessage = error.message;
      return false;
    } catch (_) {
      _actionErrorMessage = fallbackError;
      return false;
    } finally {
      _isUpdatingImages = false;
      notifyListeners();
    }
  }

  Future<void> _syncSelectedRoomSilently(int roomId) async {
    try {
      final refreshedRoom = await _roomService.getRoomById(roomId);
      _replaceRoomInState(refreshedRoom);
    } catch (_) {
      // Giữ danh sách ảnh vừa cập nhật dù đồng bộ chi tiết phòng thất bại tạm thời.
    }
  }

  void _replaceRoomInState(RoomModel updated) {
    _rooms = List<RoomModel>.unmodifiable(
      _rooms.map((room) => room.id == updated.id ? updated : room),
    );
    if (_selectedRoom?.id == updated.id) {
      _selectedRoom = updated;
      _roomImages = List<RoomImageModel>.unmodifiable(updated.danhSachAnhPhong);
    }
  }
}
