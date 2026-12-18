import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/voucher/voucher_model.dart';
import 'package:app_stayly/services/voucher_service.dart';
import 'package:flutter/foundation.dart';

class VoucherProvider extends ChangeNotifier {
  VoucherProvider({VoucherService? voucherService})
    : _voucherService = voucherService ?? VoucherService();

  final VoucherService _voucherService;

  int? _activeUserId;
  List<VoucherModel> _publicVouchers = const [];
  List<UserVoucherModel> _myWallet = const [];
  List<VoucherModel> _adminVouchers = const [];
  DiscountPreviewModel? _preview;
  int _previewRequestId = 0;
  bool _isLoadingGuest = false;
  bool _isLoadingPreview = false;
  bool _isLoadingAdmin = false;
  bool _isMutating = false;
  String? _errorMessage;

  List<VoucherModel> get publicVouchers => _publicVouchers;
  List<UserVoucherModel> get myWallet => _myWallet;
  List<UserVoucherModel> get availableWalletVouchers =>
      _myWallet.where((v) => v.isAvailable).toList(growable: false);
  List<VoucherModel> get adminVouchers => _adminVouchers;
  DiscountPreviewModel? get preview => _preview;
  bool get isLoadingGuest => _isLoadingGuest;
  bool get isLoadingPreview => _isLoadingPreview;
  bool get isLoadingAdmin => _isLoadingAdmin;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;

  void syncAuthSession({required bool isAuthenticated, int? userId}) {
    if (!isAuthenticated || userId == null) {
      if (_activeUserId != null ||
          _publicVouchers.isNotEmpty ||
          _myWallet.isNotEmpty) {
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
    _publicVouchers = const [];
    _myWallet = const [];
    _adminVouchers = const [];
    _previewRequestId++;
    _preview = null;
    _isLoadingPreview = false;
    _errorMessage = null;
    notifyListeners();
  }

  void clearPreview() {
    // Bỏ cả báo giá đang chờ phản hồi: đơn mới không được nhận giá của đơn trước.
    _previewRequestId++;
    if (_preview == null && !_isLoadingPreview) return;
    _preview = null;
    _isLoadingPreview = false;
    notifyListeners();
  }

  Future<void> loadGuestVouchers({bool forceRefresh = false}) async {
    if (_isLoadingGuest) return;
    if (!forceRefresh && (_publicVouchers.isNotEmpty || _myWallet.isNotEmpty)) {
      return;
    }
    _isLoadingGuest = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _voucherService.getPublicVouchers(),
        _voucherService.getMyWallet(),
      ]);
      _publicVouchers = results[0] as List<VoucherModel>;
      _myWallet = results[1] as List<UserVoucherModel>;
    } on VoucherException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Không thể tải danh sách ưu đãi.';
    } finally {
      _isLoadingGuest = false;
      notifyListeners();
    }
  }

  Future<({bool ok, String message})> claimVoucher({
    int? voucherId,
    String? maVoucher,
  }) async {
    if (_isMutating) return (ok: false, message: 'Đang xử lý...');
    _isMutating = true;
    notifyListeners();
    try {
      await _voucherService.claimVoucher(
        voucherId: voucherId,
        maVoucher: maVoucher,
      );
      final results = await Future.wait([
        _voucherService.getPublicVouchers(),
        _voucherService.getMyWallet(),
      ]);
      _publicVouchers = results[0] as List<VoucherModel>;
      _myWallet = results[1] as List<UserVoucherModel>;
      return (ok: true, message: 'Đã lưu mã giảm giá vào ví của bạn!');
    } on VoucherException catch (e) {
      return (ok: false, message: e.message);
    } catch (_) {
      return (ok: false, message: 'Không thể lưu mã giảm giá.');
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<DiscountPreviewModel?> fetchDiscountPreview(
    BookingDraft draft, {
    String? voucherCode,
    int? voucherKhachHangId,
  }) async {
    // Latest-wins: khách đổi/bỏ voucher liên tục thì chỉ nhận kết quả của lần gọi mới nhất.
    final requestId = ++_previewRequestId;
    _isLoadingPreview = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _voucherService.previewBookingDiscount(
        draft,
        voucherCode: voucherCode,
        voucherKhachHangId: voucherKhachHangId,
      );
      if (requestId != _previewRequestId) return null;
      _preview = result;
      return result;
    } catch (e) {
      if (requestId != _previewRequestId) return null;
      // Không giữ báo giá cũ: checkout sẽ không gửi nhầm voucher của lần trước.
      _preview = null;
      _errorMessage = e is VoucherException
          ? e.message
          : 'Không thể tính tạm tính ưu đãi.';
      return null;
    } finally {
      if (requestId == _previewRequestId) {
        _isLoadingPreview = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadAdminVouchers({String? search, String? status}) async {
    if (_isLoadingAdmin) return;
    _isLoadingAdmin = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _adminVouchers = await _voucherService.getAdminVouchers(
        search: search,
        status: status,
      );
    } on VoucherException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Không thể tải danh sách voucher quản trị.';
    } finally {
      _isLoadingAdmin = false;
      notifyListeners();
    }
  }

  Future<({bool ok, String message})> createAdminVoucher(
    Map<String, dynamic> payload,
  ) async {
    if (_isMutating) return (ok: false, message: 'Đang xử lý...');
    _isMutating = true;
    notifyListeners();
    try {
      await _voucherService.createAdminVoucher(payload);
      _adminVouchers = await _voucherService.getAdminVouchers();
      return (ok: true, message: 'Tạo mã giảm giá thành công.');
    } on VoucherException catch (e) {
      return (ok: false, message: e.message);
    } catch (_) {
      return (ok: false, message: 'Không thể tạo mã giảm giá.');
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<({bool ok, String message})> updateAdminVoucher(
    int id,
    Map<String, dynamic> payload,
  ) async {
    if (_isMutating) return (ok: false, message: 'Đang xử lý...');
    _isMutating = true;
    notifyListeners();
    try {
      await _voucherService.updateAdminVoucher(id, payload);
      _adminVouchers = await _voucherService.getAdminVouchers();
      return (ok: true, message: 'Cập nhật mã giảm giá thành công.');
    } on VoucherException catch (e) {
      return (ok: false, message: e.message);
    } catch (_) {
      return (ok: false, message: 'Không thể cập nhật mã giảm giá.');
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<({bool ok, String message})> grantVoucherToUser(
    int voucherId, {
    required int userId,
    String? reason,
  }) async {
    if (_isMutating) return (ok: false, message: 'Đang xử lý...');
    _isMutating = true;
    notifyListeners();
    try {
      await _voucherService.grantVoucherToUser(
        voucherId,
        userId: userId,
        reason: reason,
      );
      _adminVouchers = await _voucherService.getAdminVouchers();
      return (
        ok: true,
        message: 'Đã cấp phát voucher cho khách hàng #$userId.',
      );
    } on VoucherException catch (e) {
      return (ok: false, message: e.message);
    } catch (_) {
      return (ok: false, message: 'Không thể cấp phát voucher.');
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<({bool ok, String message})> revokeUserVoucher(
    int userVoucherId,
    String reason,
  ) async {
    if (_isMutating) return (ok: false, message: 'Đang xử lý...');
    _isMutating = true;
    notifyListeners();
    try {
      await _voucherService.revokeUserVoucher(userVoucherId, reason);
      return (ok: true, message: 'Đã thu hồi voucher.');
    } on VoucherException catch (e) {
      return (ok: false, message: e.message);
    } catch (_) {
      return (ok: false, message: 'Không thể thu hồi voucher.');
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }
}
