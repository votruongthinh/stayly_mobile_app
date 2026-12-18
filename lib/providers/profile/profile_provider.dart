import 'dart:async';

import 'package:app_stayly/models/host/host_request_model.dart';
import 'package:app_stayly/models/profile/profile_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/services/profile_service.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

class ProfileProvider extends ChangeNotifier {
  ProfileProvider({ProfileService? profileService})
    : _profileService = profileService ?? ProfileService();

  final ProfileService _profileService;
  AuthProvider? _authProvider;

  UserProfileModel? _profile;
  bool _isLoading = false;
  bool _isUpdatingInfo = false;
  bool _isUploadingAvatar = false;
  bool _hasLoaded = false;
  String? _errorMessage;
  String? _successMessage;

  List<HostRequestModel> _hostRequests = const [];
  bool _isLoadingHostRequests = false;
  bool _isSubmittingHostRequest = false;
  bool _hasLoadedHostRequests = false;
  String? _hostRequestErrorMessage;

  int? _activeUserId;
  int _sessionEpoch = 0;

  UserProfileModel? get profile => _profile;
  bool get isLoading => _isLoading;
  bool get isUpdatingInfo => _isUpdatingInfo;
  bool get isUploadingAvatar => _isUploadingAvatar;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  List<HostRequestModel> get hostRequests => _hostRequests;
  bool get isLoadingHostRequests => _isLoadingHostRequests;
  bool get isSubmittingHostRequest => _isSubmittingHostRequest;
  String? get hostRequestErrorMessage => _hostRequestErrorMessage;

  void syncAuthSession(AuthProvider auth) {
    _authProvider = auth;

    if (!auth.isAuthenticated || auth.user == null) {
      if (_activeUserId != null ||
          _profile != null ||
          _hasLoaded ||
          _errorMessage != null ||
          _successMessage != null) {
        _resetState();
      }
      return;
    }

    final currentUserId = auth.user!.id;
    if (_activeUserId != currentUserId) {
      _resetState();
      _activeUserId = currentUserId;
      _profile = UserProfileModel.fromUserModel(auth.user!);
      Future.microtask(() => fetchProfile(forceRefresh: true));
    } else {
      _profile ??= UserProfileModel.fromUserModel(auth.user!);
    }
  }

  Future<void> fetchProfile({bool forceRefresh = false}) async {
    if (_isLoading) return;
    if (_hasLoaded && _profile != null && !forceRefresh) return;
    if (_authProvider != null && !_authProvider!.isAuthenticated) return;

    final currentEpoch = _sessionEpoch;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetchedProfile = await _profileService.getMyProfile();
      if (currentEpoch != _sessionEpoch) return;

      _profile = fetchedProfile;
      _activeUserId = fetchedProfile.id;
      _hasLoaded = true;
      _errorMessage = null;

      _authProvider?.syncUserProfile(
        id: fetchedProfile.id,
        name: fetchedProfile.name,
        email: fetchedProfile.email,
        avatar: fetchedProfile.avatar,
        roleId: fetchedProfile.roleId,
      );
    } on ProfileException catch (error) {
      if (currentEpoch != _sessionEpoch) return;
      _errorMessage = error.message;
    } catch (_) {
      if (currentEpoch != _sessionEpoch) return;
      _errorMessage = 'Đã xảy ra lỗi khi tải thông tin hồ sơ cá nhân.';
    } finally {
      if (currentEpoch == _sessionEpoch) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> updatePersonalInfo(UpdateProfileRequest request) async {
    if (_isUpdatingInfo) return false;

    if (request.isEmpty) {
      _errorMessage = 'Không có thông tin thay đổi để cập nhật.';
      _successMessage = null;
      notifyListeners();
      return false;
    }

    final currentEpoch = _sessionEpoch;
    _isUpdatingInfo = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final updatedProfile = await _profileService.updateMyProfile(request);
      if (currentEpoch != _sessionEpoch) return false;

      _profile = updatedProfile;
      _activeUserId = updatedProfile.id;
      _hasLoaded = true;
      _errorMessage = null;
      _successMessage = 'Cập nhật thông tin cá nhân thành công.';

      _authProvider?.syncUserProfile(
        id: updatedProfile.id,
        name: updatedProfile.name,
        email: updatedProfile.email,
        avatar: updatedProfile.avatar,
        roleId: updatedProfile.roleId,
      );
      return true;
    } on ProfileException catch (error) {
      if (currentEpoch != _sessionEpoch) return false;
      _errorMessage = error.message;
      _successMessage = null;
      return false;
    } catch (_) {
      if (currentEpoch != _sessionEpoch) return false;
      _errorMessage = 'Đã xảy ra lỗi khi cập nhật thông tin cá nhân.';
      _successMessage = null;
      return false;
    } finally {
      if (currentEpoch == _sessionEpoch) {
        _isUpdatingInfo = false;
        notifyListeners();
      }
    }
  }

  Future<String?> validateSelectedAvatar(XFile imageFile) async {
    try {
      await ProfileService.validateAvatarFile(imageFile);
      return null;
    } on ProfileException catch (error) {
      return error.message;
    } catch (_) {
      return 'Không thể đọc tệp ảnh đã chọn. Vui lòng thử lại.';
    }
  }

  Future<bool> uploadAvatarFromUrl(String presetUrl) {
    return _performAvatarUpload(() async {
      final presetFile = await _profileService.fetchPresetAvatarFile(presetUrl);
      return _profileService.uploadAvatar(presetFile);
    });
  }

