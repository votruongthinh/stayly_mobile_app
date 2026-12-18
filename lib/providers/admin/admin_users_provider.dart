import 'package:app_stayly/models/host/host_request_model.dart';
import 'package:app_stayly/models/profile/profile_model.dart';
import 'package:app_stayly/providers/admin/admin_provider_helpers.dart';
import 'package:app_stayly/services/profile_service.dart';
import 'package:flutter/foundation.dart';

class AdminUsersProvider extends ChangeNotifier with AdminSessionMixin {
  AdminUsersProvider({ProfileService? profileService})
    : _profileService = profileService ?? ProfileService();

  final ProfileService _profileService;

  static const int _pageSize = 10;

  List<UserProfileModel> _users = const [];
  int _userPage = 1;
  int _userTotalPage = 1;
  int _userTotalItem = 0;
  String _userSearch = '';
  int? _roleFilter;
  bool _isLoadingUsers = false;
  int _usersRequestId = 0;
  bool _hasLoadedUsers = false;
  String? _usersError;

  List<HostRequestModel> _requests = const [];
  int _requestPage = 1;
  int _requestTotalPage = 1;
  String _requestSearch = '';
  String _requestStatusFilter = 'pending';
  HostRequestModel? _selectedRequest;
  bool _isLoadingRequests = false;
  int _hostRequestsRequestId = 0;
  bool _isLoadingRequestDetail = false;
  bool _hasLoadedRequests = false;
  String? _requestsError;

  bool _isSubmitting = false;

  VoidCallback? onDataChanged;

  List<UserProfileModel> get users => _users;
  int get userPage => _userPage;
  int get userTotalPage => _userTotalPage;
  int get userTotalItem => _userTotalItem;
  int? get roleFilter => _roleFilter;
  bool get isLoadingUsers => _isLoadingUsers;
  bool get hasLoadedUsers => _hasLoadedUsers;
  String? get usersError => _usersError;

  List<HostRequestModel> get requests => _requests;
  int get requestPage => _requestPage;
  int get requestTotalPage => _requestTotalPage;
  String get requestStatusFilter => _requestStatusFilter;
  HostRequestModel? get selectedRequest => _selectedRequest;
  bool get isLoadingRequests => _isLoadingRequests;
  bool get isLoadingRequestDetail => _isLoadingRequestDetail;
  bool get hasLoadedRequests => _hasLoadedRequests;
  String? get requestsError => _requestsError;

  bool get isSubmitting => _isSubmitting;

  @override
  void resetAdminState() {
    _users = const [];
    _userPage = 1;
    _userTotalPage = 1;
    _userTotalItem = 0;
    _userSearch = '';
    _roleFilter = null;
    _isLoadingUsers = false;
    _usersRequestId++;
    _hasLoadedUsers = false;
    _usersError = null;

    _requests = const [];
    _requestPage = 1;
    _requestTotalPage = 1;
    _requestSearch = '';
    _requestStatusFilter = 'pending';
    _selectedRequest = null;
    _isLoadingRequests = false;
    _hostRequestsRequestId++;
    _isLoadingRequestDetail = false;
    _hasLoadedRequests = false;
    _requestsError = null;
    _isSubmitting = false;
  }

