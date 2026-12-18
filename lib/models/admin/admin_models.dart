import 'package:app_stayly/core/utils/json_parse.dart';
import 'package:app_stayly/models/location/location_model.dart';
import 'package:app_stayly/models/payment/payment_model.dart';
import 'package:app_stayly/models/profile/profile_model.dart';

class AdminUserPage {
  const AdminUserPage({
    required this.items,
    required this.totalItem,
    required this.totalPage,
    required this.page,
    required this.pageSize,
  });

  final List<UserProfileModel> items;
  final int totalItem;
  final int totalPage;
  final int page;
  final int pageSize;

  factory AdminUserPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(UserProfileModel.fromJson)
              .toList(growable: false)
        : const <UserProfileModel>[];
    final total = parseJsonInt(json['totalItem']) ?? items.length;
    return AdminUserPage(
      items: items,
      totalItem: total,
      totalPage: (parseJsonInt(json['totalPage']) ?? 1).clamp(1, 99999),
      page: (parseJsonInt(json['page']) ?? 1).clamp(1, 99999),
      pageSize:
          parseJsonInt(json['pageSize']) ?? (items.isEmpty ? 10 : items.length),
    );
  }
}

class AdminLocationPage {
  const AdminLocationPage({
    required this.items,
    required this.totalItem,
    required this.totalPage,
    required this.page,
    required this.pageSize,
  });

  final List<LocationModel> items;
  final int totalItem;
  final int totalPage;
  final int page;
  final int pageSize;

  factory AdminLocationPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(LocationModel.fromJson)
              .toList(growable: false)
        : const <LocationModel>[];
    final total = parseJsonInt(json['totalItem']) ?? items.length;
    return AdminLocationPage(
      items: items,
      totalItem: total,
      totalPage: (parseJsonInt(json['totalPage']) ?? 1).clamp(1, 99999),
      page: (parseJsonInt(json['page']) ?? 1).clamp(1, 99999),
      pageSize:
          parseJsonInt(json['pageSize']) ?? (items.isEmpty ? 10 : items.length),
    );
  }
}

class AdminPaymentItem {
  const AdminPaymentItem({
    required this.payment,
    this.userName,
    this.userEmail,
    this.roomName,
    this.bookingStatus,
    this.bookingTotalAmount,
  });

  final PaymentModel payment;
  final String? userName;
  final String? userEmail;
  final String? roomName;
  final String? bookingStatus;
  final double? bookingTotalAmount;

  /// Giao dịch PAID nhưng đơn đã hủy: DB không có trạng thái REFUNDED nên cần nhắc admin xem hoàn tiền (có thể 0%).
  bool get isPaidButBookingCancelled =>
      payment.isPaid && bookingStatus == 'cancelled';

  factory AdminPaymentItem.fromJson(Map<String, dynamic> json) {
    final user = json['NguoiDung'];
    final booking = json['DatPhong'];
    final room = booking is Map<String, dynamic> ? booking['Phong'] : null;

    return AdminPaymentItem(
      payment: PaymentModel.fromJson(json),
      userName: user is Map<String, dynamic> ? user['name']?.toString() : null,
      userEmail: user is Map<String, dynamic>
          ? user['email']?.toString()
          : null,
      roomName: room is Map<String, dynamic>
          ? room['ten_phong']?.toString()
          : null,
      bookingStatus: booking is Map<String, dynamic>
          ? booking['trang_thai']?.toString()
          : null,
      bookingTotalAmount: booking is Map<String, dynamic>
          ? parseJsonDouble(booking['tong_tien'])
          : null,
    );
  }
}

class AdminPaymentPage {
  const AdminPaymentPage({
    required this.items,
    required this.totalItem,
    required this.totalPage,
    required this.page,
    required this.pageSize,
  });

  final List<AdminPaymentItem> items;
  final int totalItem;
  final int totalPage;
  final int page;
  final int pageSize;

  factory AdminPaymentPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(AdminPaymentItem.fromJson)
              .toList(growable: false)
        : const <AdminPaymentItem>[];
    final total = parseJsonInt(json['totalItem']) ?? items.length;
    return AdminPaymentPage(
      items: items,
      totalItem: total,
      totalPage: (parseJsonInt(json['totalPage']) ?? 1).clamp(1, 99999),
      page: (parseJsonInt(json['page']) ?? 1).clamp(1, 99999),
      pageSize:
          parseJsonInt(json['pageSize']) ?? (items.isEmpty ? 10 : items.length),
    );
  }
}
