import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/core/utils/json_parse.dart';
import 'package:app_stayly/models/payment/payment_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:flutter/material.dart';

/// Số đêm / đơn vị tính giá phòng theo ngày lịch Việt Nam (UTC+7); đặt trong ngày (checkOut > checkIn) tính tối thiểu 1.
int calculateStayUnits(DateTime checkIn, DateTime checkOut) {
  final vnIn = toVietnamTime(checkIn);
  final vnOut = toVietnamTime(checkOut);
  if (!vnOut.isAfter(vnIn)) return 0;
  final start = DateTime.utc(vnIn.year, vnIn.month, vnIn.day);
  final end = DateTime.utc(vnOut.year, vnOut.month, vnOut.day);
  final diff = end.difference(start).inDays;
  return diff < 1 ? 1 : diff;
}

const int kMaxBookingNights = 30;

/// Chỉ dùng khi Backend không trả hạn giữ chỗ; khớp mặc định MOCK_PAYMENT_EXPIRE_MINUTES = 15 của Backend.
const Duration kBookingHoldFallback = Duration(minutes: 15);

bool hasAtLeastOneCalendarNight(DateTime checkIn, DateTime checkOut) {
  final vnIn = toVietnamTime(checkIn);
  final vnOut = toVietnamTime(checkOut);
  if (!vnOut.isAfter(vnIn)) return false;
  final start = DateTime.utc(vnIn.year, vnIn.month, vnIn.day);
  final end = DateTime.utc(vnOut.year, vnOut.month, vnOut.day);
  return end.difference(start).inDays >= 1;
}

String normalizeVietnamPhone(String raw) =>
    raw.trim().replaceAll(RegExp(r'[\s.-]+'), '');

final RegExp kVietnamPhoneRegex = RegExp(r'^(?:\+?84|0)(?:3|5|7|8|9)\d{8}$');

bool isValidVietnamPhone(String raw) {
  final normalized = normalizeVietnamPhone(raw);
  if (normalized.isEmpty) return false;
  return kVietnamPhoneRegex.hasMatch(normalized);
}

final RegExp kSimpleEmailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String bookingStatusLabel(String status) {
  switch (status.toLowerCase().trim()) {
    case 'pending':
      return 'Chờ thanh toán';
    case 'confirmed':
      return 'Đã xác nhận';
    case 'checked_in':
      return 'Đang lưu trú';
    case 'completed':
      return 'Hoàn thành';
    case 'expired':
      return 'Hết hạn';
    case 'cancelled':
      return 'Đã hủy';
    case 'no_show':
      return 'Không đến';
    default:
      return status.trim().isEmpty ? 'Không rõ' : status.trim();
  }
}

/// 3 nhóm trạng thái hiển thị trên màn hình Chuyến đi của khách hàng
/// (ánh xạ đầy đủ 7 trạng thái `DatPhong.trang_thai` ở Backend mà không làm mất nghiệp vụ).
enum TripTabGroup { upcoming, completed, cancelled }

class BookingRefundModel {
  const BookingRefundModel({
    required this.id,
    required this.datPhongId,
    this.thanhToanId,
    required this.soTienGoc,
    required this.tyLeHoan,
    required this.soTienHoan,
    required this.trangThai,
    this.lyDo,
    this.processedAt,
    this.createdAt,
  });

  final int id;
  final int datPhongId;
  final int? thanhToanId;
  final double soTienGoc;
  final int tyLeHoan;
  final double soTienHoan;
  final String trangThai;
  final String? lyDo;
  final DateTime? processedAt;
  final DateTime? createdAt;

  String get normalizedStatus => trangThai.toUpperCase().trim();
  bool get isCompleted => normalizedStatus == 'COMPLETED';
  bool get isRejected => normalizedStatus == 'REJECTED';

  String get statusLabel {
    switch (normalizedStatus) {
      case 'COMPLETED':
        return 'Đã hoàn tiền';
      case 'REJECTED':
        return 'Từ chối hoàn tiền';
      case 'PENDING':
      default:
        return 'Đang xử lý hoàn tiền';
    }
  }

  factory BookingRefundModel.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic value) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? 0;
    }

    int? toIntOrNull(dynamic value) {
      if (value == null) return null;
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value.toString());
    }

    double toDouble(dynamic value) {
      if (value is num) return value.toDouble();
      return double.tryParse(value?.toString() ?? '') ?? 0;
    }

    DateTime? toDate(dynamic value) {
      if (value == null) return null;
      if (value is DateTime) return value.toLocal();
      return DateTime.tryParse(value.toString())?.toLocal();
    }

    final rawReason = json['ly_do']?.toString().trim();
    return BookingRefundModel(
      id: toInt(json['id']),
      datPhongId: toInt(json['dat_phong_id'] ?? json['datPhongId']),
      thanhToanId: toIntOrNull(json['thanh_toan_id'] ?? json['thanhToanId']),
      soTienGoc: toDouble(json['so_tien_goc'] ?? json['soTienGoc']),
      tyLeHoan: toInt(json['ty_le_hoan'] ?? json['tyLeHoan']),
      soTienHoan: toDouble(json['so_tien_hoan'] ?? json['soTienHoan']),
      trangThai: (json['trang_thai'] ?? json['trangThai'] ?? 'PENDING')
          .toString(),
      lyDo: (rawReason != null && rawReason.isNotEmpty) ? rawReason : null,
      processedAt: toDate(json['processed_at'] ?? json['processedAt']),
      createdAt: toDate(json['createdAt']),
    );
  }
}

class RefundPreviewModel {
  const RefundPreviewModel({
    required this.bookingId,
    required this.trangThai,
    required this.canCancel,
    required this.requiresRefund,
    required this.daysBeforeCheckIn,
    required this.tyLeHoan,
    required this.soTienGoc,
    required this.soTienHoan,
    required this.policyNote,
  });

  final int bookingId;
  final String trangThai;
  final bool canCancel;
  final bool requiresRefund;
  final int daysBeforeCheckIn;
  final int tyLeHoan;
  final double soTienGoc;
  final double soTienHoan;
  final String policyNote;