  Future<void> loadUsers({int? page, bool forceRefresh = false}) async {
    final targetPage = page != null && page == _userPage + 1 ? page : 1;
    if (_isLoadingUsers && !forceRefresh) return;
    final requestId = ++_usersRequestId;

    _isLoadingUsers = true;
    _usersError = null;
    setUnauthorized(false);
    notifyListeners();

    try {
      final result = await _profileService.getAdminUsers(
        page: targetPage,
        pageSize: _pageSize,
        search: _userSearch,
        roleId: _roleFilter,
      );
      if (requestId != _usersRequestId) return;
      _users = targetPage > 1 ? [..._users, ...result.items] : result.items;
      _userPage = result.page;
      _userTotalPage = result.totalPage;
      _userTotalItem = result.totalItem;
      _hasLoadedUsers = true;
    } catch (error) {
      if (requestId != _usersRequestId) return;
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể tải danh sách tài khoản.',
      );
      _usersError = parsed.message;
      setUnauthorized(parsed.unauthorized);
    } finally {
      if (requestId == _usersRequestId) {
        _isLoadingUsers = false;
        notifyListeners();
      }
    }
  }

  Future<void> setUserSearch(String query) async {
    final normalized = query.trim();
    if (_userSearch == normalized) return;
    _userSearch = normalized;
    await loadUsers(page: 1, forceRefresh: true);
  }

  Future<void> setRoleFilter(int? roleId) async {
    if (_roleFilter == roleId) return;
    _roleFilter = roleId;
    await loadUsers(page: 1, forceRefresh: true);
  }

  UserProfileModel? findUserById(int userId) {
    for (final user in _users) {
      if (user.id == userId) return user;
    }
    return null;
  }

  Future<({bool ok, String message, UserProfileModel? user})> createUser({
    required String name,
    required String email,
    required String password,
    required String phone,
    required DateTime birthDay,
    required bool gender,
    required int roleId,
  }) async {
    if (_isSubmitting) {
      return (ok: false, message: 'Đang xử lý yêu cầu trước đó.', user: null);
    }
    _isSubmitting = true;
    notifyListeners();
    try {
      final created = await _profileService.createAdminUser(
        name: name,
        email: email,
        password: password,
        phone: phone,
        birthDay: birthDay,
        gender: gender,
        roleId: roleId,
      );
      await loadUsers(page: 1, forceRefresh: true);
      onDataChanged?.call();
      return (ok: true, message: 'Tạo tài khoản thành công.', user: created);
    } catch (error) {
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể tạo tài khoản người dùng.',
      );
      setUnauthorized(parsed.unauthorized);
      return (ok: false, message: parsed.message, user: null);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<({bool ok, String message, UserProfileModel? user})> updateUser(
    int userId, {
    String? name,
    String? email,
    String? phone,
    DateTime? birthDay,
    bool? gender,
    int? roleId,
  }) async {
    if (_isSubmitting) {
      return (ok: false, message: 'Đang xử lý yêu cầu trước đó.', user: null);
    }
    _isSubmitting = true;
    notifyListeners();
    try {
      final updated = await _profileService.updateAdminUser(
        userId,
        name: name,
        email: email,
        phone: phone,
        birthDay: birthDay,
        gender: gender,
        roleId: roleId,
      );
      _users = _users
          .map((item) => item.id == userId ? updated : item)
          .toList(growable: false);
      return (
        ok: true,
        message: 'Cập nhật tài khoản thành công.',
        user: updated,
      );
    } catch (error) {
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể cập nhật thông tin người dùng.',
      );
      setUnauthorized(parsed.unauthorized);
      return (ok: false, message: parsed.message, user: null);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<({bool ok, String message})> deleteUser(int userId) async {
    if (_isSubmitting) {
      return (ok: false, message: 'Đang xử lý yêu cầu trước đó.');
    }
    _isSubmitting = true;
    notifyListeners();
    try {
      await _profileService.deleteAdminUser(userId);
      final nextPage = (_users.length == 1 && _userPage > 1)
          ? _userPage - 1
          : _userPage;
      await loadUsers(page: nextPage, forceRefresh: true);
      onDataChanged?.call();
      return (ok: true, message: 'Đã xóa tài khoản.');
    } catch (error) {
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể xóa tài khoản.',
      );
      setUnauthorized(parsed.unauthorized);
      return (ok: false, message: parsed.message);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> loadHostRequests({int? page, bool forceRefresh = false}) async {
    final targetPage = page != null && page == _requestPage + 1 ? page : 1;
    if (_isLoadingRequests && !forceRefresh) return;
    final requestId = ++_hostRequestsRequestId;

    _isLoadingRequests = true;
    _requestsError = null;
    setUnauthorized(false);
    notifyListeners();

    try {
      final result = await _profileService.getAdminHostRequests(
        page: targetPage,
        pageSize: _pageSize,
        status: _requestStatusFilter == 'all' ? null : _requestStatusFilter,
        search: _requestSearch,
      );
      if (requestId != _hostRequestsRequestId) return;
      _requests = targetPage > 1
          ? [..._requests, ...result.items]
          : result.items;
      _requestPage = result.page;
      _requestTotalPage = result.totalPage;
      _hasLoadedRequests = true;
    } catch (error) {
      if (requestId != _hostRequestsRequestId) return;
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể tải danh sách hồ sơ Chủ nhà.',
      );
      _requestsError = parsed.message;
      setUnauthorized(parsed.unauthorized);
    } finally {
      if (requestId == _hostRequestsRequestId) {
        _isLoadingRequests = false;
        notifyListeners();
      }
    }
  }

  Future<void> setRequestSearch(String query) async {
    final normalized = query.trim();
    if (_requestSearch == normalized) return;
    _requestSearch = normalized;
    await loadHostRequests(page: 1, forceRefresh: true);
  }

  Future<void> setRequestStatusFilter(String status) async {
    if (_requestStatusFilter == status) return;
    _requestStatusFilter = status;
    await loadHostRequests(page: 1, forceRefresh: true);
  }

  Future<void> loadHostRequestDetail(int id) async {
    _isLoadingRequestDetail = true;
    _requestsError = null;
    setUnauthorized(false);
    notifyListeners();

    try {
      _selectedRequest = await _profileService.getAdminHostRequestDetail(id);
    } catch (error) {
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể tải chi tiết hồ sơ Chủ nhà.',
      );
      _requestsError = parsed.message;
      setUnauthorized(parsed.unauthorized);
    } finally {
      _isLoadingRequestDetail = false;
      notifyListeners();
    }
  }

  Future<({bool ok, String message})> approveHostRequest(int id) =>
      _runRequestMutation(
        action: () => _profileService.approveHostRequest(id),
        successMessage: 'Đã duyệt hồ sơ Chủ nhà.',
        fallbackError: 'Không thể duyệt hồ sơ Chủ nhà.',
      );

  Future<({bool ok, String message})> rejectHostRequest(int id) =>
      _runRequestMutation(
        action: () => _profileService.rejectHostRequest(id),
        successMessage: 'Đã từ chối hồ sơ Chủ nhà.',
        fallbackError: 'Không thể từ chối hồ sơ Chủ nhà.',
      );

  Future<({bool ok, String message})> revokeHostRequest(
    int id, {
    required String reason,
  }) => _runRequestMutation(
    action: () => _profileService.revokeHostRequest(id, reason: reason),
    successMessage: 'Đã thu hồi quyền Chủ nhà.',
    fallbackError: 'Không thể thu hồi quyền Chủ nhà.',
  );

  Future<({bool ok, String message})> _runRequestMutation({
    required Future<HostRequestModel> Function() action,
    required String successMessage,
    required String fallbackError,
  }) async {
    if (_isSubmitting) {
      return (ok: false, message: 'Đang xử lý yêu cầu trước đó.');
    }
    _isSubmitting = true;
    notifyListeners();
    try {
      final updated = await action();
      _selectedRequest = updated;
      await Future.wait([
        loadHostRequests(page: _requestPage, forceRefresh: true),
        if (_hasLoadedUsers) loadUsers(page: _userPage, forceRefresh: true),
      ]);
      onDataChanged?.call();
      return (ok: true, message: successMessage);
    } catch (error) {
      final parsed = parseAdminProviderError(error, fallback: fallbackError);
      setUnauthorized(parsed.unauthorized);
      return (ok: false, message: parsed.message);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
