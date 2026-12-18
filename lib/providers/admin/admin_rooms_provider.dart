import 'package:app_stayly/models/admin/admin_models.dart';
import 'package:app_stayly/models/host/host_room_page.dart';
import 'package:app_stayly/models/location/location_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/admin/admin_provider_helpers.dart';
import 'package:app_stayly/services/location/location_service.dart';
import 'package:app_stayly/services/room_service.dart';
import 'package:flutter/foundation.dart';

class AdminRoomsProvider extends ChangeNotifier with AdminSessionMixin {
  AdminRoomsProvider({
    RoomService? roomService,
    LocationService? locationService,
  }) : _roomService = roomService ?? RoomService(),
       _locationService = locationService ?? LocationService();

  final RoomService _roomService;
  final LocationService _locationService;

  static const int _pageSize = 10;

  List<RoomModel> _rooms = const [];
  int _roomPage = 1;
  int _roomTotalPage = 1;
  String _roomSearch = '';
  String _roomStatusFilter = 'all';
  RoomModel? _selectedRoom;
  bool _isLoadingRooms = false;
  int _roomsRequestId = 0;
  bool _isLoadingRoomDetail = false;
  bool _hasLoadedRooms = false;
  String? _roomsError;

  List<LocationModel> _locations = const [];
  int _locationPage = 1;
  int _locationTotalPage = 1;
  String _locationSearch = '';
  bool _isLoadingLocations = false;
  int _locationsRequestId = 0;
  bool _hasLoadedLocations = false;
  String? _locationsError;

  bool _isSubmitting = false;

  VoidCallback? onDataChanged;

  List<RoomModel> get rooms => _rooms;
  int get roomPage => _roomPage;
  int get roomTotalPage => _roomTotalPage;
  String get roomStatusFilter => _roomStatusFilter;
  RoomModel? get selectedRoom => _selectedRoom;
  bool get isLoadingRooms => _isLoadingRooms;
  bool get isLoadingRoomDetail => _isLoadingRoomDetail;
  bool get hasLoadedRooms => _hasLoadedRooms;
  String? get roomsError => _roomsError;

  List<LocationModel> get locations => _locations;
  int get locationPage => _locationPage;
  int get locationTotalPage => _locationTotalPage;
  bool get isLoadingLocations => _isLoadingLocations;
  bool get hasLoadedLocations => _hasLoadedLocations;
  String? get locationsError => _locationsError;

  bool get isSubmitting => _isSubmitting;

  @override
  void resetAdminState() {
    _rooms = const [];
    _roomPage = 1;
    _roomTotalPage = 1;
    _roomSearch = '';
    _roomStatusFilter = 'all';
    _selectedRoom = null;
    _isLoadingRooms = false;
    _roomsRequestId++;
    _isLoadingRoomDetail = false;
    _hasLoadedRooms = false;
    _roomsError = null;

    _locations = const [];
    _locationPage = 1;
    _locationTotalPage = 1;
    _locationSearch = '';
    _isLoadingLocations = false;
    _locationsRequestId++;
    _hasLoadedLocations = false;
    _locationsError = null;
    _isSubmitting = false;
  }

