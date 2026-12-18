import 'package:app_stayly/models/host/host_review_model.dart';
import 'package:app_stayly/providers/admin/admin_provider_helpers.dart';
import 'package:app_stayly/services/comment/comment_service.dart';
import 'package:flutter/foundation.dart';

class AdminReviewsProvider extends ChangeNotifier with AdminSessionMixin {
  AdminReviewsProvider({CommentService? commentService})
    : _commentService = commentService ?? CommentService();

  final CommentService _commentService;

  static const int _pageSize = 10;

  List<HostReviewModel> _items = const [];
  int _page = 1;
  int _totalPage = 1;
  int _totalItem = 0;
  double _averageRating = 0;
  String _search = '';
  int? _ratingFilter;
  String _sort = 'newest';
  bool _isLoading = false;
  int _listRequestId = 0;
  bool _isSubmitting = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  List<HostReviewModel> get items => _items;
  int get page => _page;
  int get totalPage => _totalPage;
  int get totalItem => _totalItem;
  double get averageRating => _averageRating;
  String get search => _search;
  int? get ratingFilter => _ratingFilter;
  String get sort => _sort;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;

  @override
  void resetAdminState() {
    _items = const [];
    _page = 1;
    _totalPage = 1;
    _totalItem = 0;
    _averageRating = 0;
    _search = '';
    _ratingFilter = null;
    _sort = 'newest';
    _isLoading = false;
    _listRequestId++;
    _isSubmitting = false;
    _hasLoaded = false;
    _errorMessage = null;
  }

  Future<void> loadComments({int? page, bool forceRefresh = false}) async {
    final targetPage = page != null && page == _page + 1 ? page : 1;
    if (_isLoading && !forceRefresh) return;
    final requestId = ++_listRequestId;

    _isLoading = true;
    _errorMessage = null;
    setUnauthorized(false);
    notifyListeners();

    try {
      final result = await _commentService.getAdminComments(
        page: targetPage,
        pageSize: _pageSize,
        search: _search,
        rating: _ratingFilter,
        sort: _sort,
      );
      if (requestId != _listRequestId) return;
      _items = targetPage > 1 ? [..._items, ...result.items] : result.items;
      _page = result.page;
      _totalPage = result.totalPage;
      _totalItem = result.totalItem;
      _averageRating = result.averageRating;
      _hasLoaded = true;
    } catch (error) {
      if (requestId != _listRequestId) return;
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể tải danh sách đánh giá.',
      );
      _errorMessage = parsed.message;
      setUnauthorized(parsed.unauthorized);
    } finally {
      if (requestId == _listRequestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> setSearch(String query) async {
    final normalized = query.trim();
    if (_search == normalized) return;
    _search = normalized;
    await loadComments(page: 1, forceRefresh: true);
  }

  Future<void> setRatingFilter(int? rating) async {
    if (_ratingFilter == rating) return;
    _ratingFilter = rating;
    await loadComments(page: 1, forceRefresh: true);
  }

  Future<void> setSort(String sort) async {
    if (_sort == sort) return;
    _sort = sort;
    await loadComments(page: 1, forceRefresh: true);
  }

  Future<({bool ok, String message})> deleteComment(int commentId) async {
    if (_isSubmitting) {
      return (ok: false, message: 'Đang xử lý yêu cầu trước đó.');
    }
    _isSubmitting = true;
    notifyListeners();
    try {
      await _commentService.deleteComment(commentId);
      final nextPage = (_items.length == 1 && _page > 1) ? _page - 1 : _page;
      await loadComments(page: nextPage, forceRefresh: true);
      return (ok: true, message: 'Đã xóa đánh giá.');
    } catch (error) {
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể xóa đánh giá.',
      );
      setUnauthorized(parsed.unauthorized);
      return (ok: false, message: parsed.message);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
