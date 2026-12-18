import 'package:app_stayly/models/host/host_review_model.dart';
import 'package:app_stayly/services/comment/comment_service.dart';
import 'package:flutter/foundation.dart';

class HostReviewProvider extends ChangeNotifier {
  HostReviewProvider({CommentService? commentService})
    : _commentService = commentService ?? CommentService();

  final CommentService _commentService;

  List<HostReviewModel> _reviews = const [];
  int _totalItem = 0;
  int _totalPage = 0;
  int _page = 1;
  int _pageSize = 10;
  double _averageRating = 0;
  bool _isLoading = false;
  int _listRequestId = 0;
  String? _errorMessage;

  List<HostReviewModel> get reviews => _reviews;
  int get totalItem => _totalItem;
  int get totalPage => _totalPage;
  int get page => _page;
  int get pageSize => _pageSize;
  double get averageRating => _averageRating;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int? _activeUserId;

  void syncAuthSession({required bool isAuthenticated, int? userId}) {
    if (!isAuthenticated || userId == null) {
      if (_activeUserId != null || _reviews.isNotEmpty || _totalItem > 0) {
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
    _reviews = const [];
    _totalItem = 0;
    _totalPage = 0;
    _page = 1;
    _pageSize = 10;
    _averageRating = 0;
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> fetchReviews({
    int page = 1,
    int pageSize = 10,
    String? search,
    int? roomId,
    int? rating,
    String? sort,
  }) async {
    final targetPage = page == _page + 1 ? page : 1;
    final requestId = ++_listRequestId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _commentService.getHostReviews(
        page: targetPage,
        pageSize: pageSize,
        search: search,
        roomId: roomId,
        rating: rating,
        sort: sort,
      );
      // Bộ lọc đã đổi trong lúc chờ -> bỏ kết quả cũ.
      if (requestId != _listRequestId) return;
      _reviews = List<HostReviewModel>.unmodifiable(
        targetPage > 1 ? [..._reviews, ...result.items] : result.items,
      );
      _totalItem = result.totalItem;
      _totalPage = result.totalPage;
      _page = result.page;
      _pageSize = result.pageSize;
      _averageRating = result.averageRating;
    } on CommentException catch (error) {
      if (requestId == _listRequestId) _errorMessage = error.message;
    } catch (_) {
      if (requestId == _listRequestId) {
        _errorMessage = 'Không thể tải đánh giá của Host.';
      }
    } finally {
      if (requestId == _listRequestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }
}
