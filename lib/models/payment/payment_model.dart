import 'package:app_stayly/core/utils/json_parse.dart';
import 'package:app_stayly/models/booking/booking_model.dart';

// MOCK_CARD, VNPAY, SEPAY_VA đã ngừng: không chọn được nữa, chỉ còn nhãn cho giao dịch cũ.
const List<String> kMockPaymentMethods = [
  'MOCK_WALLET',
  'MOCK_BANK',
  'SIMULATED',
];

String normalizeMockPaymentMethod(
  String? raw, {
  String fallback = 'MOCK_WALLET',
}) {
  final normalized = (raw ?? '').trim().toUpperCase();
  if (kMockPaymentMethods.contains(normalized)) {
    return normalized;
  }
  return fallback;
}

String mockPaymentMethodLabel(String? method) {
  switch ((method ?? '').trim().toUpperCase()) {
    case 'MOCK_WALLET':
      return 'Ví điện tử';
    case 'MOCK_BANK':
      return 'Chuyển khoản ngân hàng';
    case 'MOCK_CARD':
      return 'Thẻ thanh toán';
    case 'VNPAY':
      return 'VNPay';
    // Đã ngừng hỗ trợ SePay; giữ nhãn để hiển thị giao dịch cũ.
    case 'SEPAY_VA':
      return 'Chuyển khoản ngân hàng (SePay)';
    case 'SIMULATED':
    default:
      return 'Thanh toán trực tuyến';
  }
}

class PaymentModel {
  const PaymentModel({
    required this.id,
    required this.datPhongId,
    required this.maNguoiDung,
    required this.soTien,
    required this.trangThai,
    this.phuongThuc,
    this.orderId,
    this.transId,
    this.ghiChu,
    this.qrCodeUrl,
    this.noiDungChuyenKhoan,
    this.paidAt,
    this.expiredAt,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final int datPhongId;
  final int maNguoiDung;
  final double soTien;
  final String? phuongThuc;
  final String? orderId;
  final String? transId;
  final String trangThai;
  final String? ghiChu;
  final String? qrCodeUrl;
  final String? noiDungChuyenKhoan;
  final DateTime? paidAt;
  final DateTime? expiredAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get normalizedStatus => trangThai.trim().toUpperCase();

  String get normalizedMethod =>
      normalizeMockPaymentMethod(phuongThuc, fallback: 'SIMULATED');

  String get methodLabel => mockPaymentMethodLabel(phuongThuc);

  bool get isPaid => normalizedStatus == 'PAID';
  bool get isPending => normalizedStatus == 'PENDING';
  bool get isFailed => normalizedStatus == 'FAILED';
  bool get isCancelled => normalizedStatus == 'CANCELLED';

  bool get canRetry => isFailed || isCancelled;

  bool get isExpiredClient =>
      expiredAt != null && !expiredAt!.isAfter(DateTime.now());

  bool get hasGhiChu => ghiChu != null && ghiChu!.trim().isNotEmpty;

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: parseJsonInt(json['id']) ?? 0,
      datPhongId: parseJsonInt(json['dat_phong_id'] ?? json['datPhongId']) ?? 0,
      maNguoiDung:
          parseJsonInt(json['ma_nguoi_dung'] ?? json['maNguoiDung']) ?? 0,
      soTien: parseJsonDouble(json['so_tien'] ?? json['soTien']) ?? 0,
      phuongThuc: _nonEmptyString(json['phuong_thuc'] ?? json['phuongThuc']),
      orderId: _nonEmptyString(json['order_id'] ?? json['orderId']),
      transId: _nonEmptyString(json['trans_id'] ?? json['transId']),
      trangThai: (json['trang_thai'] ?? 'PENDING').toString(),
      ghiChu: _nonEmptyString(
        json['ghi_chu'] ??
            json['ghiChu'] ??
            json['result_message'] ??
            json['resultMessage'],
      ),
      qrCodeUrl: _nonEmptyString(json['qr_code_url'] ?? json['qrCodeUrl']),
      noiDungChuyenKhoan: _nonEmptyString(
        json['noi_dung_chuyen_khoan'] ?? json['noiDungChuyenKhoan'],
      ),
      paidAt: _toDateTime(json['paid_at']),
      expiredAt: _toDateTime(json['expired_at']),
      createdAt: _toDateTime(json['createdAt']),
      updatedAt: _toDateTime(json['updatedAt']),
    );
  }

