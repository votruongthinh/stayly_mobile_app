import 'dart:async';

import 'package:app_stayly/models/auth/user_model.dart';
import 'package:app_stayly/models/favorite/favorite_model.dart';
import 'package:app_stayly/models/location/location_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/services/favorite_service.dart';
import 'package:app_stayly/services/room_service.dart';
import 'package:flutter/foundation.dart';

class FavoriteProvider extends ChangeNotifier {
  FavoriteProvider({FavoriteService? favoriteService, RoomService? roomService})
    : _favoriteService = favoriteService ?? FavoriteService(),
      _roomService = roomService ?? RoomService();

  final FavoriteService _favoriteService;
  final RoomService _roomService;

  List<FavoriteModel> _favorites = const [];
  final Map<int, int> _favoriteIdByRoomId = {};
  final Set<int> _pendingRoomIds = {};

  List<RoomModel> _catalogRooms = const [];
  List<LocationModel> _catalogLocations = const [];

  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;
  String? _actionErrorMessage;

  int? _activeUserId;
  bool _isUserRole = false;
  int _syncEpoch = 0;

  List<FavoriteModel> get favorites => _favorites;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;
  String? get actionErrorMessage => _actionErrorMessage;
  bool get canUseFavorite => _activeUserId != null && _isUserRole;

  bool isFavorite(int roomId) => _favoriteIdByRoomId.containsKey(roomId);

  int? favoriteIdOf(int roomId) => _favoriteIdByRoomId[roomId];

  bool isPending(int roomId) => _pendingRoomIds.contains(roomId);

  void syncAuthSession({
    required bool isAuthenticated,
    required UserModel? user,
  }) {
    if (!isAuthenticated || user == null || !user.isUser) {
      if (_activeUserId != null ||
          _favorites.isNotEmpty ||
          _favoriteIdByRoomId.isNotEmpty ||
          _hasLoaded) {
        clearFavorites();
      }
      return;
    }

    if (_activeUserId != user.id) {
      _syncEpoch++;
      _activeUserId = user.id;
      _isUserRole = user.isUser;
      _favorites = const [];
      _favoriteIdByRoomId.clear();
      _pendingRoomIds.clear();
      _isLoading = false;
      _hasLoaded = false;
      _errorMessage = null;
      _actionErrorMessage = null;
      unawaited(loadFavorites(forceRefresh: true));
    }
  }

  void syncCatalogData({
    required List<RoomModel> rooms,
    required List<LocationModel> locations,
  }) {
    final changedCatalog =
        !identical(_catalogRooms, rooms) ||
        !identical(_catalogLocations, locations);
    _catalogRooms = rooms;
    _catalogLocations = locations;

    if (!changedCatalog || _favorites.isEmpty) return;

    final enriched = _favorites.map(_enrichFavoriteItem).toList();
    _favorites = List<FavoriteModel>.unmodifiable(enriched);
    notifyListeners();
  }

  void clearFavorites() {
    _syncEpoch++;
    _activeUserId = null;
    _isUserRole = false;
    _favorites = const [];
    _favoriteIdByRoomId.clear();
    _pendingRoomIds.clear();
    _isLoading = false;
    _hasLoaded = false;
    _errorMessage = null;
    _actionErrorMessage = null;
    notifyListeners();
  }

