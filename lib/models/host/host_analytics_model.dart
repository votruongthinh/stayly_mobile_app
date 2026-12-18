import 'package:app_stayly/core/utils/json_parse.dart';

class HostAnalyticsSummary {
  const HostAnalyticsSummary({
    required this.totalRevenue,
    required this.revenueToday,
    required this.revenueThisWeek,
    required this.revenueThisMonth,
    required this.totalBookings,
    required this.activeBookings,
    required this.paidBookings,
    this.grossRevenue,
    this.totalRefunded = 0,
    this.netRevenue,
    this.totalDiscount = 0,
  });

  final double totalRevenue;
  final double revenueToday;
  final double revenueThisWeek;
  final double revenueThisMonth;
  final int totalBookings;
  final int activeBookings;
  final int paidBookings;
  final double? grossRevenue;
  final double totalRefunded;
  final double? netRevenue;

  final double totalDiscount;

  factory HostAnalyticsSummary.fromJson(Map<String, dynamic> json) {
    final total = parseJsonDouble(json['totalRevenue']) ?? 0;
    return HostAnalyticsSummary(
      totalRevenue: total,
      revenueToday: parseJsonDouble(json['revenueToday']) ?? 0,
      revenueThisWeek: parseJsonDouble(json['revenueThisWeek']) ?? 0,
      revenueThisMonth: parseJsonDouble(json['revenueThisMonth']) ?? 0,
      totalBookings: parseJsonInt(json['totalBookings']) ?? 0,
      activeBookings: parseJsonInt(json['activeBookings']) ?? 0,
      paidBookings: parseJsonInt(json['paidBookings']) ?? 0,
      grossRevenue: json['grossRevenue'] != null
          ? parseJsonDouble(json['grossRevenue']) ?? 0
          : null,
      totalRefunded: parseJsonDouble(json['totalRefunded']) ?? 0,
      netRevenue: json['netRevenue'] != null
          ? parseJsonDouble(json['netRevenue']) ?? 0
          : total,
      totalDiscount: parseJsonDouble(json['totalDiscount']) ?? 0,
    );
  }
}

class HostRevenuePoint {
  const HostRevenuePoint({
    required this.key,
    required this.label,
    required this.amount,
  });

  final String key;
  final String label;
  final double amount;

  factory HostRevenuePoint.fromJson(Map<String, dynamic> json) {
    return HostRevenuePoint(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      amount: parseJsonDouble(json['amount']) ?? 0,
    );
  }
}

class HostBookingByBusinessType {
  const HostBookingByBusinessType({
    required this.id,
    required this.label,
    required this.bookings,
  });

  final int id;
  final String label;
  final int bookings;

  factory HostBookingByBusinessType.fromJson(Map<String, dynamic> json) {
    return HostBookingByBusinessType(
      id: parseJsonInt(json['id']) ?? 0,
      label: json['label']?.toString() ?? '',
      bookings: parseJsonInt(json['bookings']) ?? 0,
    );
  }
}

class HostRoomRevenue {
  const HostRoomRevenue({
    required this.id,
    required this.label,
    required this.imageUrl,
    required this.bookings,
    required this.revenue,
  });

  final int id;
  final String label;
  final String? imageUrl;
  final int bookings;
  final double revenue;

  factory HostRoomRevenue.fromJson(Map<String, dynamic> json) {
    return HostRoomRevenue(
      id: parseJsonInt(json['id']) ?? 0,
      label: json['label']?.toString() ?? '',
      imageUrl: json['image']?.toString(),
      bookings: parseJsonInt(json['bookings']) ?? 0,
      revenue: parseJsonDouble(json['revenue']) ?? 0,
    );
  }
}

/// Các giá trị revenue là tổng thanh toán có trạng thái PAID, không phải payout.
class HostAnalyticsModel {
  const HostAnalyticsModel({
    required this.summary,
    required this.revenueByDay,
    required this.revenueByWeek,
    required this.revenueByMonth,
    required this.bookingsByBusinessType,
    required this.bookingsByRoom,
  });

  final HostAnalyticsSummary summary;
  final List<HostRevenuePoint> revenueByDay;
  final List<HostRevenuePoint> revenueByWeek;
  final List<HostRevenuePoint> revenueByMonth;
  final List<HostBookingByBusinessType> bookingsByBusinessType;
  final List<HostRoomRevenue> bookingsByRoom;

  factory HostAnalyticsModel.fromJson(Map<String, dynamic> json) {
    List<T> listOf<T>(String key, T Function(Map<String, dynamic>) fromJson) {
      final raw = json[key];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(fromJson)
          .toList(growable: false);
    }

    return HostAnalyticsModel(
      summary: HostAnalyticsSummary.fromJson(
        json['summary'] is Map<String, dynamic>
            ? json['summary'] as Map<String, dynamic>
            : const {},
      ),
      revenueByDay: listOf('revenueByDay', HostRevenuePoint.fromJson),
      revenueByWeek: listOf('revenueByWeek', HostRevenuePoint.fromJson),
      revenueByMonth: listOf('revenueByMonth', HostRevenuePoint.fromJson),
      bookingsByBusinessType: listOf(
        'bookingsByBusinessType',
        HostBookingByBusinessType.fromJson,
      ),
      bookingsByRoom: listOf('bookingsByRoom', HostRoomRevenue.fromJson),
    );
  }
}