  static String? _nonEmptyString(dynamic value) {
    if (value == null) return null;
    final str = value.toString().trim();
    return str.isEmpty ? null : str;
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value.toLocal();
    return DateTime.tryParse(value.toString())?.toLocal();
  }
}

class PaymentBookingSummary {
  const PaymentBookingSummary({
    required this.id,
    this.maPhong,
    required this.tenPhong,
    this.loaiPhongId,
    this.tenLoaiPhongSnapshot,
    this.soLuongPhongDat = 1,
    required this.ngayDen,
    required this.ngayDi,
    this.soLuongKhach,
    this.soNguoiLon,
    this.soTreEm = 0,
    this.soThuCung = 0,
    this.doTuoiTreEm = const [],
    this.giaDonVi,
    this.tienPhong,
    this.phuThuTreEm = 0,
    this.phuThuThuCung = 0,
    this.tamTinh,
    this.tenHangVipSnapshot,
    this.tyLeGiamVip = 0,
    this.tienGiamVip = 0,
    this.maVoucherSnapshot,
    this.tienGiamVoucher = 0,
    this.tongGiamGia = 0,
    this.trangThai,
    this.tongTien,
    this.holdExpiresAt,
    this.isHoldExpiredFlag,
    this.tenNguoiDat,
    this.sdtNguoiDat,
    this.emailNguoiDat,
    this.yeuCauDacBiet,
  });

  final int id;
  final int? maPhong;
  final String? tenNguoiDat;
  final String? sdtNguoiDat;
  final String? emailNguoiDat;
  final String? yeuCauDacBiet;
  final String tenPhong;
  final int? loaiPhongId;
  final String? tenLoaiPhongSnapshot;
  final int soLuongPhongDat;
  final DateTime ngayDen;
  final DateTime ngayDi;
  final int? soLuongKhach;
  final int? soNguoiLon;
  final int soTreEm;
  final int soThuCung;
  final List<int> doTuoiTreEm;
  final double? giaDonVi;
  final double? tienPhong;
  final double phuThuTreEm;
  final double phuThuThuCung;
  final double? tamTinh;
  final String? tenHangVipSnapshot;
  final double tyLeGiamVip;
  final double tienGiamVip;
  final String? maVoucherSnapshot;
  final double tienGiamVoucher;
  final double tongGiamGia;
  final String? trangThai;
  final double? tongTien;
  final DateTime? holdExpiresAt;
  final bool? isHoldExpiredFlag;

  bool get isHoldExpired {
    final normalized = (trangThai ?? '').trim().toLowerCase();
    if (normalized == 'expired') return true;
    if (normalized != 'pending') return false;
    if (holdExpiresAt != null) {
      return !holdExpiresAt!.isAfter(DateTime.now());
    }
    return isHoldExpiredFlag == true;
  }

  int get soDem => calculateStayUnits(ngayDen, ngayDi);

  String? get roomTypeSummaryText {
    final name = tenLoaiPhongSnapshot?.trim();
    if (name == null || name.isEmpty) return null;
    if (soLuongPhongDat > 1) return '$name • $soLuongPhongDat phòng';
    return name;
  }

  String get guestSummaryText => formatGuestBreakdownSummary(
    totalGuests: soLuongKhach ?? (soNguoiLon ?? 1) + soTreEm,
    adultsCount: soNguoiLon,
    childrenCount: soTreEm,
    childAges: doTuoiTreEm,
    petsCount: soThuCung,
    includeChildAges: true,
  );