  factory RefundPreviewModel.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic value) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? 0;
    }

    double toDouble(dynamic value) {
      if (value is num) return value.toDouble();
      return double.tryParse(value?.toString() ?? '') ?? 0;
    }

    return RefundPreviewModel(
      bookingId: toInt(json['booking_id'] ?? json['bookingId']),
      trangThai: (json['trang_thai'] ?? json['trangThai'] ?? '').toString(),
      canCancel: json['can_cancel'] == true || json['canCancel'] == true,
      requiresRefund:
          json['requires_refund'] == true || json['requiresRefund'] == true,
      daysBeforeCheckIn: toInt(
        json['days_before_check_in'] ?? json['daysBeforeCheckIn'],
      ),
      tyLeHoan: toInt(json['ty_le_hoan'] ?? json['tyLeHoan']),
      soTienGoc: toDouble(json['so_tien_goc'] ?? json['soTienGoc']),
      soTienHoan: toDouble(json['so_tien_hoan'] ?? json['soTienHoan']),
      policyNote: (json['policy_note'] ?? json['policyNote'] ?? '').toString(),
    );
  }
}

List<int> parseBookingChildAges(Map<String, dynamic> json) {
  final direct = json['do_tuoi_tre_em'] ?? json['doTuoiTreEm'];
  if (direct is List) {
    return direct
        .map((item) => item is num ? item.toInt() : int.tryParse('$item'))
        .whereType<int>()
        .where((age) => age >= 0 && age <= 17)
        .toList(growable: false);
  }
  final relations = json['TreEmDatPhong'] ?? json['treEmDatPhong'];
  if (relations is List) {
    return relations
        .whereType<Map<String, dynamic>>()
        .where((item) => item['isDeleted'] != true)
        .map((item) {
          final raw = item['tuoi'];
          return raw is num ? raw.toInt() : int.tryParse('$raw');
        })
        .whereType<int>()
        .where((age) => age >= 0 && age <= 17)
        .toList(growable: false);
  }
  return const [];
}

/// Chuẩn hóa cơ cấu khách (an toàn cả với dữ liệu cũ chưa backfill).
({int total, int adults, int children, int pets, List<int> childAges})
resolveBookingGuestBreakdown(Map<String, dynamic> json) {
  int? readInt(List<String> keys) {
    for (final key in keys) {
      final raw = json[key];
      if (raw == null) continue;
      if (raw is int) return raw;
      if (raw is num) return raw.toInt();
      final parsed = int.tryParse(raw.toString());
      if (parsed != null) return parsed;
    }
    return null;
  }

  final childAges = parseBookingChildAges(json);
  final rawTotal = readInt(const ['so_luong_khach', 'soLuongKhach']);
  final rawAdults = readInt(const ['so_nguoi_lon', 'soNguoiLon']);
  final rawChildren = readInt(const ['so_tre_em', 'soTreEm']);
  final rawPets = readInt(const ['so_thu_cung', 'soThuCung']) ?? 0;

  final children = rawChildren ?? childAges.length;
  var adults = rawAdults ?? (rawTotal != null ? rawTotal - children : 1);
  if (rawTotal != null && children == 0 && rawTotal > adults + children) {
    adults = rawTotal;
  }
  if (adults < 1) adults = 1;
  final total = adults + children;

  return (
    total: total,
    adults: adults,
    children: children,
    pets: rawPets < 0 ? 0 : rawPets,
    childAges: childAges,
  );
}

/// Ngưỡng tuổi trẻ em đồng bộ với backend: <6 miễn phí, 6–11 tính phụ thu, >=12 tính nhóm người lớn.
const int kChildFreeMaxAge = 5;
const int kChildSurchargeMinAge = 6;
const int kChildSurchargeMaxAge = 11;
const int kChildAdultMinAge = 12;

int countChargeableChildren(List<int> childAges) => childAges
    .where(
      (age) => age >= kChildSurchargeMinAge && age <= kChildSurchargeMaxAge,
    )
    .length;

String formatChildAgeLabel(int age) => age <= 0 ? 'Dưới 1 tuổi' : '$age tuổi';

String formatGuestBreakdownSummary({
  required int totalGuests,
  int? adultsCount,
  int childrenCount = 0,
  List<int> childAges = const [],
  int petsCount = 0,
  bool includeChildAges = false,
}) {
  final adults = (adultsCount != null && adultsCount >= 1)
      ? adultsCount
      : (totalGuests - childrenCount).clamp(1, 999);
  final parts = <String>['$adults người lớn'];
  if (childrenCount > 0) {
    if (includeChildAges && childAges.isNotEmpty) {
      final ageText = childAges
          .map((age) => age <= 0 ? '<1 tuổi' : '$age tuổi')
          .join(', ');
      parts.add('$childrenCount trẻ em ($ageText)');
    } else {
      parts.add('$childrenCount trẻ em');
    }
  }
  if (petsCount > 0) {
    parts.add('$petsCount thú cưng');
  }
  return parts.join(', ');
}

class BookingModel {
  final int id;
  final int maPhong;
  final int? loaiPhongId;
  final String? tenLoaiPhongSnapshot;
  final int soLuongPhongDat;
  final DateTime ngayDen;
  final DateTime ngayDi;
  final int soLuongKhach;
  final int soNguoiLon;
  final int soTreEm;
  final int soThuCung;
  final List<int> doTuoiTreEm;
  final double? giaDonVi;
  final double? tienPhong;
  final double phuThuTreEm;
  final double phuThuThuCung;
  final double? tamTinh;
  final int? hangVipId;
  final String? tenHangVipSnapshot;
  final double tyLeGiamVip;
  final double tienGiamVip;
  final int? voucherId;
  final String? maVoucherSnapshot;
  final double tienGiamVoucher;
  final double tongGiamGia;
  final double? tongTien;
  final int maNguoiDat;
  final String trangThai;
  final DateTime? hetHanGiuCho;
  final String? tenNguoiDat;
  final String? sdtNguoiDat;
  final String? emailNguoiDat;
  final String? yeuCauDacBiet;
  final DateTime? checkInThucTe;
  final DateTime? checkOutThucTe;
  final DateTime? ngayHuy;
  final String? lyDoHuy;
  final DateTime? holdExpiresAt;
  final bool? isHoldExpiredFlag;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final RoomModel? phong;
  final List<PaymentModel> thanhToan;
  final BookingRefundModel? hoanTien;
  final bool hasReview;
  final int? reviewId;