  Future<void> loadFavorites({bool forceRefresh = false}) async {
    if (!canUseFavorite) return;
    if (_isLoading && !forceRefresh) return;
    if (_hasLoaded && !forceRefresh) return;

    final currentEpoch = ++_syncEpoch;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final records = await _favoriteService.getFavorites();
      if (currentEpoch != _syncEpoch) return;

      final sorted = List<FavoriteModel>.of(records)
        ..sort((a, b) => b.id.compareTo(a.id));

      final nextMap = <int, int>{};
      final deduplicated = <FavoriteModel>[];
      for (final item in sorted) {
        if (item.maPhong <= 0 || nextMap.containsKey(item.maPhong)) continue;
        nextMap[item.maPhong] = item.id;
        deduplicated.add(_enrichFavoriteItem(item));
      }

      _favoriteIdByRoomId
        ..clear()
        ..addAll(nextMap);
      _favorites = List<FavoriteModel>.unmodifiable(deduplicated);
      _hasLoaded = true;
      _errorMessage = null;

      unawaited(_hydrateMissingRoomDetails(currentEpoch));
    } on FavoriteException catch (error) {
      if (currentEpoch != _syncEpoch) return;
      _errorMessage = error.message;
    } catch (_) {
      if (currentEpoch != _syncEpoch) return;
      _errorMessage = 'Không thể tải danh sách phòng yêu thích.';
    } finally {
      if (currentEpoch == _syncEpoch) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> addFavorite(int roomId, {RoomModel? room}) async {
    if (roomId <= 0) {
      _actionErrorMessage =
          'Phòng mẫu giao diện không hỗ trợ lưu vào danh sách yêu thích.';
      notifyListeners();
      return false;
    }

    if (!canUseFavorite) {
      _actionErrorMessage =
          'Chỉ tài khoản khách lưu trú (USER) mới có thể sử dụng danh sách yêu thích.';
      notifyListeners();
      return false;
    }

    if (_pendingRoomIds.contains(roomId)) return false;
    if (isFavorite(roomId)) return true;

    final currentEpoch = _syncEpoch;
    final previousFavorites = _favorites;
    final previousMap = Map<int, int>.of(_favoriteIdByRoomId);

    final tempFavoriteId = -roomId;
    final resolvedRoom = _resolveRoomForDisplay(roomId, seedRoom: room);
    final optimisticItem = FavoriteModel(
      id: tempFavoriteId,
      maNguoiDung: _activeUserId ?? 0,
      maPhong: roomId,
      createdAt: DateTime.now(),
      phong: resolvedRoom,
    );

    _pendingRoomIds.add(roomId);
    _actionErrorMessage = null;
    _favoriteIdByRoomId[roomId] = tempFavoriteId;
    _favorites = List<FavoriteModel>.unmodifiable([
      optimisticItem,
      ..._favorites.where((item) => item.maPhong != roomId),
    ]);
    notifyListeners();

    try {
      final created = await _favoriteService.addFavorite(roomId);
      if (currentEpoch != _syncEpoch) return false;

      final realFavoriteId = created.id;
      final mergedItem = _enrichFavoriteItem(
        created.copyWith(maPhong: roomId, phong: created.phong ?? resolvedRoom),
      );

      _favoriteIdByRoomId[roomId] = realFavoriteId;
      _favorites = List<FavoriteModel>.unmodifiable(
        _favorites.map((item) {
          if (item.maPhong == roomId) return mergedItem;
          return item;
        }),
      );

      if (mergedItem.phong == null || mergedItem.phong!.tenViTri == null) {
        unawaited(_fetchAndAttachSingleRoom(roomId, currentEpoch));
      }
      return true;
    } on FavoriteException catch (error) {
      if (currentEpoch != _syncEpoch) return false;

      // Nếu phòng đã tồn tại trên Backend (409 Conflict), đồng bộ lại danh sách để lấy đúng favoriteId
      if (error.statusCode == 409) {
        _pendingRoomIds.remove(roomId);
        await loadFavorites(forceRefresh: true);
        return true;
      }

      _favorites = previousFavorites;
      _favoriteIdByRoomId
        ..clear()
        ..addAll(previousMap);
      _actionErrorMessage = error.message;
      return false;
    } catch (_) {
      if (currentEpoch != _syncEpoch) return false;
      _favorites = previousFavorites;
      _favoriteIdByRoomId
        ..clear()
        ..addAll(previousMap);
      _actionErrorMessage = 'Không thể thêm phòng vào danh sách yêu thích.';
      return false;
    } finally {
      if (currentEpoch == _syncEpoch) {
        _pendingRoomIds.remove(roomId);
        notifyListeners();
      }
    }
  }

  Future<bool> removeFavorite({int? roomId, int? favoriteId}) async {
    int? resolvedRoomId = roomId;
    int? resolvedFavoriteId = favoriteId;

    if (resolvedFavoriteId == null && resolvedRoomId != null) {
      resolvedFavoriteId = _favoriteIdByRoomId[resolvedRoomId];
    }
    if (resolvedRoomId == null && resolvedFavoriteId != null) {
      for (final entry in _favoriteIdByRoomId.entries) {
        if (entry.value == resolvedFavoriteId) {
          resolvedRoomId = entry.key;
          break;
        }
      }
    }

    if (resolvedRoomId == null || resolvedFavoriteId == null) {
      return false;
    }

    if (resolvedFavoriteId <= 0) {
      await loadFavorites(forceRefresh: true);
      resolvedFavoriteId = _favoriteIdByRoomId[resolvedRoomId];
      if (resolvedFavoriteId == null || resolvedFavoriteId <= 0) {
        return false;
      }
    }

    if (_pendingRoomIds.contains(resolvedRoomId)) return false;

    final currentEpoch = _syncEpoch;
    final previousFavorites = _favorites;
    final previousMap = Map<int, int>.of(_favoriteIdByRoomId);

    _pendingRoomIds.add(resolvedRoomId);
    _actionErrorMessage = null;
    _favoriteIdByRoomId.remove(resolvedRoomId);
    _favorites = List<FavoriteModel>.unmodifiable(
      _favorites.where((item) => item.maPhong != resolvedRoomId),
    );
    notifyListeners();

    try {
      await _favoriteService.deleteFavorite(resolvedFavoriteId);
      if (currentEpoch != _syncEpoch) return false;
      return true;
    } on FavoriteException catch (error) {
      if (currentEpoch != _syncEpoch) return false;

      // Nếu bản ghi đã bị xóa trước đó trên Backend (404), giữ nguyên trạng thái đã xóa
      if (error.statusCode == 404) {
        return true;
      }

      _favorites = previousFavorites;
      _favoriteIdByRoomId
        ..clear()
        ..addAll(previousMap);
      _actionErrorMessage = error.message;
      return false;
    } catch (_) {
      if (currentEpoch != _syncEpoch) return false;
      _favorites = previousFavorites;
      _favoriteIdByRoomId
        ..clear()
        ..addAll(previousMap);
      _actionErrorMessage = 'Không thể xóa phòng khỏi danh sách yêu thích.';
      return false;
    } finally {
      if (currentEpoch == _syncEpoch) {
        _pendingRoomIds.remove(resolvedRoomId);
        notifyListeners();
      }
    }
  }

  Future<bool> toggleFavorite(int roomId, {RoomModel? room}) async {
    if (isFavorite(roomId)) {
      return removeFavorite(roomId: roomId);
    }
    return addFavorite(roomId, room: room);
  }

  FavoriteModel _enrichFavoriteItem(FavoriteModel item) {
    final resolvedRoom = _resolveRoomForDisplay(
      item.maPhong,
      seedRoom: item.phong,
    );
    if (resolvedRoom == null) return item;
    return item.copyWith(phong: resolvedRoom);
  }

  RoomModel? _resolveRoomForDisplay(int roomId, {RoomModel? seedRoom}) {
    RoomModel? catalogMatch;
    for (final room in _catalogRooms) {
      if (room.id == roomId) {
        catalogMatch = room;
        break;
      }
    }

    if (seedRoom == null && catalogMatch == null) return null;
    final base = seedRoom ?? catalogMatch!;

    final targetLocationId = base.viTriId > 0
        ? base.viTriId
        : (catalogMatch?.viTriId ?? 0);
    LocationModel? locationMatch;
    if (targetLocationId > 0) {
      for (final loc in _catalogLocations) {
        if (loc.id == targetLocationId) {
          locationMatch = loc;
          break;
        }
      }
    }

    return base.enrichFrom(
      fullRoom: catalogMatch,
      fallbackTenViTri: locationMatch?.tenViTri,
      fallbackTinhThanh: locationMatch?.tinhThanh,
      fallbackQuocGia: locationMatch?.quocGia,
      fallbackHinhAnhViTri: locationMatch?.hinhAnh,
    );
  }

  Future<void> _hydrateMissingRoomDetails(int epoch) async {
    final missingRoomIds = <int>[];
    for (final fav in _favorites) {
      final room = fav.phong;
      if (room == null || (room.tenViTri == null && room.tinhThanh == null)) {
        missingRoomIds.add(fav.maPhong);
      }
    }
    if (missingRoomIds.isEmpty) return;

    for (final roomId in missingRoomIds) {
      if (epoch != _syncEpoch) return;
      await _fetchAndAttachSingleRoom(roomId, epoch);
    }
  }

  Future<void> _fetchAndAttachSingleRoom(int roomId, int epoch) async {
    try {
      final fullRoom = await _roomService.getRoomById(roomId);
      if (epoch != _syncEpoch) return;

      bool updated = false;
      final nextList = _favorites.map((item) {
        if (item.maPhong != roomId) return item;
        updated = true;
        final mergedRoom = item.phong != null
            ? item.phong!.enrichFrom(fullRoom: fullRoom)
            : fullRoom;
        return item.copyWith(phong: mergedRoom);
      }).toList();

      if (updated) {
        _favorites = List<FavoriteModel>.unmodifiable(nextList);
        notifyListeners();
      }
    } catch (_) {
      // Giữ nguyên dữ liệu cơ bản từ bảng Phong nếu gọi chi tiết thất bại.
    }
  }
}
