import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/core/utils/json_parse.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/payment/payment_model.dart';
import 'package:app_stayly/models/room/room_model.dart';

class HostBookingGuest {
  const HostBookingGuest({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.avatar,
  });

  final int id;
  final String name;
  final String email;
  final String? phone;
  final String? avatar;

  factory HostBookingGuest.fromJson(Map<String, dynamic> json) {
    final rawAvatar = json['avatar']?.toString().trim();
    return HostBookingGuest(
      id: parseJsonInt(json['id']) ?? 0,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      avatar: rawAvatar != null && rawAvatar.isNotEmpty ? rawAvatar : null,
    );
  }
}

class HostBookingModel {
  const HostBookingModel({
    required this.id,
    required this.roomId,
    this.roomTypeId,
    this.roomTypeNameSnapshot,
    this.roomQuantity = 1,
    required this.guestId,
    required this.checkIn,
    required this.checkOut,
    required this.guestCount,
    this.adultsCount = 1,
    this.childrenCount = 0,
    this.petsCount = 0,
    this.childAges = const [],
    this.unitPrice,
    this.roomSubtotal,
    this.childSurcharge = 0,
    this.petSurcharge = 0,
    this.subtotalBeforeDiscount,
    this.vipTierName,
    this.vipDiscountPercent = 0,
    this.vipDiscountAmount = 0,
    this.voucherCodeSnapshot,
    this.voucherDiscountAmount = 0,
    this.totalDiscountAmount = 0,
    this.totalAmount,
    required this.status,
    required this.room,
    required this.guest,
    required this.payments,
    this.holdExpiresAt,
    this.bookerName,
    this.bookerPhone,
    this.bookerEmail,
    this.specialRequest,
    this.actualCheckIn,
    this.actualCheckOut,
    this.cancelledAt,
    this.cancelReason,
    this.refund,
    this.hasReview = false,
    this.reviewId,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final int roomId;
  final int? roomTypeId;
  final String? roomTypeNameSnapshot;
  final int roomQuantity;
  final int guestId;
  final DateTime checkIn;
  final DateTime checkOut;
  final int guestCount;
  final int adultsCount;
  final int childrenCount;
  final int petsCount;
  final List<int> childAges;
  final double? unitPrice;
  final double? roomSubtotal;
  final double childSurcharge;
  final double petSurcharge;
  final double? subtotalBeforeDiscount;
  final String? vipTierName;
  final double vipDiscountPercent;
  final double vipDiscountAmount;
  final String? voucherCodeSnapshot;
  final double voucherDiscountAmount;
  final double totalDiscountAmount;
  final double? totalAmount;
  final String status;
  final RoomModel? room;
  final HostBookingGuest? guest;
  final List<PaymentModel> payments;
  final DateTime? holdExpiresAt;
  final String? bookerName;
  final String? bookerPhone;
  final String? bookerEmail;
  final String? specialRequest;
  final DateTime? actualCheckIn;
  final DateTime? actualCheckOut;
  final DateTime? cancelledAt;
  final String? cancelReason;
  final BookingRefundModel? refund;
  final bool hasReview;
  final int? reviewId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String? get roomTypeSummaryText {
    final name = roomTypeNameSnapshot?.trim();
    if (name == null || name.isEmpty) return null;
    return '$name • $roomQuantity phòng';
  }

  String get guestSummaryText => formatGuestBreakdownSummary(
    totalGuests: guestCount,
    adultsCount: adultsCount,
    childrenCount: childrenCount,
    childAges: childAges,
    petsCount: petsCount,
    includeChildAges: true,
  );

  String get _normalizedStatus => status.toLowerCase().trim();
  bool get isPending => _normalizedStatus == 'pending';
  bool get isConfirmed => _normalizedStatus == 'confirmed';
  bool get isCheckedIn => _normalizedStatus == 'checked_in';
  bool get isCompleted => _normalizedStatus == 'completed';
  bool get isExpired => _normalizedStatus == 'expired';
  bool get isCancelled => _normalizedStatus == 'cancelled';
  bool get isNoShow => _normalizedStatus == 'no_show';
  String get displayStatusText => bookingStatusLabel(status);
  bool get hasPaidPayment => payments.any((payment) => payment.isPaid);

  bool isPastCheckOut([DateTime? now]) {
    final current = now ?? DateTime.now();
    return !checkOut.isAfter(current);
  }

  bool isBeforeCheckInDate([DateTime? now]) {
    final vnNow = toVietnamTime(now ?? DateTime.now());
    final vnCheckIn = toVietnamTime(checkIn);
    final today = DateTime.utc(vnNow.year, vnNow.month, vnNow.day);
    final checkInDay = DateTime.utc(
      vnCheckIn.year,
      vnCheckIn.month,
      vnCheckIn.day,
    );
    return today.isBefore(checkInDay);
  }

  bool canCheckInNow([DateTime? now]) =>
      isConfirmed &&
      hasPaidPayment &&
      !isBeforeCheckInDate(now) &&
      !isPastCheckOut(now);

  /// Chủ nhà quên bấm nhận phòng sau khi đã quá giờ trả phòng -> cho phép chốt hoàn thành bù.
  bool canCompleteOverdueConfirmed([DateTime? now]) =>
      isConfirmed && hasPaidPayment && isPastCheckOut(now);

  /// Có thể đánh dấu khách không đến (từ sau giờ nhận phòng đến tối đa 24 giờ sau giờ trả phòng).
  bool canMarkNoShowNow([DateTime? now]) {
    final current = now ?? DateTime.now();
    if (!isConfirmed) return false;
    if (checkIn.isAfter(current)) return false;
    final deadline = checkOut.add(const Duration(hours: 24));
    return !current.isAfter(deadline);
  }

  bool get hasPendingPayment =>
      payments.any((payment) => payment.normalizedStatus == 'PENDING');

  int get nights {
    final vnIn = toVietnamTime(checkIn);
    final vnOut = toVietnamTime(checkOut);
    final startDay = DateTime.utc(vnIn.year, vnIn.month, vnIn.day);
    final endDay = DateTime.utc(vnOut.year, vnOut.month, vnOut.day);
    final diff = endDay.difference(startDay).inDays;
    return diff < 1 ? 1 : diff;
  }

  double get totalPaidAmount => payments
      .where((payment) => payment.isPaid)
      .fold<double>(0, (sum, payment) => sum + payment.soTien);

  /// Số tiền hiển thị trên thẻ đặt phòng: ưu tiên tiền PAID, đến snapshot/tổng giao dịch (> 0), cuối cùng tạm tính từ giá phòng.
  double get displayAmount {
    if (totalPaidAmount > 0) return totalPaidAmount;
    if (totalAmount != null && totalAmount! > 0) return totalAmount!;
    final nonZeroPayments = payments.where((p) => p.soTien > 0).toList();
    if (nonZeroPayments.isNotEmpty) {
      nonZeroPayments.sort((a, b) => b.id.compareTo(a.id));
      return nonZeroPayments.first.soTien;
    }
    final roomPrice = unitPrice ?? room?.giaTien ?? 0;
    return roomPrice > 0 ? roomPrice * nights * roomQuantity : 0;
  }

  String get amountLabel {
    if (hasPaidPayment) return 'Đã thanh toán';
    if (hasPendingPayment) return 'Chờ thanh toán';
    return 'Tạm tính';
  }

  factory HostBookingModel.fromJson(Map<String, dynamic> json) {
    final rawRoom = json['Phong'];
    final rawGuest = json['NguoiDung'];
    final rawPayments = json['ThanhToan'];
    final guestInfo = resolveBookingGuestBreakdown(json);

    final rawRefund = json['HoanTien'] ?? json['hoanTien'] ?? json['refund'];
    final parsedRefund =
        rawRefund is Map<String, dynamic> && rawRefund['isDeleted'] != true
        ? BookingRefundModel.fromJson(rawRefund)
        : null;
    final rawReview = json['BinhLuan'];
    final activeReview =
        rawReview is Map<String, dynamic> && rawReview['isDeleted'] != true
        ? rawReview
        : null;
    final parsedReviewId =
        (json['review_id'] is num
            ? (json['review_id'] as num).toInt()
            : int.tryParse(json['review_id']?.toString() ?? '')) ??
        (activeReview != null && activeReview['id'] is num
            ? (activeReview['id'] as num).toInt()
            : null);
    final parsedHasReview =
        json['has_review'] == true ||
        json['hasReview'] == true ||
        (parsedReviewId != null && parsedReviewId > 0);

    final rawRoomType = json['LoaiPhong'] is Map<String, dynamic>
        ? json['LoaiPhong'] as Map<String, dynamic>
        : null;
    final parsedRoomTypeId =
        json['loai_phong_id'] ?? json['loaiPhongId'] ?? rawRoomType?['id'];
    final parsedRoomQty =
        parseJsonInt(json['so_luong_phong_dat'] ?? json['soLuongPhongDat']) ??
        0;

    return HostBookingModel(
      id: parseJsonInt(json['id']) ?? 0,
      roomId: parseJsonInt(json['ma_phong']) ?? 0,
      roomTypeId: parsedRoomTypeId != null
          ? parseJsonInt(parsedRoomTypeId) ?? 0
          : null,
      roomTypeNameSnapshot: _nonEmpty(
        json['ten_loai_phong_snapshot'] ??
            json['tenLoaiPhongSnapshot'] ??
            rawRoomType?['ten_loai_phong'] ??
            rawRoomType?['tenLoaiPhong'],
      ),
      roomQuantity: parsedRoomQty > 0 ? parsedRoomQty : 1,
      guestId: parseJsonInt(json['ma_nguoi_dat']) ?? 0,
      checkIn: _toDate(json['ngay_den']),
      checkOut: _toDate(json['ngay_di']),
      guestCount: guestInfo.total,
      adultsCount: guestInfo.adults,
      childrenCount: guestInfo.children,
      petsCount: guestInfo.pets,
      childAges: guestInfo.childAges,
      unitPrice: parseJsonDouble(json['gia_don_vi'] ?? json['giaDonVi']),
      roomSubtotal: parseJsonDouble(json['tien_phong'] ?? json['tienPhong']),
      childSurcharge:
          parseJsonDouble(json['phu_thu_tre_em'] ?? json['phuThuTreEm']) ?? 0,
      petSurcharge:
          parseJsonDouble(json['phu_thu_thu_cung'] ?? json['phuThuThuCung']) ??
          0,
      subtotalBeforeDiscount: parseJsonDouble(
        json['tam_tinh'] ?? json['tamTinh'],
      ),
      vipTierName: _nonEmpty(
        json['ten_hang_vip_snapshot'] ?? json['tenHangVipSnapshot'],
      ),
      vipDiscountPercent:
          parseJsonDouble(json['ty_le_giam_vip'] ?? json['tyLeGiamVip']) ?? 0,
      vipDiscountAmount:
          parseJsonDouble(json['tien_giam_vip'] ?? json['tienGiamVip']) ?? 0,
      voucherCodeSnapshot: _nonEmpty(
        json['ma_voucher_snapshot'] ?? json['maVoucherSnapshot'],
      ),
      voucherDiscountAmount:
          parseJsonDouble(
            json['tien_giam_voucher'] ?? json['tienGiamVoucher'],
          ) ??
          0,
      totalDiscountAmount:
          parseJsonDouble(json['tong_giam_gia'] ?? json['tongGiamGia']) ?? 0,
      totalAmount: parseJsonDouble(json['tong_tien'] ?? json['tongTien']),
      status: json['trang_thai']?.toString() ?? '',
      room: rawRoom is Map<String, dynamic>
          ? RoomModel.fromJson(rawRoom)
          : null,
      guest: rawGuest is Map<String, dynamic>
          ? HostBookingGuest.fromJson(rawGuest)
          : null,
      payments: rawPayments is List
          ? rawPayments
                .whereType<Map<String, dynamic>>()
                .map(PaymentModel.fromJson)
                .toList(growable: false)
          : const [],
      holdExpiresAt: _tryDate(
        json['hold_expires_at'] ?? json['het_han_giu_cho'],
      ),
      bookerName: _nonEmpty(json['ten_nguoi_dat'] ?? json['tenNguoiDat']),
      bookerPhone: _nonEmpty(json['sdt_nguoi_dat'] ?? json['sdtNguoiDat']),
      bookerEmail: _nonEmpty(json['email_nguoi_dat'] ?? json['emailNguoiDat']),
      specialRequest: _nonEmpty(
        json['yeu_cau_dac_biet'] ?? json['yeuCauDacBiet'],
      ),
      actualCheckIn: _tryDate(
        json['check_in_thuc_te'] ?? json['checkInThucTe'],
      ),
      actualCheckOut: _tryDate(
        json['check_out_thuc_te'] ?? json['checkOutThucTe'],
      ),
      cancelledAt: _tryDate(json['ngay_huy'] ?? json['ngayHuy']),
      cancelReason: _nonEmpty(json['ly_do_huy'] ?? json['lyDoHuy']),
      refund: parsedRefund,
      hasReview: parsedHasReview,
      reviewId: parsedReviewId,
      createdAt: _tryDate(json['createdAt']),
      updatedAt: _tryDate(json['updatedAt']),
    );
  }
}

class HostBookingPage {
  const HostBookingPage({
    required this.items,
    required this.totalItem,
    required this.totalPage,
    required this.page,
    required this.pageSize,
  });

  final List<HostBookingModel> items;
  final int totalItem;
  final int totalPage;
  final int page;
  final int pageSize;

  factory HostBookingPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return HostBookingPage(
      items: rawItems is List
          ? rawItems
                .whereType<Map<String, dynamic>>()
                .map(HostBookingModel.fromJson)
                .toList(growable: false)
          : const [],
      totalItem: parseJsonInt(json['totalItem']) ?? 0,
      totalPage: parseJsonInt(json['totalPage']) ?? 0,
      page: parseJsonInt(json['page']) ?? 0,
      pageSize: parseJsonInt(json['pageSize']) ?? 0,
    );
  }
}

DateTime _toDate(dynamic value) =>
    DateTime.tryParse(value?.toString() ?? '')?.toLocal() ??
    DateTime.fromMillisecondsSinceEpoch(0);

DateTime? _tryDate(dynamic value) =>
    DateTime.tryParse(value?.toString() ?? '')?.toLocal();

String? _nonEmpty(dynamic value) {
  if (value == null) return null;
  final str = value.toString().trim();
  return str.isEmpty ? null : str;
}