  const BookingModel({
    required this.id,
    required this.maPhong,
    this.loaiPhongId,
    this.tenLoaiPhongSnapshot,
    this.soLuongPhongDat = 1,
    required this.ngayDen,
    required this.ngayDi,
    required this.soLuongKhach,
    this.soNguoiLon = 1,
    this.soTreEm = 0,
    this.soThuCung = 0,
    this.doTuoiTreEm = const [],
    this.giaDonVi,
    this.tienPhong,
    this.phuThuTreEm = 0,
    this.phuThuThuCung = 0,
    this.tamTinh,
    this.hangVipId,
    this.tenHangVipSnapshot,
    this.tyLeGiamVip = 0,
    this.tienGiamVip = 0,
    this.voucherId,
    this.maVoucherSnapshot,
    this.tienGiamVoucher = 0,
    this.tongGiamGia = 0,
    this.tongTien,
    required this.maNguoiDat,
    required this.trangThai,
    this.hetHanGiuCho,
    this.tenNguoiDat,
    this.sdtNguoiDat,
    this.emailNguoiDat,
    this.yeuCauDacBiet,
    this.checkInThucTe,
    this.checkOutThucTe,
    this.ngayHuy,
    this.lyDoHuy,
    this.holdExpiresAt,
    this.isHoldExpiredFlag,
    this.createdAt,
    this.updatedAt,
    this.phong,
    this.thanhToan = const [],
    this.hoanTien,
    this.hasReview = false,
    this.reviewId,
  });

  int get soDem => calculateStayUnits(ngayDen, ngayDi);

  String? get roomTypeSummaryText {
    final name = tenLoaiPhongSnapshot?.trim();
    if (name == null || name.isEmpty) return null;
    return '$name • $soLuongPhongDat phòng';
  }

  String get guestSummaryText => formatGuestBreakdownSummary(
    totalGuests: soLuongKhach,
    adultsCount: soNguoiLon,
    childrenCount: soTreEm,
    childAges: doTuoiTreEm,
    petsCount: soThuCung,
    includeChildAges: true,
  );

  String get _normalizedStatus => trangThai.toLowerCase().trim();
  bool get isPending => _normalizedStatus == 'pending';
  bool get isConfirmed => _normalizedStatus == 'confirmed';
  bool get isCheckedIn => _normalizedStatus == 'checked_in';
  bool get isCompleted => _normalizedStatus == 'completed';
  bool get isExpired => _normalizedStatus == 'expired';
  bool get isCancelled => _normalizedStatus == 'cancelled';
  bool get isNoShow => _normalizedStatus == 'no_show';

  bool get isUpcoming => isConfirmed || isCheckedIn;

  /// Phân nhóm hiển thị cho 3 tab màn hình Chuyến đi của khách hàng:
  /// - `upcoming` (Sắp tới): `pending` còn hạn giữ chỗ, `confirmed`, `checked_in`.
  /// - `completed` (Hoàn tất): `completed`.
  /// - `cancelled` (Đã hủy): `cancelled`, `expired`, `no_show`, và `pending` đã quá hạn giữ chỗ.
  TripTabGroup get tripTabGroup {
    if (isCompleted) return TripTabGroup.completed;
    if (isCancelled ||
        isExpired ||
        isNoShow ||
        (isPending && !hasPaidPayment && isPaymentHoldExpired)) {
      return TripTabGroup.cancelled;
    }
    return TripTabGroup.upcoming;
  }

  bool get canCancel =>
      (isPending || isConfirmed) &&
      !(isPending && !hasPaidPayment && isPaymentHoldExpired) &&
      ngayDi.toLocal().isAfter(DateTime.now());

  bool get canWriteReview => isCompleted && hasPaidPayment && !hasReview;

  /// Đang lưu trú (`checked_in`) không thể hủy trực tiếp trên app, cần liên hệ chủ phòng.
  bool get requiresHostContactForCancel => isCheckedIn;

  DateTime? get effectiveHoldExpiresAt {
    if (!isPending || hasPaidPayment) return null;
    if (holdExpiresAt != null) return holdExpiresAt;
    if (hetHanGiuCho != null) return hetHanGiuCho;
    final latest = latestPayment;
    if (latest?.expiredAt != null) return latest!.expiredAt;
    return createdAt?.add(kBookingHoldFallback);
  }

  bool get isPaymentHoldExpired {
    if (isExpired) return true;
    if (!isPending || hasPaidPayment) return false;
    final now = DateTime.now();
    final deadline = holdExpiresAt ?? hetHanGiuCho;
    if (deadline != null) {
      return !deadline.isAfter(now);
    }
    if (isHoldExpiredFlag == true) return true;
    final latest = latestPayment;
    if (latest != null) {
      if (latest.isPending) return latest.isExpiredClient;
      if (latest.isCancelled || latest.isFailed) {
        return latest.isExpiredClient ||
            (latest.ghiChu?.toLowerCase().contains('hết hạn') ?? false);
      }
      return false;
    }
    if (createdAt != null) {
      return !createdAt!.add(kBookingHoldFallback).isAfter(now);
    }
    return false;
  }

  String get displayStatusText => bookingStatusLabel(trangThai);

  Color get statusTextColor {
    if (isCheckedIn) return const Color(0xFF00695C);
    if (isCompleted) return const Color(0xFF2E7D32);
    if (isConfirmed) return const Color(0xFF1565C0);
    if (isExpired) return const Color(0xFFC62828);
    if (isPending) return const Color(0xFFE65100);
    if (isNoShow) return const Color(0xFF6A1B9A);
    if (isCancelled) return const Color(0xFF757575);
    return const Color(0xFF222222);
  }

  Color get statusBackgroundColor {
    if (isCheckedIn) return const Color(0xFFE0F2F1);
    if (isCompleted) return const Color(0xFFE8F5E9);
    if (isConfirmed) return const Color(0xFFE3F2FD);
    if (isExpired) return const Color(0xFFFFEBEE);
    if (isPending) return const Color(0xFFFFF3E0);
    if (isNoShow) return const Color(0xFFF3E5F5);
    if (isCancelled) return const Color(0xFFF5F5F5);
    return const Color(0xFFF7F7F7);
  }

  IconData get statusIcon {
    if (isCheckedIn) return Icons.meeting_room_outlined;
    if (isCompleted) return Icons.check_circle_outline_rounded;
    if (isConfirmed) return Icons.verified_outlined;
    if (isExpired) return Icons.timer_off_outlined;
    if (isPending) return Icons.schedule_rounded;
    if (isNoShow) return Icons.person_off_outlined;
    if (isCancelled) return Icons.cancel_outlined;
    return Icons.info_outline_rounded;
  }