  factory PaymentBookingSummary.fromJson(Map<String, dynamic> json) {
    final guestInfo = resolveBookingGuestBreakdown(json);
    return PaymentBookingSummary(
      id: parseJsonInt(json['id']) ?? 0,
      maPhong: parseJsonInt(json['ma_phong'] ?? json['maPhong']),
      tenPhong: (json['ten_phong'] ?? json['tenPhong'] ?? 'Phòng lưu trú')
          .toString(),
      loaiPhongId: parseJsonInt(json['loai_phong_id'] ?? json['loaiPhongId']),
      tenLoaiPhongSnapshot: PaymentModel._nonEmptyString(
        json['ten_loai_phong_snapshot'] ?? json['tenLoaiPhongSnapshot'],
      ),
      soLuongPhongDat:
          (parseJsonInt(
                    json['so_luong_phong_dat'] ?? json['soLuongPhongDat'],
                  ) ??
                  1)
              .clamp(1, 50),
      ngayDen:
          PaymentModel._toDateTime(json['ngay_den'] ?? json['ngayDen']) ??
          DateTime.now(),
      ngayDi:
          PaymentModel._toDateTime(json['ngay_di'] ?? json['ngayDi']) ??
          DateTime.now(),
      soLuongKhach: guestInfo.total,
      soNguoiLon: guestInfo.adults,
      soTreEm: guestInfo.children,
      soThuCung: guestInfo.pets,
      doTuoiTreEm: guestInfo.childAges,
      giaDonVi: parseJsonDouble(json['gia_don_vi'] ?? json['giaDonVi']),
      tienPhong: parseJsonDouble(json['tien_phong'] ?? json['tienPhong']),
      phuThuTreEm:
          parseJsonDouble(json['phu_thu_tre_em'] ?? json['phuThuTreEm']) ?? 0,
      phuThuThuCung:
          parseJsonDouble(json['phu_thu_thu_cung'] ?? json['phuThuThuCung']) ??
          0,
      tamTinh: parseJsonDouble(json['tam_tinh'] ?? json['tamTinh']),
      tenHangVipSnapshot: PaymentModel._nonEmptyString(
        json['ten_hang_vip_snapshot'] ?? json['tenHangVipSnapshot'],
      ),
      tyLeGiamVip:
          parseJsonDouble(json['ty_le_giam_vip'] ?? json['tyLeGiamVip']) ?? 0,
      tienGiamVip:
          parseJsonDouble(json['tien_giam_vip'] ?? json['tienGiamVip']) ?? 0,
      maVoucherSnapshot: PaymentModel._nonEmptyString(
        json['ma_voucher_snapshot'] ?? json['maVoucherSnapshot'],
      ),
      tienGiamVoucher:
          parseJsonDouble(
            json['tien_giam_voucher'] ?? json['tienGiamVoucher'],
          ) ??
          0,
      tongGiamGia:
          parseJsonDouble(json['tong_giam_gia'] ?? json['tongGiamGia']) ?? 0,
      trangThai: PaymentModel._nonEmptyString(
        json['trang_thai'] ?? json['trangThai'],
      ),
      tongTien: parseJsonDouble(json['tong_tien'] ?? json['tongTien']),
      holdExpiresAt: PaymentModel._toDateTime(
        json['hold_expires_at'] ??
            json['holdExpiresAt'] ??
            json['het_han_giu_cho'] ??
            json['hetHanGiuCho'],
      ),
      isHoldExpiredFlag: _toBoolNullable(
        json['is_hold_expired'] ?? json['isHoldExpired'],
      ),
      tenNguoiDat: PaymentModel._nonEmptyString(json['ten_nguoi_dat']),
      sdtNguoiDat: PaymentModel._nonEmptyString(json['sdt_nguoi_dat']),
      emailNguoiDat: PaymentModel._nonEmptyString(json['email_nguoi_dat']),
      yeuCauDacBiet: PaymentModel._nonEmptyString(json['yeu_cau_dac_biet']),
    );
  }