  Future<void> loadRooms({int? page, bool forceRefresh = false}) async {
    final targetPage = page != null && page == _roomPage + 1 ? page : 1;
    if (_isLoadingRooms && !forceRefresh) return;
    final requestId = ++_roomsRequestId;

    _isLoadingRooms = true;
    _roomsError = null;
    setUnauthorized(false);
    notifyListeners();

    try {
      final HostRoomPage result = await _roomService.getAdminRooms(
        page: targetPage,
        pageSize: _pageSize,
        tenPhong: _roomSearch,
        trangThai: _roomStatusFilter == 'all' ? null : _roomStatusFilter,
      );
      if (requestId != _roomsRequestId) return;
      _rooms = targetPage > 1 ? [..._rooms, ...result.items] : result.items;
      _roomPage = result.page;
      _roomTotalPage = result.totalPage;
      _hasLoadedRooms = true;
    } catch (error) {
      if (requestId != _roomsRequestId) return;
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể tải danh sách phòng quản trị.',
      );
      _roomsError = parsed.message;
      setUnauthorized(parsed.unauthorized);
    } finally {
      if (requestId == _roomsRequestId) {
        _isLoadingRooms = false;
        notifyListeners();
      }
    }
  }

  Future<void> setRoomSearch(String query) async {
    final normalized = query.trim();
    if (_roomSearch == normalized) return;
    _roomSearch = normalized;
    await loadRooms(page: 1, forceRefresh: true);
  }

  Future<void> setRoomStatusFilter(String status) async {
    if (_roomStatusFilter == status) return;
    _roomStatusFilter = status;
    await loadRooms(page: 1, forceRefresh: true);
  }

  Future<void> loadRoomDetail(int roomId) async {
    _isLoadingRoomDetail = true;
    _roomsError = null;
    setUnauthorized(false);
    notifyListeners();

    try {
      _selectedRoom = await _roomService.getAdminRoomById(roomId);
    } catch (error) {
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể tải chi tiết phòng.',
      );
      _roomsError = parsed.message;
      setUnauthorized(parsed.unauthorized);
    } finally {
      _isLoadingRoomDetail = false;
      notifyListeners();
    }
  }

  Future<({bool ok, String message})> approveRoom(int roomId) async {
    if (_isSubmitting) {
      return (ok: false, message: 'Đang xử lý yêu cầu trước đó.');
    }
    _isSubmitting = true;
    notifyListeners();
    try {
      final msg = await _roomService.approveRoomByAdmin(roomId);
      if (_selectedRoom?.id == roomId) {
        await loadRoomDetail(roomId);
      }
      await loadRooms(page: _roomPage, forceRefresh: true);
      onDataChanged?.call();
      return (ok: true, message: msg);
    } catch (error) {
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể duyệt phòng.',
      );
      setUnauthorized(parsed.unauthorized);
      return (ok: false, message: parsed.message);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<({bool ok, String message})> deleteRoom(int roomId) async {
    if (_isSubmitting) {
      return (ok: false, message: 'Đang xử lý yêu cầu trước đó.');
    }
    _isSubmitting = true;
    notifyListeners();
    try {
      await _roomService.deleteRoom(roomId);
      if (_selectedRoom?.id == roomId) {
        _selectedRoom = null;
      }
      final nextPage = (_rooms.length == 1 && _roomPage > 1)
          ? _roomPage - 1
          : _roomPage;
      await loadRooms(page: nextPage, forceRefresh: true);
      onDataChanged?.call();
      return (ok: true, message: 'Đã xóa phòng thành công.');
    } catch (error) {
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể xóa phòng.',
      );
      setUnauthorized(parsed.unauthorized);
      return (ok: false, message: parsed.message);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> loadLocations({int? page, bool forceRefresh = false}) async {
    final targetPage = page != null && page == _locationPage + 1 ? page : 1;
    if (_isLoadingLocations && !forceRefresh) return;
    final requestId = ++_locationsRequestId;

    _isLoadingLocations = true;
    _locationsError = null;
    notifyListeners();

    try {
      final AdminLocationPage result = await _locationService.getAdminLocations(
        page: targetPage,
        pageSize: _pageSize,
        search: _locationSearch,
      );
      if (requestId != _locationsRequestId) return;
      _locations = targetPage > 1
          ? [..._locations, ...result.items]
          : result.items;
      _locationPage = result.page;
      _locationTotalPage = result.totalPage;
      _hasLoadedLocations = true;
    } catch (error) {
      if (requestId != _locationsRequestId) return;
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể tải danh sách địa điểm.',
      );
      _locationsError = parsed.message;
      setUnauthorized(parsed.unauthorized);
    } finally {
      if (requestId == _locationsRequestId) {
        _isLoadingLocations = false;
        notifyListeners();
      }
    }
  }

  Future<void> setLocationSearch(String query) async {
    final normalized = query.trim();
    if (_locationSearch == normalized) return;
    _locationSearch = normalized;
    await loadLocations(page: 1, forceRefresh: true);
  }

  Future<({bool ok, String message})> createLocation({
    required String tenViTri,
    required String tinhThanh,
    required String quocGia,
    double? viDo,
    double? kinhDo,
  }) async {
    if (_isSubmitting) {
      return (ok: false, message: 'Đang xử lý yêu cầu trước đó.');
    }
    _isSubmitting = true;
    notifyListeners();
    try {
      await _locationService.createLocation(
        tenViTri: tenViTri,
        tinhThanh: tinhThanh,
        quocGia: quocGia,
        viDo: viDo,
        kinhDo: kinhDo,
      );
      await loadLocations(page: 1, forceRefresh: true);
      return (ok: true, message: 'Đã thêm địa điểm mới.');
    } catch (error) {
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể thêm địa điểm.',
      );
      setUnauthorized(parsed.unauthorized);
      return (ok: false, message: parsed.message);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<({bool ok, String message})> updateLocation(
    int id, {
    required String tenViTri,
    required String tinhThanh,
    required String quocGia,
    double? viDo,
    double? kinhDo,
  }) async {
    if (_isSubmitting) {
      return (ok: false, message: 'Đang xử lý yêu cầu trước đó.');
    }
    _isSubmitting = true;
    notifyListeners();
    try {
      await _locationService.updateLocation(
        id,
        tenViTri: tenViTri,
        tinhThanh: tinhThanh,
        quocGia: quocGia,
        viDo: viDo,
        kinhDo: kinhDo,
      );
      await loadLocations(page: _locationPage, forceRefresh: true);
      return (ok: true, message: 'Đã cập nhật địa điểm.');
    } catch (error) {
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể cập nhật địa điểm.',
      );
      setUnauthorized(parsed.unauthorized);
      return (ok: false, message: parsed.message);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<({bool ok, String message})> deleteLocation(int id) async {
    if (_isSubmitting) {
      return (ok: false, message: 'Đang xử lý yêu cầu trước đó.');
    }
    _isSubmitting = true;
    notifyListeners();
    try {
      await _locationService.deleteLocation(id);
      final nextPage = (_locations.length == 1 && _locationPage > 1)
          ? _locationPage - 1
          : _locationPage;
      await loadLocations(page: nextPage, forceRefresh: true);
      return (ok: true, message: 'Đã xóa địa điểm.');
    } catch (error) {
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể xóa địa điểm.',
      );
      setUnauthorized(parsed.unauthorized);
      return (ok: false, message: parsed.message);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