  PaymentModel? get paidPayment {
    for (final p in thanhToan) {
      if (p.isPaid) return p;
    }
    return null;
  }

  bool get hasPaidPayment => paidPayment != null;

  PaymentModel? get latestPayment =>
      thanhToan.isNotEmpty ? thanhToan.first : null;

  PaymentModel? get successfulPayment => paidPayment ?? latestPayment;

  double get totalPaidOrEstimated {
    if (tongTien != null && tongTien! > 0) {
      return tongTien!;
    }
    if (successfulPayment != null && successfulPayment!.soTien > 0) {
      return successfulPayment!.soTien;
    }
    final nightly = giaDonVi ?? phong?.giaTien ?? 0;
    return nightly * (soDem > 0 ? soDem : 1) * soLuongPhongDat;
  }

  double get roomSubtotalAmount {
    if (tienPhong != null && tienPhong! > 0) return tienPhong!;
    final computed = totalPaidOrEstimated - phuThuTreEm - phuThuThuCung;
    return computed > 0 ? computed : totalPaidOrEstimated;
  }

  String get locationDisplayText {
    if (phong != null) {
      return phong!.diaDiemHienThi;
    }
    return 'Việt Nam';
  }

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    final guestInfo = resolveBookingGuestBreakdown(json);
    final hetHan = _toDateTime(json['het_han_giu_cho'] ?? json['hetHanGiuCho']);
    final rawReview = json['BinhLuan'];
    final activeReview =
        rawReview is Map<String, dynamic> && rawReview['isDeleted'] != true
        ? rawReview
        : null;
    final parsedReviewId =
        parseJsonInt(json['review_id'] ?? json['reviewId']) ??
        (activeReview != null ? parseJsonInt(activeReview['id']) : null);
    final parsedHasReview =
        _toBool(json['has_review'] ?? json['hasReview']) ??
        (parsedReviewId != null && parsedReviewId > 0);
    final rawRefund = json['HoanTien'] ?? json['hoanTien'] ?? json['refund'];
    final parsedRefund =
        rawRefund is Map<String, dynamic> && rawRefund['isDeleted'] != true
        ? BookingRefundModel.fromJson(rawRefund)
        : null;

    final rawRoomType = json['LoaiPhong'] is Map<String, dynamic>
        ? json['LoaiPhong'] as Map<String, dynamic>
        : null;
    final parsedRoomQty =
        (parseJsonInt(json['so_luong_phong_dat'] ?? json['soLuongPhongDat']) ??
                1)
            .clamp(1, 50);

    return BookingModel(
      id: parseJsonInt(json['id']) ?? 0,
      maPhong: parseJsonInt(json['ma_phong'] ?? json['maPhong']) ?? 0,
      loaiPhongId: parseJsonInt(
        json['loai_phong_id'] ?? json['loaiPhongId'] ?? rawRoomType?['id'],
      ),
      tenLoaiPhongSnapshot: _nonEmptyString(
        json['ten_loai_phong_snapshot'] ??
            json['tenLoaiPhongSnapshot'] ??
            rawRoomType?['ten_loai_phong'] ??
            rawRoomType?['tenLoaiPhong'],
      ),
      soLuongPhongDat: parsedRoomQty,
      ngayDen:
          _toDateTime(json['ngay_den'] ?? json['ngayDen']) ?? DateTime.now(),
      ngayDi: _toDateTime(json['ngay_di'] ?? json['ngayDi']) ?? DateTime.now(),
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
      hangVipId: parseJsonInt(json['hang_vip_id'] ?? json['hangVipId']),
      tenHangVipSnapshot: _nonEmptyString(
        json['ten_hang_vip_snapshot'] ?? json['tenHangVipSnapshot'],
      ),
      tyLeGiamVip:
          parseJsonDouble(json['ty_le_giam_vip'] ?? json['tyLeGiamVip']) ?? 0,
      tienGiamVip:
          parseJsonDouble(json['tien_giam_vip'] ?? json['tienGiamVip']) ?? 0,
      voucherId: parseJsonInt(json['voucher_id'] ?? json['voucherId']),
      maVoucherSnapshot: _nonEmptyString(
        json['ma_voucher_snapshot'] ?? json['maVoucherSnapshot'],
      ),
      tienGiamVoucher:
          parseJsonDouble(
            json['tien_giam_voucher'] ?? json['tienGiamVoucher'],
          ) ??
          0,
      tongGiamGia:
          parseJsonDouble(json['tong_giam_gia'] ?? json['tongGiamGia']) ?? 0,
      tongTien: parseJsonDouble(json['tong_tien'] ?? json['tongTien']),
      maNguoiDat: parseJsonInt(json['ma_nguoi_dat'] ?? json['maNguoiDat']) ?? 0,
      trangThai: (json['trang_thai'] ?? json['trangThai'] ?? 'pending')
          .toString(),
      hetHanGiuCho: hetHan,
      tenNguoiDat: _nonEmptyString(
        json['ten_nguoi_dat'] ?? json['tenNguoiDat'],
      ),
      sdtNguoiDat: _nonEmptyString(
        json['sdt_nguoi_dat'] ?? json['sdtNguoiDat'],
      ),
      emailNguoiDat: _nonEmptyString(
        json['email_nguoi_dat'] ?? json['emailNguoiDat'],
      ),
      yeuCauDacBiet: _nonEmptyString(
        json['yeu_cau_dac_biet'] ?? json['yeuCauDacBiet'],
      ),
      checkInThucTe: _toDateTime(
        json['check_in_thuc_te'] ?? json['checkInThucTe'],
      ),
      checkOutThucTe: _toDateTime(
        json['check_out_thuc_te'] ?? json['checkOutThucTe'],
      ),
      ngayHuy: _toDateTime(json['ngay_huy'] ?? json['ngayHuy']),
      lyDoHuy: _nonEmptyString(json['ly_do_huy'] ?? json['lyDoHuy']),
      holdExpiresAt:
          _toDateTime(json['hold_expires_at'] ?? json['holdExpiresAt']) ??
          hetHan,
      isHoldExpiredFlag: _toBool(
        json['is_hold_expired'] ?? json['isHoldExpired'],
      ),
      createdAt: _toDateTime(json['createdAt']),
      updatedAt: _toDateTime(json['updatedAt']),
      phong: json['Phong'] is Map<String, dynamic>
          ? RoomModel.fromJson(json['Phong'] as Map<String, dynamic>)
          : null,
      thanhToan: json['ThanhToan'] is List
          ? (json['ThanhToan'] as List)
                .whereType<Map<String, dynamic>>()
                .map(PaymentModel.fromJson)
                .toList()
          : const [],
      hoanTien: parsedRefund,
      hasReview: parsedHasReview,
      reviewId: parsedReviewId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ma_phong': maPhong,
      if (loaiPhongId != null) 'loai_phong_id': loaiPhongId,
      'so_luong_phong_dat': soLuongPhongDat,
      'ngay_den': ngayDen.toUtc().toIso8601String(),
      'ngay_di': ngayDi.toUtc().toIso8601String(),
      'so_luong_khach': soLuongKhach,
      'so_nguoi_lon': soNguoiLon,
      'so_tre_em': soTreEm,
      'do_tuoi_tre_em': doTuoiTreEm,
      'so_thu_cung': soThuCung,
      'ma_nguoi_dat': maNguoiDat,
      'trang_thai': trangThai,
    };
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value.toLocal();
    return DateTime.tryParse(value.toString())?.toLocal();
  }

  static String? _nonEmptyString(dynamic value) {
    if (value == null) return null;
    final str = value.toString().trim();
    return str.isEmpty ? null : str;
  }

  static bool? _toBool(dynamic value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is num) return value != 0;
    final normalized = value.toString().trim().toLowerCase();
    if (normalized == 'true' || normalized == '1') return true;
    if (normalized == 'false' || normalized == '0') return false;
    return null;
  }
}

