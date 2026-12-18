import 'package:app_stayly/models/vip/vip_model.dart';
import 'package:app_stayly/services/vip_service.dart';
import 'package:flutter/foundation.dart';

class VipProvider extends ChangeNotifier {
  VipProvider({VipService? vipService})
    : _vipService = vipService ?? VipService();

  final VipService _vipService;

  int? _activeUserId;
  MyVipOverviewModel? _myOverview;
  List<VipTierModel> _publicTiers = const [];
  List<VipTierModel> _adminTiers = const [];
  List<VipMemberModel> _adminMembers = const [];
  bool _isLoadingMyVip = false;
  bool _isLoadingPublicTiers = false;
  bool _hasLoadedPublicTiers = false;
  bool _isLoadingAdmin = false;
  bool _isMutating = false;
  String? _errorMessage;

  MyVipOverviewModel? get myOverview => _myOverview;
  List<VipTierModel> get publicTiers => _publicTiers.isNotEmpty
      ? _publicTiers
      : (_myOverview?.allTiers ?? const []);
  List<VipTierModel> get adminTiers => _adminTiers;
  List<VipMemberModel> get adminMembers => _adminMembers;
  bool get isLoadingMyVip => _isLoadingMyVip;
  bool get isLoadingPublicTiers => _isLoadingPublicTiers;
  bool get isLoadingAdmin => _isLoadingAdmin;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;

  void syncAuthSession({required bool isAuthenticated, int? userId}) {
    if (!isAuthenticated || userId == null) {
      if (_activeUserId != null || _myOverview != null) {
        _activeUserId = null;
        clear();
      }
      return;
    }
    if (_activeUserId != userId) {
      _activeUserId = userId;
      clear();
    }
  }

  void clear() {
    _myOverview = null;
    _adminTiers = const [];
    _adminMembers = const [];
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loadMyVip({bool forceRefresh = false}) async {
    if (_isLoadingMyVip) return;
    if (!forceRefresh && _myOverview != null) return;
    _isLoadingMyVip = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _myOverview = await _vipService.getMyVipOverview();
      if (_myOverview != null && _myOverview!.allTiers.isNotEmpty) {
        _publicTiers = List<VipTierModel>.unmodifiable(_myOverview!.allTiers);
        _hasLoadedPublicTiers = true;
      }
    } on VipException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Không thể tải thông tin hạng VIP.';
    } finally {
      _isLoadingMyVip = false;
      notifyListeners();
    }
  }

  Future<void> loadPublicTiers({bool forceRefresh = false}) async {
    if (_isLoadingPublicTiers) return;
    if (!forceRefresh && _hasLoadedPublicTiers && _publicTiers.isNotEmpty) {
      return;
    }
    _isLoadingPublicTiers = true;
    notifyListeners();
    try {
      final tiers = await _vipService.getActiveTiers();
      _publicTiers = List<VipTierModel>.unmodifiable(
        tiers.where((tier) => tier.isActive),
      );
      _hasLoadedPublicTiers = true;
    } catch (_) {
      // Màn công khai không hiện lỗi: để danh sách trống, lần sau tự tải lại.
    } finally {
      _isLoadingPublicTiers = false;
      notifyListeners();
    }
  }

  Future<void> loadHomeVipShowcase({
    required bool isGuestAuthenticated,
    bool forceRefresh = false,
  }) async {
    if (isGuestAuthenticated) {
      await loadMyVip(forceRefresh: forceRefresh);
      if (publicTiers.isEmpty) {
        await loadPublicTiers(forceRefresh: forceRefresh);
      }
      return;
    }
    await loadPublicTiers(forceRefresh: forceRefresh);
  }

  Future<void> loadAdminData({
    String? search,
    int? hangVipId,
    String? trangThai,
  }) async {
    if (_isLoadingAdmin) return;
    _isLoadingAdmin = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _vipService.getAdminTiers(),
        _vipService.getAdminMembers(
          search: search,
          hangVipId: hangVipId,
          trangThai: trangThai,
        ),
      ]);
      _adminTiers = results[0] as List<VipTierModel>;
      _adminMembers = results[1] as List<VipMemberModel>;
    } on VipException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Không thể tải dữ liệu quản trị VIP.';
    } finally {
      _isLoadingAdmin = false;
      notifyListeners();
    }
  }

  Future<({bool ok, String message})> updateAdminTier(
    int id,
    Map<String, dynamic> payload,
  ) async {
    if (_isMutating) return (ok: false, message: 'Đang xử lý...');
    _isMutating = true;
    notifyListeners();
    try {
      await _vipService.updateAdminTier(id, payload);
      _adminTiers = await _vipService.getAdminTiers();
      return (ok: true, message: 'Đã cập nhật cấp VIP thành công.');
    } on VipException catch (e) {
      return (ok: false, message: e.message);
    } catch (_) {
      return (ok: false, message: 'Không thể cập nhật cấp VIP.');
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<({bool ok, String message})> adjustMemberVip(
    int userId, {
    int? hangVipId,
    String? trangThai,
    required String lyDo,
  }) async {
    if (_isMutating) return (ok: false, message: 'Đang xử lý...');
    _isMutating = true;
    notifyListeners();
    try {
      await _vipService.adjustMemberVip(
        userId,
        hangVipId: hangVipId,
        trangThai: trangThai,
        lyDo: lyDo,
      );
      _adminMembers = await _vipService.getAdminMembers();
      _adminTiers = await _vipService.getAdminTiers();
      return (ok: true, message: 'Đã điều chỉnh hạng thành viên VIP.');
    } on VipException catch (e) {
      return (ok: false, message: e.message);
    } catch (_) {
      return (ok: false, message: 'Không thể điều chỉnh hạng VIP.');
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }
}
