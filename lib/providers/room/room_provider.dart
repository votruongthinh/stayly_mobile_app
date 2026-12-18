import 'package:app_stayly/core/utils/local_storage.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/models/room/room_search_query.dart';
import 'package:app_stayly/services/room_service.dart';
import 'package:flutter/foundation.dart';

export 'package:app_stayly/models/room/room_search_query.dart';

@immutable
class RecentSearchEntry {
  const RecentSearchEntry({
    required this.id,
    required this.query,
    this.viTriId,
    this.checkIn,
    this.checkOut,
    this.rooms = 1,
    this.adults = 1,
    this.children = 0,
    this.childrenAges = const [],
    this.pets = 0,
    required this.savedAt,
  });

  final String id;
  final String query;
  final int? viTriId;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final int rooms;
  final int adults;
  final int children;
  final List<int> childrenAges;
  final int pets;
  final DateTime savedAt;

  bool get hasDateRange => checkIn != null && checkOut != null;

  String get subtitle {
    final parts = <String>[];
    if (hasDateRange) {
      String shortDate(DateTime d) =>
          '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
      final nights = checkOut!.difference(checkIn!).inDays;
      final nightText = nights > 0 ? ' ($nights đêm)' : '';
      parts.add('${shortDate(checkIn!)} – ${shortDate(checkOut!)}$nightText');
    }
    final totalGuests = adults + children;
    final guestParts = <String>[
      if (rooms > 1) '$rooms phòng',
      '$totalGuests khách',
      if (pets > 0) '$pets thú cưng',
    ];
    if (guestParts.isNotEmpty) {
      parts.add(guestParts.join(', '));
    }
    return parts.join(' · ');
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'query': query,
    'viTriId': viTriId,
    'checkIn': checkIn?.toIso8601String(),
    'checkOut': checkOut?.toIso8601String(),
    'rooms': rooms,
    'adults': adults,
    'children': children,
    'childrenAges': childrenAges,
    'pets': pets,
    'savedAt': savedAt.toIso8601String(),
  };

  factory RecentSearchEntry.fromJson(Map<String, dynamic> json) {
    final rawAges = json['childrenAges'];
    final ages = rawAges is List
        ? rawAges
              .map((e) => e is num ? e.toInt() : int.tryParse('$e'))
              .whereType<int>()
              .map((age) => age.clamp(0, 17))
              .toList(growable: false)
        : const <int>[];
    final checkIn = json['checkIn'] is String
        ? DateTime.tryParse(json['checkIn'] as String)
        : null;
    final checkOut = json['checkOut'] is String
        ? DateTime.tryParse(json['checkOut'] as String)
        : null;
    final parsedViTriId = json['viTriId'] is num
        ? (json['viTriId'] as num).toInt()
        : int.tryParse('${json['viTriId'] ?? ''}');
    final parsedQuery = (json['query'] ?? '').toString().trim();
    final parsedId = (json['id'] ?? '').toString().trim();
    return RecentSearchEntry(
      id: parsedId.isNotEmpty
          ? parsedId
          : 'loc:${parsedViTriId ?? ''}|q:${parsedQuery.toLowerCase()}',
      query: parsedQuery,
      viTriId: parsedViTriId,
      checkIn: checkIn,
      checkOut: checkOut,
      rooms: ((json['rooms'] as num?)?.toInt() ?? 1).clamp(1, 10),
      adults: ((json['adults'] as num?)?.toInt() ?? 1).clamp(1, 20),
      children: ((json['children'] as num?)?.toInt() ?? 0).clamp(0, 10),
      childrenAges: ages,
      pets: ((json['pets'] as num?)?.toInt() ?? 0).clamp(0, 5),
      savedAt:
          (json['savedAt'] is String
              ? DateTime.tryParse(json['savedAt'] as String)
              : null) ??
          DateTime.now(),
    );
  }
}

class RoomProvider extends ChangeNotifier {
  RoomProvider({RoomService? roomService})
    : _roomService = roomService ?? RoomService();

  static const int maxRecentSearches = 6;

  final RoomService _roomService;