class BookingDraft {
  const BookingDraft({
    required this.roomId,
    required this.roomName,
    this.roomTypeId,
    this.roomTypeName,
    this.roomQuantity = 1,
    this.maxRoomQuantity,
    required this.checkIn,
    required this.checkOut,
    required this.guestCount,
    this.adultsCount,
    this.childrenCount = 0,
    this.childrenAges = const [],
    this.petsCount = 0,
    this.petsAllowed = false,
    this.maxPets = 0,
    required this.nightlyPrice,
    this.childSurchargePerNight = 0,
    this.petSurchargePerNight = 0,
    this.roomAddress,
    this.roomImageUrl,
    this.hostName,
    this.maxGuests,
    this.guestName,
    this.guestPhone,
    this.guestEmail,
    this.specialRequest,
    this.voucherCode,
    this.voucherKhachHangId,
  });

  final int roomId;
  final String roomName;
  final int? roomTypeId;
  final String? roomTypeName;
  final int roomQuantity;
  final int? maxRoomQuantity;
  final DateTime checkIn;
  final DateTime checkOut;
  final int guestCount;
  final int? adultsCount;
  final int childrenCount;
  final List<int> childrenAges;
  final int petsCount;
  final bool petsAllowed;
  final int maxPets;
  final double nightlyPrice;
  final double childSurchargePerNight;
  final double petSurchargePerNight;
  final String? roomAddress;
  final String? roomImageUrl;
  final String? hostName;
  final int? maxGuests;
  final String? guestName;
  final String? guestPhone;
  final String? guestEmail;
  final String? specialRequest;
  final String? voucherCode;
  final int? voucherKhachHangId;

  BookingDraft copyWithContact({
    String? guestName,
    String? guestPhone,
    String? guestEmail,
    String? specialRequest,
    String? voucherCode,
    int? voucherKhachHangId,
    bool clearVoucher = false,
  }) {
    return BookingDraft(
      roomId: roomId,
      roomName: roomName,
      roomTypeId: roomTypeId,
      roomTypeName: roomTypeName,
      roomQuantity: roomQuantity,
      maxRoomQuantity: maxRoomQuantity,
      checkIn: checkIn,
      checkOut: checkOut,
      guestCount: guestCount,
      adultsCount: adultsCount,
      childrenCount: childrenCount,
      childrenAges: childrenAges,
      petsCount: petsCount,
      petsAllowed: petsAllowed,
      maxPets: maxPets,
      nightlyPrice: nightlyPrice,
      childSurchargePerNight: childSurchargePerNight,
      petSurchargePerNight: petSurchargePerNight,
      roomAddress: roomAddress,
      roomImageUrl: roomImageUrl,
      hostName: hostName,
      maxGuests: maxGuests,
      guestName: guestName ?? this.guestName,
      guestPhone: guestPhone ?? this.guestPhone,
      guestEmail: guestEmail ?? this.guestEmail,
      specialRequest: specialRequest ?? this.specialRequest,
      voucherCode: clearVoucher ? null : (voucherCode ?? this.voucherCode),
      voucherKhachHangId: clearVoucher
          ? null
          : (voucherKhachHangId ?? this.voucherKhachHangId),
    );
  }

  String? get roomTypeSummaryText {
    final name = roomTypeName?.trim();
    if (name == null || name.isEmpty) return null;
    return '$name • $roomQuantity phòng';
  }

  int get effectiveAdults {
    if (adultsCount != null && adultsCount! >= 1) return adultsCount!;
    final derived = guestCount - childrenCount;
    return derived >= 1 ? derived : 1;
  }

  int get effectiveTotalGuests => effectiveAdults + childrenCount;

  String get guestSummaryText => formatGuestBreakdownSummary(
    totalGuests: effectiveTotalGuests,
    adultsCount: effectiveAdults,
    childrenCount: childrenCount,
    childAges: childrenAges,
    petsCount: petsCount,
    includeChildAges: true,
  );

  int get totalNights => calculateStayUnits(checkIn, checkOut);

  int get chargeableChildrenCount => countChargeableChildren(childrenAges);

  double get roomSubtotal =>
      nightlyPrice.roundToDouble() * totalNights * roomQuantity;

  double get childSurchargeTotal =>
      chargeableChildrenCount *
      (childSurchargePerNight > 0
          ? childSurchargePerNight.roundToDouble()
          : 0.0) *
      totalNights;

  double get petSurchargeTotal =>
      petsCount *
      (petSurchargePerNight > 0 ? petSurchargePerNight.roundToDouble() : 0.0) *
      totalNights;

  double get estimatedTotal =>
      roomSubtotal + childSurchargeTotal + petSurchargeTotal;