  /// Ngăn upload đồng thời, giữ nguyên Avatar cũ nếu upload thất bại và đồng bộ ngay sang `AuthProvider` khi thành công.
  Future<bool> uploadAvatar(XFile imageFile) {
    return _performAvatarUpload(() => _profileService.uploadAvatar(imageFile));
  }

  Future<bool> _performAvatarUpload(
    Future<AvatarUploadResult> Function() action,
  ) async {
    if (_isUploadingAvatar) return false;

    final currentEpoch = _sessionEpoch;
    _isUploadingAvatar = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final result = await action();
      if (currentEpoch != _sessionEpoch) return false;

      if (_profile != null) {
        _profile = _profile!.copyWith(
          avatar: result.avatarUrl,
          name: result.name.isNotEmpty ? result.name : null,
          email: result.email.isNotEmpty ? result.email : null,
          updatedAt: DateTime.now(),
        );
      } else {
        final sessionUser = _authProvider?.user;
        if (sessionUser != null) {
          _profile = UserProfileModel(
            id: result.id > 0 ? result.id : sessionUser.id,
            name: result.name.isNotEmpty ? result.name : sessionUser.name,
            email: result.email.isNotEmpty ? result.email : sessionUser.email,
            roleId: sessionUser.roleId,
            avatar: result.avatarUrl,
          );
          unawaited(fetchProfile(forceRefresh: true));
        }
      }

      _errorMessage = null;
      _successMessage = 'Cập nhật ảnh đại diện thành công.';

      _authProvider?.syncUserProfile(
        id: result.id > 0 ? result.id : _profile?.id,
        name: result.name.isNotEmpty ? result.name : _profile?.name,
        email: result.email.isNotEmpty ? result.email : _profile?.email,
        avatar: result.avatarUrl,
      );
      return true;
    } on ProfileException catch (error) {
      if (currentEpoch != _sessionEpoch) return false;
      _errorMessage = error.message;
      _successMessage = null;
      return false;
    } catch (_) {
      if (currentEpoch != _sessionEpoch) return false;
      _errorMessage = 'Đã xảy ra lỗi khi tải lên ảnh đại diện.';
      _successMessage = null;
      return false;
    } finally {
      if (currentEpoch == _sessionEpoch) {
        _isUploadingAvatar = false;
        notifyListeners();
      }
    }
  }

  Future<void> fetchMyHostRequests({bool forceRefresh = false}) async {
    if (_isLoadingHostRequests) return;
    if (_hasLoadedHostRequests && !forceRefresh) return;
    if (_authProvider != null && !_authProvider!.isAuthenticated) return;

    final currentEpoch = _sessionEpoch;
    _isLoadingHostRequests = true;
    _hostRequestErrorMessage = null;
    notifyListeners();

    try {
      final pageResult = await _profileService.getMyHostRequests(
        page: 1,
        pageSize: 20,
      );
      if (currentEpoch != _sessionEpoch) return;

      _hostRequests = List<HostRequestModel>.unmodifiable(pageResult.items);
      _hasLoadedHostRequests = true;
      _hostRequestErrorMessage = null;
    } on ProfileException catch (error) {
      if (currentEpoch != _sessionEpoch) return;
      _hostRequestErrorMessage = error.message;
    } catch (_) {
      if (currentEpoch != _sessionEpoch) return;
      _hostRequestErrorMessage =
          'Đã xảy ra lỗi khi tải trạng thái đăng ký Host.';
    } finally {
      if (currentEpoch == _sessionEpoch) {
        _isLoadingHostRequests = false;
        notifyListeners();
      }
    }
  }

  Future<bool> submitHostRequest({
    required String cccd,
    required String soDienThoai,
    required String lyDoDangKy,
  }) async {
    if (_isSubmittingHostRequest) return false;
    final currentEpoch = _sessionEpoch;
    _isSubmittingHostRequest = true;
    _hostRequestErrorMessage = null;
    notifyListeners();

    try {
      final created = await _profileService.createHostRequest(
        cccd: cccd,
        soDienThoai: soDienThoai,
        lyDoDangKy: lyDoDangKy,
      );
      if (currentEpoch != _sessionEpoch) return false;

      _hostRequests = List<HostRequestModel>.unmodifiable([
        created,
        ..._hostRequests.where((item) => item.id != created.id),
      ]);
      _hasLoadedHostRequests = true;
      _hostRequestErrorMessage = null;
      _successMessage = 'Đã gửi yêu cầu trở thành Chủ nhà. Vui lòng chờ duyệt.';
      unawaited(fetchMyHostRequests(forceRefresh: true));
      return true;
    } on ProfileException catch (error) {
      if (currentEpoch != _sessionEpoch) return false;
      _hostRequestErrorMessage = error.message;
      return false;
    } catch (_) {
      if (currentEpoch != _sessionEpoch) return false;
      _hostRequestErrorMessage = 'Đã xảy ra lỗi khi gửi yêu cầu đăng ký Host.';
      return false;
    } finally {
      if (currentEpoch == _sessionEpoch) {
        _isSubmittingHostRequest = false;
        notifyListeners();
      }
    }
  }

  void clear() {
    _resetState();
    notifyListeners();
  }

  void _resetState() {
    _sessionEpoch++;
    _activeUserId = null;
    _profile = null;
    _isLoading = false;
    _isUpdatingInfo = false;
    _isUploadingAvatar = false;
    _hasLoaded = false;
    _errorMessage = null;
    _successMessage = null;
    _hostRequests = const [];
    _isLoadingHostRequests = false;
    _isSubmittingHostRequest = false;
    _hasLoadedHostRequests = false;
    _hostRequestErrorMessage = null;
  }
}