  List<RoomModel> _rooms = const [];
  List<RoomModel> _popularRooms = const [];
  List<RoomModel> _featuredHomeRooms = const [];
  List<BusinessTypeModel> _businessTypes = const [];
  List<RoomModel> _searchSuggestions = const [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isLoadingFeaturedHome = false;
  bool _hasLoadedFeaturedHome = false;
  String? _featuredHomeError;
  bool _isLoadingBusinessTypes = false;
  bool _isSearchingSuggestions = false;
  String _searchSuggestionsKeyword = '';
  int _suggestionRequestId = 0;
  String? _errorMessage;
  bool _hasLoaded = false;
  int _currentPage = 1;
  int _totalPage = 1;
  int _totalItem = 0;
  RoomSearchQuery _activeQuery = const RoomSearchQuery();

  final Map<int, RoomModel> _roomDetailsCache = {};
  RoomModel? _selectedRoom;
  bool _isLoadingDetail = false;
  String? _detailErrorMessage;

  // State riêng cho màn hình Kết quả tìm kiếm để không ghi đè danh sách Trang chủ.
  List<RoomModel> _searchResults = const [];
  bool _isLoadingSearchResults = false;
  bool _isLoadingMoreSearchResults = false;
  bool _hasLoadedSearchResults = false;
  String? _searchResultsError;
  int _searchResultsPage = 1;
  int _searchResultsTotalPage = 1;
  int _searchResultsTotalItem = 0;
  RoomSearchQuery _activeSearchQuery = const RoomSearchQuery();
  int _searchRequestEpoch = 0;
  int _roomsRequestEpoch = 0;
  int _detailRequestEpoch = 0;

  List<RecentSearchEntry> _recentSearches = const [];
  bool _hasLoadedRecentSearches = false;

  // State riêng cho màn hình bản đồ để không ghi đè danh sách/bộ lọc ở Home.
  List<RoomModel> _mapRooms = const [];
  bool _isLoadingMap = false;
  bool _hasLoadedMap = false;
  String? _mapErrorMessage;
  String? _mapQueryKey;

  List<RoomModel> get rooms => _rooms;
  List<RoomModel> get featuredHomeRooms => _featuredHomeRooms;
  bool get isLoadingFeaturedHome => _isLoadingFeaturedHome;
  String? get featuredHomeError => _featuredHomeError;
  List<BusinessTypeModel> get businessTypes => _businessTypes;
  List<RoomModel> get searchSuggestions => _searchSuggestions;
  bool get isLoading => _isLoading;
  bool get isSearchingSuggestions => _isSearchingSuggestions;

  String get searchSuggestionsKeyword => _searchSuggestionsKeyword;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;
  bool get hasLoaded => _hasLoaded;
  int get currentPage => _currentPage;
  int get totalPage => _totalPage;
  int get totalItem => _totalItem;
  bool get hasMore => _currentPage < _totalPage;

  RoomModel? get selectedRoom => _selectedRoom;
  bool get isLoadingDetail => _isLoadingDetail;
  String? get detailErrorMessage => _detailErrorMessage;

  List<RoomModel> get searchResults => _searchResults;
  bool get isLoadingSearchResults => _isLoadingSearchResults;
  bool get isLoadingMoreSearchResults => _isLoadingMoreSearchResults;
  String? get searchResultsError => _searchResultsError;
  int get searchResultsTotalItem => _searchResultsTotalItem;
  bool get hasMoreSearchResults => _searchResultsPage < _searchResultsTotalPage;
  RoomSearchQuery get activeSearchQuery => _activeSearchQuery;

  List<RecentSearchEntry> get recentSearches => _recentSearches;

  List<RoomModel> get mapRooms => _mapRooms;
  bool get isLoadingMap => _isLoadingMap;
  bool get hasLoadedMap => _hasLoadedMap;
  String? get mapErrorMessage => _mapErrorMessage;

  Future<void> loadRecentSearches({bool forceRefresh = false}) async {
    if (_hasLoadedRecentSearches && !forceRefresh) return;
    final raw = await readRecentSearches();
    _recentSearches = List<RecentSearchEntry>.unmodifiable(
      raw
          .map(RecentSearchEntry.fromJson)
          .where((item) => item.query.isNotEmpty)
          .take(maxRecentSearches),
    );
    _hasLoadedRecentSearches = true;
    notifyListeners();
  }

  Future<void> addRecentSearch(RecentSearchEntry entry) async {
    final trimmed = entry.query.trim();
    if (trimmed.isEmpty) return;
    final deduped = [
      entry,
      ..._recentSearches.where(
        (existing) =>
            existing.id != entry.id &&
            existing.query.toLowerCase() != trimmed.toLowerCase(),
      ),
    ].take(maxRecentSearches).toList(growable: false);
    _recentSearches = List<RecentSearchEntry>.unmodifiable(deduped);
    _hasLoadedRecentSearches = true;
    notifyListeners();
    await saveRecentSearches(
      _recentSearches.map((e) => e.toJson()).toList(growable: false),
    );
  }

  Future<void> removeRecentSearch(String id) async {
    final next = _recentSearches
        .where((item) => item.id != id)
        .toList(growable: false);
    if (next.length == _recentSearches.length) return;
    _recentSearches = List<RecentSearchEntry>.unmodifiable(next);
    notifyListeners();
    await saveRecentSearches(
      _recentSearches.map((e) => e.toJson()).toList(growable: false),
    );
  }

  Future<void> clearRecentSearches() async {
    if (_recentSearches.isEmpty) return;
    _recentSearches = const [];
    notifyListeners();
    await clearRecentSearchesStorage();
  }

  Future<void> fetchSearchResults({
    RoomSearchQuery? query,
    bool forceRefresh = false,
    bool loadMore = false,
  }) async {
    final targetQuery = query ?? _activeSearchQuery;

    if (loadMore) {
      if (_isLoadingSearchResults ||
          _isLoadingMoreSearchResults ||
          !hasMoreSearchResults) {
        return;
      }
      final epoch = _searchRequestEpoch;
      _isLoadingMoreSearchResults = true;
      _searchResultsError = null;
      notifyListeners();

      final nextPage = _searchResultsPage + 1;
      try {
        final result = await _roomService.searchRoomsPage(
          targetQuery,
          page: nextPage,
        );
        if (epoch != _searchRequestEpoch) return;
        final existingIds = _searchResults.map((e) => e.id).toSet();
        final merged = [
          ..._searchResults,
          ...result.items.where((item) => !existingIds.contains(item.id)),
        ];
        _searchResults = List<RoomModel>.unmodifiable(merged);
        _searchResultsPage = result.page;
        _searchResultsTotalPage = result.totalPage;
        _searchResultsTotalItem = result.totalItem;
      } on RoomException catch (error) {
        if (epoch == _searchRequestEpoch) _searchResultsError = error.message;
      } catch (_) {
        if (epoch == _searchRequestEpoch) {
          _searchResultsError = 'Đã xảy ra lỗi khi tải thêm kết quả tìm kiếm.';
        }
      } finally {
        if (epoch == _searchRequestEpoch) {
          _isLoadingMoreSearchResults = false;
          notifyListeners();
        }
      }
      return;
    }

    final isSameQuery = targetQuery.cacheKey == _activeSearchQuery.cacheKey;
    if (_isLoadingSearchResults && isSameQuery && !forceRefresh) return;
    if (_hasLoadedSearchResults && isSameQuery && !forceRefresh) {
      _activeSearchQuery = targetQuery;
      notifyListeners();
      return;
    }

    final epoch = ++_searchRequestEpoch;
    // Lượt tải thêm của query cũ (nếu đang chạy) sẽ không tự hạ cờ nữa.
    _isLoadingMoreSearchResults = false;
    _activeSearchQuery = targetQuery;
    _isLoadingSearchResults = true;
    _searchResultsError = null;
    if (!isSameQuery) {
      _searchResults = const [];
      _searchResultsPage = 1;
      _searchResultsTotalPage = 1;
      _searchResultsTotalItem = 0;
    }
    notifyListeners();

    try {
      final result = await _roomService.searchRoomsPage(targetQuery, page: 1);
      if (epoch != _searchRequestEpoch) return;
      _searchResults = List<RoomModel>.unmodifiable(result.items);
      _searchResultsPage = result.page;
      _searchResultsTotalPage = result.totalPage;
      _searchResultsTotalItem = result.totalItem;
      _hasLoadedSearchResults = true;
    } on RoomException catch (error) {
      if (epoch == _searchRequestEpoch) _searchResultsError = error.message;
    } catch (_) {
      if (epoch == _searchRequestEpoch) {
        _searchResultsError = 'Đã xảy ra lỗi khi tìm kiếm phòng.';
      }
    } finally {
      if (epoch == _searchRequestEpoch) {
        _isLoadingSearchResults = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMoreSearchResults() => fetchSearchResults(loadMore: true);

  Future<void> fetchMapRooms(
    RoomSearchQuery query, {
    bool forceRefresh = false,
  }) async {
    final key = query.cacheKey;
    final isSameQuery = _mapQueryKey == key;
    if (_isLoadingMap && isSameQuery) return;
    if (_hasLoadedMap && isSameQuery && !forceRefresh) return;

    if (!isSameQuery) {
      _mapRooms = const [];
      _hasLoadedMap = false;
    }
    _mapQueryKey = key;
    _isLoadingMap = true;
    _mapErrorMessage = null;
    notifyListeners();

    try {
      final result = await _roomService.searchRoomsPage(
        query,
        page: 1,
        pageSize: 100,
      );
      if (_mapQueryKey != key) return;
      _mapRooms = List<RoomModel>.unmodifiable(result.items);
      _hasLoadedMap = true;
    } on RoomException catch (error) {
      if (_mapQueryKey == key) _mapErrorMessage = error.message;
    } catch (_) {
      if (_mapQueryKey == key) {
        _mapErrorMessage = 'Đã xảy ra lỗi khi tải phòng trên bản đồ.';
      }
    } finally {
      if (_mapQueryKey == key) {
        _isLoadingMap = false;
        notifyListeners();
      }
    }
  }

  Future<void> fetchRooms({
    bool forceRefresh = false,
    RoomSearchQuery? query,
    bool loadMore = false,
  }) async {
    final targetQuery = query ?? _activeQuery;

    if (loadMore) {
      if (_isLoading || _isLoadingMore || !hasMore) return;
      final epoch = _roomsRequestEpoch;
      _isLoadingMore = true;
      _errorMessage = null;
      notifyListeners();

      final nextPage = _currentPage + 1;
      try {
        final result = await _roomService.searchRoomsPage(
          targetQuery,
          page: nextPage,
        );
        if (epoch != _roomsRequestEpoch) return;
        final existingIds = _rooms.map((e) => e.id).toSet();
        final merged = [
          ..._rooms,
          ...result.items.where((item) => !existingIds.contains(item.id)),
        ];
        _rooms = List<RoomModel>.unmodifiable(merged);
        _currentPage = result.page;
        _totalPage = result.totalPage;
        _totalItem = result.totalItem;
      } on RoomException catch (error) {
        if (epoch == _roomsRequestEpoch) _errorMessage = error.message;
      } catch (_) {
        if (epoch == _roomsRequestEpoch) {
          _errorMessage = 'Đã xảy ra lỗi khi tải thêm danh sách phòng.';
        }
      } finally {
        if (epoch == _roomsRequestEpoch) {
          _isLoadingMore = false;
          notifyListeners();
        }
      }
      return;
    }

    final isSameQuery = targetQuery.cacheKey == _activeQuery.cacheKey;
    if (_isLoading && isSameQuery) return;
    if (_hasLoaded && isSameQuery && !forceRefresh) return;

    final epoch = ++_roomsRequestEpoch;
    _isLoadingMore = false;
    _activeQuery = targetQuery;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _roomService.searchRoomsPage(targetQuery, page: 1);
      if (epoch != _roomsRequestEpoch) return;
      _rooms = List<RoomModel>.unmodifiable(result.items);
      _currentPage = result.page;
      _totalPage = result.totalPage;
      _totalItem = result.totalItem;
      if (targetQuery.isUnfiltered || _popularRooms.isEmpty) {
        _popularRooms = List<RoomModel>.unmodifiable(
          result.items.where((room) => !room.isDeleted).take(6),
        );
      }
      _hasLoaded = true;
    } on RoomException catch (error) {
      if (epoch == _roomsRequestEpoch) _errorMessage = error.message;
    } catch (_) {
      if (epoch == _roomsRequestEpoch) {
        _errorMessage = 'Đã xảy ra lỗi khi tải danh sách phòng.';
      }
    } finally {
      if (epoch == _roomsRequestEpoch) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMoreRooms() => fetchRooms(loadMore: true);

  Future<void> fetchFeaturedHomeRooms({
    int limit = 6,
    bool forceRefresh = false,
  }) async {
    final safeLimit = limit.clamp(1, 12);
    if (_isLoadingFeaturedHome) return;
    if (_hasLoadedFeaturedHome && !forceRefresh) return;

    _isLoadingFeaturedHome = true;
    _featuredHomeError = null;
    notifyListeners();

    try {
      final items = await _roomService.getFeaturedHomeRooms(limit: safeLimit);
      _featuredHomeRooms = List<RoomModel>.unmodifiable(
        items.where((room) => !room.isDeleted),
      );
      _hasLoadedFeaturedHome = true;
    } on RoomException catch (error) {
      if (error.statusCode == 404) {
        final fallback = await _loadFeaturedHomeFallback(safeLimit);
        if (fallback != null) {
          _featuredHomeRooms = fallback;
          _hasLoadedFeaturedHome = true;
        } else {
          _featuredHomeError = error.message;
        }
      } else {
        _featuredHomeError = error.message;
      }
    } catch (_) {
      _featuredHomeError = 'Đã xảy ra lỗi khi tải danh sách phòng đề xuất.';
    } finally {
      _isLoadingFeaturedHome = false;
      notifyListeners();
    }
  }

  Future<List<RoomModel>?> _loadFeaturedHomeFallback(int limit) async {
    try {
      final page = await _roomService.searchRoomsPage(
        const RoomSearchQuery(),
        page: 1,
        pageSize: 20,
      );
      final ranked = page.items.where((room) => !room.isDeleted).toList()
        ..sort((a, b) {
          final bookCmp = b.soLuotDat.compareTo(a.soLuotDat);
          if (bookCmp != 0) return bookCmp;
          final ratingCmp = (b.diemDanhGia ?? -1).compareTo(
            a.diemDanhGia ?? -1,
          );
          if (ratingCmp != 0) return ratingCmp;
          return b.createdAt.compareTo(a.createdAt);
        });
      final selected = <RoomModel>[];
      final pickedTypeIds = <int>{};
      final pickedRoomIds = <int>{};
      for (final room in ranked) {
        if (selected.length >= limit) break;
        if (room.loaiHinhId > 0 && pickedTypeIds.add(room.loaiHinhId)) {
          selected.add(room);
          pickedRoomIds.add(room.id);
        }
      }
      for (final room in ranked) {
        if (selected.length >= limit) break;
        if (pickedRoomIds.add(room.id)) {
          selected.add(room);
        }
      }
      return List<RoomModel>.unmodifiable(selected);
    } catch (_) {
      return null;
    }
  }

  Future<void> fetchBusinessTypes({bool forceRefresh = false}) async {
    if (_isLoadingBusinessTypes) return;
    if (_businessTypes.isNotEmpty && !forceRefresh) return;
    _isLoadingBusinessTypes = true;
    try {
      final items = await _roomService.getBusinessTypes();
      _businessTypes = List<BusinessTypeModel>.unmodifiable(items);
    } catch (_) {
      // Giữ fallback danh mục chuẩn ở HomeCategoryStrip nếu API lỗi.
    } finally {
      _isLoadingBusinessTypes = false;
      notifyListeners();
    }
  }

  Future<void> searchRoomSuggestions(String keyword) async {
    final trimmed = keyword.trim();
    final requestId = ++_suggestionRequestId;
    if (trimmed.isEmpty) {
      _searchSuggestions = List<RoomModel>.unmodifiable(
        (_popularRooms.isNotEmpty ? _popularRooms : _rooms)
            .where((r) => !r.isDeleted)
            .take(6),
      );
      _searchSuggestionsKeyword = '';
      _isSearchingSuggestions = false;
      notifyListeners();
      return;
    }

    _isSearchingSuggestions = true;
    notifyListeners();

    try {
      final result = await _roomService.searchRoomsPage(
        RoomSearchQuery(tenPhong: trimmed),
        page: 1,
        pageSize: 10,
      );
      // Gõ nhanh: bỏ kết quả của lần gọi cũ về muộn để không đè kết quả mới.
      if (requestId != _suggestionRequestId) return;
      _searchSuggestions = List<RoomModel>.unmodifiable(result.items);
    } catch (_) {
      if (requestId != _suggestionRequestId) return;
      final lower = trimmed.toLowerCase();
      _searchSuggestions = List<RoomModel>.unmodifiable(
        _rooms.where(
          (room) =>
              !room.isDeleted &&
              (room.tenPhong.toLowerCase().contains(lower) ||
                  room.diaDiemHienThi.toLowerCase().contains(lower) ||
                  room.diaChiDayDu.toLowerCase().contains(lower)),
        ),
      );
    } finally {
      if (requestId == _suggestionRequestId) {
        _searchSuggestionsKeyword = trimmed;
        _isSearchingSuggestions = false;
        notifyListeners();
      }
    }
  }

  Future<void> fetchRoomById(
    int roomId, {
    RoomModel? initialRoom,
    bool forceRefresh = false,
  }) async {
    // Mở phòng khác (kể cả từ cache) vô hiệu response chi tiết đang chờ.
    final epoch = ++_detailRequestEpoch;
    _detailErrorMessage = null;

    if (!forceRefresh && _roomDetailsCache.containsKey(roomId)) {
      _selectedRoom = _roomDetailsCache[roomId];
      _isLoadingDetail = false;
      notifyListeners();
      return;
    }

    if (initialRoom != null) {
      _selectedRoom = initialRoom;
    } else if (_selectedRoom?.id != roomId) {
      RoomModel? fromList;
      for (final item in [
        ..._featuredHomeRooms,
        ..._rooms,
        ..._searchResults,
        ..._mapRooms,
      ]) {
        if (item.id == roomId) {
          fromList = item;
          break;
        }
      }
      _selectedRoom = fromList;
    }

    // Phòng mẫu UI (roomId <= 0) chỉ hiển thị từ initialRoom, không gọi API.
    if (roomId <= 0) {
      _isLoadingDetail = false;
      notifyListeners();
      return;
    }

    // Nếu initialRoom đã có đầy đủ thông tin chủ nhà (kèm ngày tham gia) và không yêu cầu forceRefresh thì dùng luôn.
    if (!forceRefresh &&
        _selectedRoom != null &&
        _selectedRoom!.id == roomId &&
        _selectedRoom!.tenChuNha != null &&
        _selectedRoom!.ngayThamGiaChuNha != null) {
      _roomDetailsCache[roomId] = _selectedRoom!;
      _isLoadingDetail = false;
      notifyListeners();
      return;
    }

    _isLoadingDetail = true;
    notifyListeners();

    try {
      final detail = await _roomService.getRoomById(roomId);
      _roomDetailsCache[roomId] = detail;
      if (epoch != _detailRequestEpoch) return;
      _selectedRoom = detail;
    } on RoomException catch (error) {
      if (epoch == _detailRequestEpoch) _detailErrorMessage = error.message;
    } catch (_) {
      if (epoch == _detailRequestEpoch) {
        _detailErrorMessage = 'Đã xảy ra lỗi khi tải chi tiết phòng.';
      }
    } finally {
      if (epoch == _detailRequestEpoch) {
        _isLoadingDetail = false;
        notifyListeners();
      }
    }
  }
}