  Map<String, dynamic> toJson() => {
    'ma_phong': roomId,
    if (roomTypeId != null) 'loai_phong_id': roomTypeId,
    if (roomTypeId != null || roomQuantity > 1)
      'so_luong_phong_dat': roomQuantity,
    'ngay_den': checkIn.toUtc().toIso8601String(),
    'ngay_di': checkOut.toUtc().toIso8601String(),
    'so_luong_khach': effectiveTotalGuests,
    'so_nguoi_lon': effectiveAdults,
    'so_tre_em': childrenCount,
    'do_tuoi_tre_em': childrenAges,
    'so_thu_cung': petsCount,
    if (guestName != null && guestName!.trim().isNotEmpty)
      'ten_nguoi_dat': guestName!.trim(),
    if (guestPhone != null && guestPhone!.trim().isNotEmpty)
      'sdt_nguoi_dat': guestPhone!.trim(),
    if (guestEmail != null && guestEmail!.trim().isNotEmpty)
      'email_nguoi_dat': guestEmail!.trim(),
    if (specialRequest != null && specialRequest!.trim().isNotEmpty)
      'yeu_cau_dac_biet': specialRequest!.trim(),
    if (voucherCode != null && voucherCode!.trim().isNotEmpty)
      'voucher_code': voucherCode!.trim().toUpperCase(),
    if (voucherKhachHangId != null && voucherKhachHangId! > 0)
      'voucher_khach_hang_id': voucherKhachHangId,
  };
}

/// Loại chặn lịch khả dụng phía Khách thuê (phi định danh, tuyệt đối không lộ PII).
enum BookingAvailabilityBlockType { booked, holding }

enum StayNightStatus { available, holding, booked }

class BookingUnavailableRange {
  const BookingUnavailableRange({
    required this.checkIn,
    required this.checkOut,
    this.blockType = BookingAvailabilityBlockType.booked,
    this.holdExpiresAt,
  });

  final DateTime checkIn;
  final DateTime checkOut;
  final BookingAvailabilityBlockType blockType;
  final DateTime? holdExpiresAt;

  bool get isBooked => blockType == BookingAvailabilityBlockType.booked;
  bool get isHolding => blockType == BookingAvailabilityBlockType.holding;

  bool isActiveAt([DateTime? now]) {
    if (!isHolding) return true;
    final expiry = holdExpiresAt;
    if (expiry == null) return true;
    return expiry.toLocal().isAfter(now ?? DateTime.now());
  }

  DateTime get checkInDateOnly {
    final local = checkIn.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  DateTime get checkOutDateOnly {
    final local = checkOut.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  bool occupiesStayNight(DateTime day) {
    final target = DateTime(day.year, day.month, day.day);
    final startDay = checkInDateOnly;
    final endDay = checkOutDateOnly;
    if (!endDay.isAfter(startDay)) {
      return target.isAtSameMomentAs(startDay);
    }
    return !target.isBefore(startDay) && target.isBefore(endDay);
  }

  bool isCheckOutDay(DateTime day) {
    final target = DateTime(day.year, day.month, day.day);
    final startDay = checkInDateOnly;
    final endDay = checkOutDateOnly;
    return endDay.isAfter(startDay) && target.isAtSameMomentAs(endDay);
  }

  factory BookingUnavailableRange.fromJson(Map<String, dynamic> json) {
    final rawType =
        (json['loai_chan'] ??
                json['block_type'] ??
                json['blockType'] ??
                json['trang_thai'] ??
                json['status'] ??
                'BOOKED')
            .toString()
            .trim()
            .toUpperCase();
    final blockType =
        (rawType == 'HOLD' || rawType == 'HOLDING' || rawType == 'PENDING')
        ? BookingAvailabilityBlockType.holding
        : BookingAvailabilityBlockType.booked;
    final rawExpiry =
        json['hold_expires_at'] ??
        json['holdExpiresAt'] ??
        json['het_han_giu_cho'];
    DateTime? parsedExpiry;
    if (rawExpiry is DateTime) {
      parsedExpiry = rawExpiry.toLocal();
    } else if (rawExpiry != null && rawExpiry.toString().trim().isNotEmpty) {
      parsedExpiry = DateTime.tryParse(rawExpiry.toString().trim())?.toLocal();
    }

    return BookingUnavailableRange(
      checkIn: _parseDateTime(json['ngay_den'] ?? json['checkIn']),
      checkOut: _parseDateTime(json['ngay_di'] ?? json['checkOut']),
      blockType: blockType,
      holdExpiresAt: parsedExpiry,
    );
  }

  bool contains(DateTime day) {
    final dayStart = DateTime(day.year, day.month, day.day);
    final dayEnd = dayStart.add(const Duration(days: 1));
    return checkIn.toLocal().isBefore(dayEnd) &&
        checkOut.toLocal().isAfter(dayStart);
  }

  bool overlapsRange(DateTime start, DateTime end) {
    final localStart = start.toLocal();
    final localEnd = end.toLocal();
    return checkIn.toLocal().isBefore(localEnd) &&
        checkOut.toLocal().isAfter(localStart);
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value is DateTime) return value.toLocal();
    final raw = value?.toString().trim() ?? '';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      throw const FormatException('Khoảng ngày giờ phòng không hợp lệ.');
    }
    return parsed.toLocal();
  }
}