  static bool? _toBoolNullable(dynamic value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is num) return value != 0;
    final str = value.toString().trim().toLowerCase();
    if (str == 'true' || str == '1') return true;
    if (str == 'false' || str == '0') return false;
    return null;
  }
}

class PaymentSessionResult {
  const PaymentSessionResult({
    required this.booking,
    this.payment,
    this.message,
    this.alreadyConfirmed = false,
  });

  final PaymentBookingSummary booking;
  final PaymentModel? payment;
  final String? message;
  final bool alreadyConfirmed;

  bool get isPaid =>
      alreadyConfirmed ||
      payment?.isPaid == true ||
      const {
        'confirmed',
        'checked_in',
        'completed',
      }.contains(booking.trangThai?.toLowerCase().trim());

  double get displayAmount => payment?.soTien ?? booking.tongTien ?? 0;

  factory PaymentSessionResult.fromResponse(dynamic decoded) {
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Phản hồi thanh toán không hợp lệ.');
    }

    final payload = decoded['data'] is Map<String, dynamic>
        ? decoded['data'] as Map<String, dynamic>
        : decoded;
    final message = payload['message']?.toString();
    final item = payload['item'] is Map<String, dynamic>
        ? payload['item'] as Map<String, dynamic>
        : payload;

    final rawBooking = item['booking'];
    final rawPayment = item['payment'];
    if (rawBooking is! Map) {
      throw const FormatException('Thiếu dữ liệu đặt phòng trong phản hồi.');
    }
    final alreadyConfirmed =
        PaymentBookingSummary._toBoolNullable(
          item['alreadyConfirmed'] ??
              item['already_confirmed'] ??
              payload['alreadyConfirmed'] ??
              payload['already_confirmed'],
        ) ==
        true;

    return PaymentSessionResult(
      booking: PaymentBookingSummary.fromJson(
        Map<String, dynamic>.from(rawBooking),
      ),
      payment: rawPayment is Map
          ? PaymentModel.fromJson(Map<String, dynamic>.from(rawPayment))
          : null,
      message: (message != null && message.trim().isNotEmpty)
          ? message.trim()
          : null,
      alreadyConfirmed: alreadyConfirmed,
    );
  }
}

class PaymentRouteArgs {
  const PaymentRouteArgs({this.session, this.draft});

  final PaymentSessionResult? session;
  final BookingDraft? draft;
}

enum BookingPaymentErrorKind { none, expiredHold, roomUnavailable, other }

BookingPaymentErrorKind classifyBookingPaymentError(
  String? message, {
  int? statusCode,
}) {
  if (message == null || message.trim().isEmpty) {
    return BookingPaymentErrorKind.none;
  }

  if (statusCode != null &&
      statusCode != 400 &&
      statusCode != 409 &&
      statusCode != 410 &&
      statusCode != 422) {
    return BookingPaymentErrorKind.other;
  }

  final normalized = message.trim().toLowerCase();

  final isExpiredHold =
      normalized.contains('hết thời gian giữ chỗ') ||
      normalized.contains('hết hạn giữ chỗ') ||
      normalized.contains('không còn ở trạng thái chờ thanh toán') ||
      normalized.contains('đơn đặt phòng đã bị hủy') ||
      (normalized.contains('phiên thanh toán đã hết hạn') &&
          !normalized.contains('thử thanh toán lại'));
  if (isExpiredHold) {
    return BookingPaymentErrorKind.expiredHold;
  }

  final isRoomUnavailable =
      normalized.contains('phòng đã được đặt') ||
      normalized.contains('phòng đã bị đặt') ||
      normalized.contains('đang bị giữ') ||
      normalized.contains('đang được giữ') ||
      normalized.contains('đang có khách khác giữ chỗ') ||
      normalized.contains('đã hết phòng') ||
      normalized.contains('không còn khả dụng') ||
      normalized.contains('không còn trống');
  if (isRoomUnavailable) {
    return BookingPaymentErrorKind.roomUnavailable;
  }

  return BookingPaymentErrorKind.other;
}
