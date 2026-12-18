import 'package:app_stayly/core/utils/vietnamese_search.dart';
import 'package:app_stayly/models/location/location_model.dart';
import 'package:app_stayly/services/location/location_service.dart';
import 'package:flutter/foundation.dart';

class LocationProvider extends ChangeNotifier {
  LocationProvider({LocationService? locationService})
    : _locationService = locationService ?? LocationService();

  final LocationService _locationService;

  List<LocationModel> _locations = const [];

  bool _isLoading = false;
  String? _errorMessage;
  bool _hasLoaded = false;

  List<LocationModel> get locations => _locations;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;
  bool get hasLoaded => _hasLoaded;

  /// Mặc định ưu tiên `sort=popular` để hiển thị cả ở khu vực Địa điểm nổi bật và trang Tìm kiếm địa điểm.
  Future<void> fetchLocations({
    bool popular = true,
    bool forceRefresh = false,
  }) async {
    if (_isLoading) return;
    if (_hasLoaded && !forceRefresh) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = popular
          ? await _locationService.getPopularLocations()
          : await _locationService.getLocations();

      _locations = List<LocationModel>.unmodifiable(result);
      _hasLoaded = true;
    } on LocationException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Đã xảy ra lỗi khi tải danh sách địa điểm.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  List<LocationModel> filterLocations(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return _locations;

    final scored = <({LocationModel location, int score})>[];
    for (final item in _locations) {
      final score = scoreLocationSearchMatch(item, trimmed);
      if (score > 0) {
        scored.add((location: item, score: score));
      }
    }
    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return b.location.soLuongPhong.compareTo(a.location.soLuongPhong);
    });
    return scored.map((entry) => entry.location).toList(growable: false);
  }
}