bool canSelectCalendarDayForRanges({
  required DateTime day,
  required DateTime? selectedStartDay,
  required DateTime? selectedEndDay,
  required List<BookingUnavailableRange> unavailableRanges,
  required TimeOfDay checkInTime,
  required TimeOfDay checkOutTime,
  DateTime? now,
}) {
  final effectiveNow = now ?? DateTime.now();
  bool overlapsAny(DateTime start, DateTime end) {
    for (final range in unavailableRanges) {
      if (!range.isActiveAt(effectiveNow)) continue;
      if (range.overlapsRange(start, end)) return true;
    }
    return false;
  }

  DateTimeRange resolveRange(DateTime startDay, DateTime endDay) {
    final rangeStart = DateTime(
      startDay.year,
      startDay.month,
      startDay.day,
      checkInTime.hour,
      checkInTime.minute,
    );
    var rangeEnd = DateTime(
      endDay.year,
      endDay.month,
      endDay.day,
      checkOutTime.hour,
      checkOutTime.minute,
    );
    if (endDay == startDay && !rangeEnd.isAfter(rangeStart)) {
      rangeEnd = rangeStart.add(const Duration(hours: 4));
    }
    return DateTimeRange(start: rangeStart, end: rangeEnd);
  }

  final normalizedDay = DateUtils.dateOnly(day);
  final checkInAtDay = DateTime(
    normalizedDay.year,
    normalizedDay.month,
    normalizedDay.day,
    checkInTime.hour,
    checkInTime.minute,
  );
  final endOfDay = DateTime(
    normalizedDay.year,
    normalizedDay.month,
    normalizedDay.day,
    23,
    59,
    59,
  );

  if (selectedStartDay != null && selectedEndDay == null) {
    final startDay = DateUtils.dateOnly(selectedStartDay);
    if (normalizedDay.isBefore(startDay)) {
      return !overlapsAny(checkInAtDay, endOfDay);
    }
    final span = resolveRange(startDay, normalizedDay);
    return !overlapsAny(span.start, span.end);
  }

  // Khi Flutter đánh giá `initialDateRange` đủ 2 đầu (hoặc người dùng đã chọn đủ cả start & end),
  // ngày trả phòng (`endDay`) phải được kiểm tra theo vai trò check-out thay vì check-in mới.
  if (selectedStartDay != null && selectedEndDay != null) {
    final startDay = DateUtils.dateOnly(selectedStartDay);
    final endDay = DateUtils.dateOnly(selectedEndDay);
    if (normalizedDay == endDay) {
      final span = resolveRange(startDay, endDay);
      return !overlapsAny(span.start, span.end);
    }
  }

  return !overlapsAny(checkInAtDay, endOfDay);
}

/// Tạo `initialDateRange` an toàn cho `showDateRangePicker`.
/// Trả về `null` nếu khoảng đang chọn nằm ngoài biên, ở quá khứ, bị trùng lịch
/// hoặc vi phạm `selectableDayPredicate`, giúp hộp thoại lịch luôn mở được an toàn.
DateTimeRange? buildSafeInitialDateRangeForRanges({
  required DateTime? currentCheckIn,
  required DateTime? currentCheckOut,
  required DateTime firstDate,
  required DateTime lastDate,
  required List<BookingUnavailableRange> unavailableRanges,
  required TimeOfDay checkInTime,
  required TimeOfDay checkOutTime,
  DateTime? now,
}) {
  if (currentCheckIn == null || currentCheckOut == null) return null;
  if (!currentCheckOut.isAfter(currentCheckIn)) return null;

  final effectiveNow = now ?? DateTime.now();
  final earliestAllowed = effectiveNow.subtract(const Duration(minutes: 5));
  if (currentCheckIn.isBefore(earliestAllowed)) return null;

  for (final range in unavailableRanges) {
    if (!range.isActiveAt(effectiveNow)) continue;
    if (range.overlapsRange(currentCheckIn, currentCheckOut)) return null;
  }

  final minDay = DateUtils.dateOnly(firstDate);
  final maxDay = DateUtils.dateOnly(lastDate);
  final startDay = DateUtils.dateOnly(currentCheckIn);
  final endDay = DateUtils.dateOnly(currentCheckOut);

  if (startDay.isBefore(minDay) ||
      endDay.isBefore(minDay) ||
      startDay.isAfter(maxDay) ||
      endDay.isAfter(maxDay) ||
      endDay.isBefore(startDay)) {
    return null;
  }

  final startSelectable = canSelectCalendarDayForRanges(
    day: startDay,
    selectedStartDay: startDay,
    selectedEndDay: endDay,
    unavailableRanges: unavailableRanges,
    checkInTime: checkInTime,
    checkOutTime: checkOutTime,
  );
  final endSelectable = canSelectCalendarDayForRanges(
    day: endDay,
    selectedStartDay: startDay,
    selectedEndDay: endDay,
    unavailableRanges: unavailableRanges,
    checkInTime: checkInTime,
    checkOutTime: checkOutTime,
  );
  if (!startSelectable || !endSelectable) return null;

  return DateTimeRange(start: startDay, end: endDay);
}

class RoomTypeOccupancySegment {
  const RoomTypeOccupancySegment({
    required this.checkIn,
    required this.checkOut,
    required this.bookedRooms,
    required this.holdingRooms,
    required this.occupiedRooms,
    required this.remainingRooms,
    this.holdExpiresAt,
  });

  final DateTime checkIn;
  final DateTime checkOut;
  final int bookedRooms;
  final int holdingRooms;
  final int occupiedRooms;
  final int remainingRooms;
  final DateTime? holdExpiresAt;

  bool hasActiveHoldingAt([DateTime? now]) {
    if (holdingRooms <= 0) return false;
    final expiry = holdExpiresAt;
    if (expiry == null) return true;
    return expiry.toLocal().isAfter(now ?? DateTime.now());
  }

  int effectiveHoldingRooms([DateTime? now]) =>
      hasActiveHoldingAt(now) ? holdingRooms : 0;

  int effectiveOccupiedRooms([DateTime? now]) =>
      bookedRooms + effectiveHoldingRooms(now);

  int effectiveRemainingRooms(int totalRooms, [DateTime? now]) {
    // Quy tắc khách sạn: đang có người giữ chỗ chờ thanh toán thì không còn phòng cho người khác.
    if (effectiveHoldingRooms(now) > 0) return 0;
    final safeTotal = totalRooms < 0 ? 0 : totalRooms;
    final remaining = safeTotal - effectiveOccupiedRooms(now);
    return remaining < 0 ? 0 : remaining;
  }

  bool isActiveAt([DateTime? now]) => effectiveOccupiedRooms(now) > 0;

  DateTime get checkInDateOnly {
    final local = checkIn.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  DateTime get checkOutDateOnly {
    final local = checkOut.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  bool occupiesStayNight(DateTime day) {
    final target = DateTime(day.year, day.month, day.day);
    final startDay = checkInDateOnly;
    final endDay = checkOutDateOnly;
    if (!endDay.isAfter(startDay)) {
      return target.isAtSameMomentAs(startDay);
    }
    return !target.isBefore(startDay) && target.isBefore(endDay);
  }

  factory RoomTypeOccupancySegment.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic value, [int fallback = 0]) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? fallback;
    }

    final rawExpiry =
        json['hold_expires_at'] ??
        json['holdExpiresAt'] ??
        json['het_han_giu_cho'];
    DateTime? parsedExpiry;
    if (rawExpiry is DateTime) {
      parsedExpiry = rawExpiry.toLocal();
    } else if (rawExpiry != null && rawExpiry.toString().trim().isNotEmpty) {
      parsedExpiry = DateTime.tryParse(rawExpiry.toString().trim())?.toLocal();
    }

    final booked = toInt(json['booked_rooms'] ?? json['bookedRooms']);
    final holding = toInt(json['holding_rooms'] ?? json['holdingRooms']);
    final occupied = toInt(
      json['occupied_rooms'] ?? json['occupiedRooms'],
      booked + holding,
    );
    final remaining = toInt(json['remaining_rooms'] ?? json['remainingRooms']);

    return RoomTypeOccupancySegment(
      checkIn: BookingUnavailableRange._parseDateTime(
        json['ngay_den'] ?? json['checkIn'],
      ),
      checkOut: BookingUnavailableRange._parseDateTime(
        json['ngay_di'] ?? json['checkOut'],
      ),
      bookedRooms: booked < 0 ? 0 : booked,
      holdingRooms: holding < 0 ? 0 : holding,
      occupiedRooms: occupied < 0 ? 0 : occupied,
      remainingRooms: remaining < 0 ? 0 : remaining,
      holdExpiresAt: parsedExpiry,
    );
  }
}

class RoomTypeAvailabilityModel {
  const RoomTypeAvailabilityModel({
    required this.loaiPhongId,
    required this.tenLoaiPhong,
    required this.soLuongPhong,
    required this.occupiedRooms,
    required this.remainingRooms,
    required this.hasDateRange,
    required this.giaTien,
    required this.soKhachToiDa,
    this.bookedRooms = 0,
    this.holdingRooms = 0,
    this.activeHoldingRooms = 0,
    this.earliestHoldExpiresAt,
    this.unavailableRanges = const [],
    this.occupancySegments = const [],
  });

  final int loaiPhongId;
  final String tenLoaiPhong;
  final int soLuongPhong;
  final int occupiedRooms;
  final int remainingRooms;
  final bool hasDateRange;
  final double giaTien;
  final int soKhachToiDa;
  final int bookedRooms;
  final int holdingRooms;
  final int activeHoldingRooms;
  final DateTime? earliestHoldExpiresAt;
  final List<BookingUnavailableRange> unavailableRanges;
  final List<RoomTypeOccupancySegment> occupancySegments;

  int effectiveHoldingRooms([DateTime? now]) {
    if (holdingRooms <= 0) return 0;
    final expiry = earliestHoldExpiresAt;
    if (expiry != null && !expiry.toLocal().isAfter(now ?? DateTime.now())) {
      return 0;
    }
    return holdingRooms;
  }

  int effectiveActiveHoldingRooms([DateTime? now]) {
    final current = now ?? DateTime.now();
    if (occupancySegments.isNotEmpty) {
      var peak = 0;
      for (final seg in occupancySegments) {
        final hold = seg.effectiveHoldingRooms(current);
        if (hold > peak) peak = hold;
      }
      return peak;
    }
    if (activeHoldingRooms <= 0) return 0;
    final expiry = earliestHoldExpiresAt;
    if (expiry != null && !expiry.toLocal().isAfter(current)) {
      return 0;
    }
    return activeHoldingRooms;
  }

  List<RoomTypeOccupancySegment> activeOccupancySegments([DateTime? now]) {
    final current = now ?? DateTime.now();
    return occupancySegments
        .where((seg) => seg.isActiveAt(current))
        .toList(growable: false);
  }

  factory RoomTypeAvailabilityModel.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic value, [int fallback = 0]) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? fallback;
    }

    double toDouble(dynamic value) {
      if (value is num) return value.toDouble();
      return double.tryParse(value?.toString() ?? '') ?? 0;
    }

    final rawRanges = json['unavailableRanges'];
    final ranges = rawRanges is List
        ? rawRanges
              .whereType<Map<String, dynamic>>()
              .map(BookingUnavailableRange.fromJson)
              .toList(growable: false)
        : const <BookingUnavailableRange>[];

    final rawSegments = json['occupancySegments'] ?? json['occupancy_segments'];
    final segments = rawSegments is List
        ? rawSegments
              .whereType<Map<String, dynamic>>()
              .map(RoomTypeOccupancySegment.fromJson)
              .toList(growable: false)
        : const <RoomTypeOccupancySegment>[];

    final rawEarliestExpiry =
        json['earliest_hold_expires_at'] ?? json['earliestHoldExpiresAt'];
    DateTime? parsedEarliestExpiry;
    if (rawEarliestExpiry is DateTime) {
      parsedEarliestExpiry = rawEarliestExpiry.toLocal();
    } else if (rawEarliestExpiry != null &&
        rawEarliestExpiry.toString().trim().isNotEmpty) {
      parsedEarliestExpiry = DateTime.tryParse(
        rawEarliestExpiry.toString().trim(),
      )?.toLocal();
    }

    return RoomTypeAvailabilityModel(
      loaiPhongId: toInt(json['loai_phong_id'] ?? json['loaiPhongId']),
      tenLoaiPhong: (json['ten_loai_phong'] ?? json['tenLoaiPhong'] ?? '')
          .toString()
          .trim(),
      soLuongPhong: toInt(json['so_luong_phong'] ?? json['soLuongPhong'], 1),
      occupiedRooms: toInt(json['occupied_rooms'] ?? json['occupiedRooms']),
      remainingRooms: toInt(json['remaining_rooms'] ?? json['remainingRooms']),
      bookedRooms: toInt(json['booked_rooms'] ?? json['bookedRooms']),
      holdingRooms: toInt(json['holding_rooms'] ?? json['holdingRooms']),
      activeHoldingRooms: toInt(
        json['active_holding_rooms'] ?? json['activeHoldingRooms'],
      ),
      earliestHoldExpiresAt: parsedEarliestExpiry,
      hasDateRange:
          json['has_date_range'] == true || json['hasDateRange'] == true,
      giaTien: toDouble(json['gia_tien'] ?? json['giaTien']),
      soKhachToiDa: toInt(json['so_khach_toi_da'] ?? json['soKhachToiDa'], 2),
      unavailableRanges: ranges,
      occupancySegments: segments,
    );
  }
}

class RoomAvailabilityResult {
  const RoomAvailabilityResult({
    this.isHotel = false,
    this.unavailableRanges = const [],
    this.roomTypesAvailability = const [],
  });

  final bool isHotel;
  final List<BookingUnavailableRange> unavailableRanges;
  final List<RoomTypeAvailabilityModel> roomTypesAvailability;
}
