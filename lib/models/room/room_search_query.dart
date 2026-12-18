import 'package:flutter/foundation.dart';

@immutable
class RoomSearchQuery {
  const RoomSearchQuery({
    this.tenPhong,
    this.loaiHinhId,
    this.viTriId,
    this.locationLabel,
    this.minPrice,
    this.maxPrice,
    this.minGuests,
    this.phongNgu,
    this.phongTam,
    this.giuong,
    this.petsOnly = false,
    this.minPets,
    this.checkIn,
    this.checkOut,
    this.sort,
    this.wifiOnly = false,
    this.poolOnly = false,
    this.acOnly = false,
    this.kitchenOnly = false,
    this.parkingOnly = false,
    this.tvOnly = false,
    this.ironOnly = false,
    this.washerOnly = false,
    this.fridgeOnly = false,
    this.cookwareOnly = false,
    this.bbqOnly = false,
    this.kidsPlayOnly = false,
    this.babyGearOnly = false,
    this.roomCount = 1,
    this.adults = 1,
    this.children = 0,
    this.childrenAges = const [],
    this.pageSize = 10,
  });

  final String? tenPhong;
  final int? loaiHinhId;
  final int? viTriId;

  final String? locationLabel;
  final double? minPrice;
  final double? maxPrice;
  final int? minGuests;
  final int? phongNgu;
  final int? phongTam;
  final int? giuong;
  final bool petsOnly;
  final int? minPets;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final String? sort;
  final bool wifiOnly;
  final bool poolOnly;
  final bool acOnly;
  final bool kitchenOnly;
  final bool parkingOnly;
  final bool tvOnly;
  final bool ironOnly;
  final bool washerOnly;
  final bool fridgeOnly;
  final bool cookwareOnly;
  final bool bbqOnly;
  final bool kidsPlayOnly;
  final bool babyGearOnly;

  final int roomCount;
  final int adults;
  final int children;
  final List<int> childrenAges;
  final int pageSize;

  bool get hasDateRange => checkIn != null && checkOut != null;

  int get nightsCount {
    if (!hasDateRange) return 0;
    final start = DateTime(checkIn!.year, checkIn!.month, checkIn!.day);
    final end = DateTime(checkOut!.year, checkOut!.month, checkOut!.day);
    final diff = end.difference(start).inDays;
    return diff > 0 ? diff : 0;
  }

  int get totalGuestsSelected {
    final fromComposition = adults + children;
    if (minGuests != null && minGuests! > fromComposition) return minGuests!;
    return fromComposition;
  }

  bool get hasPriceFilter => minPrice != null || maxPrice != null;

  /// Điểm đến, từ khóa, ngày, khách và thú cưng thuộc ô tìm kiếm nên không tính.
  int get activeFilterCount {
    var count = 0;
    if (hasPriceFilter) count++;
    if (loaiHinhId != null) count++;
    if (phongNgu != null && phongNgu! > 0) count++;
    if (phongTam != null && phongTam! > 0) count++;
    if (giuong != null && giuong! > 0) count++;
    if (wifiOnly) count++;
    if (poolOnly) count++;
    if (acOnly) count++;
    if (kitchenOnly) count++;
    if (parkingOnly) count++;
    if (tvOnly) count++;
    if (ironOnly) count++;
    if (washerOnly) count++;
    if (fridgeOnly) count++;
    if (cookwareOnly) count++;
    if (bbqOnly) count++;
    if (kidsPlayOnly) count++;
    if (babyGearOnly) count++;
    return count;
  }

  bool get isUnfiltered {
    return (tenPhong == null || tenPhong!.trim().isEmpty) &&
        loaiHinhId == null &&
        viTriId == null &&
        minPrice == null &&
        maxPrice == null &&
        minGuests == null &&
        roomCount <= 1 &&
        phongNgu == null &&
        phongTam == null &&
        giuong == null &&
        !petsOnly &&
        minPets == null &&
        checkIn == null &&
        checkOut == null &&
        (sort == null || sort!.trim().isEmpty) &&
        !wifiOnly &&
        !poolOnly &&
        !acOnly &&
        !kitchenOnly &&
        !parkingOnly &&
        !tvOnly &&
        !ironOnly &&
        !washerOnly &&
        !fridgeOnly &&
        !cookwareOnly &&
        !bbqOnly &&
        !kidsPlayOnly &&
        !babyGearOnly;
  }

  RoomSearchQuery copyWith({
    String? tenPhong,
    bool clearTenPhong = false,
    int? loaiHinhId,
    bool clearLoaiHinhId = false,
    int? viTriId,
    bool clearViTriId = false,
    String? locationLabel,
    bool clearLocationLabel = false,
    double? minPrice,
    bool clearMinPrice = false,
    double? maxPrice,
    bool clearMaxPrice = false,
    int? minGuests,
    bool clearMinGuests = false,
    int? phongNgu,
    bool clearPhongNgu = false,
    int? phongTam,
    bool clearPhongTam = false,
    int? giuong,
    bool clearGiuong = false,
    bool? petsOnly,
    int? minPets,
    bool clearMinPets = false,
    DateTime? checkIn,
    DateTime? checkOut,
    bool clearDateRange = false,
    String? sort,
    bool clearSort = false,
    bool? wifiOnly,
    bool? poolOnly,
    bool? acOnly,
    bool? kitchenOnly,
    bool? parkingOnly,
    bool? tvOnly,
    bool? ironOnly,
    bool? washerOnly,
    bool? fridgeOnly,
    bool? cookwareOnly,
    bool? bbqOnly,
    bool? kidsPlayOnly,
    bool? babyGearOnly,
    int? roomCount,
    int? adults,
    int? children,
    List<int>? childrenAges,
    int? pageSize,
  }) {
    final nextPetsOnly = petsOnly ?? this.petsOnly;
    final nextMinPets = clearMinPets
        ? null
        : (minPets ?? (nextPetsOnly ? this.minPets : null));
    return RoomSearchQuery(
      tenPhong: clearTenPhong ? null : (tenPhong ?? this.tenPhong),
      loaiHinhId: clearLoaiHinhId ? null : (loaiHinhId ?? this.loaiHinhId),
      viTriId: clearViTriId ? null : (viTriId ?? this.viTriId),
      locationLabel: clearLocationLabel
          ? null
          : (locationLabel ?? this.locationLabel),
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      minGuests: clearMinGuests ? null : (minGuests ?? this.minGuests),
      phongNgu: clearPhongNgu ? null : (phongNgu ?? this.phongNgu),
      phongTam: clearPhongTam ? null : (phongTam ?? this.phongTam),
      giuong: clearGiuong ? null : (giuong ?? this.giuong),
      petsOnly: nextPetsOnly,
      minPets: nextMinPets,
      checkIn: clearDateRange ? null : (checkIn ?? this.checkIn),
      checkOut: clearDateRange ? null : (checkOut ?? this.checkOut),
      sort: clearSort ? null : (sort ?? this.sort),
      wifiOnly: wifiOnly ?? this.wifiOnly,
      poolOnly: poolOnly ?? this.poolOnly,
      acOnly: acOnly ?? this.acOnly,
      kitchenOnly: kitchenOnly ?? this.kitchenOnly,
      parkingOnly: parkingOnly ?? this.parkingOnly,
      tvOnly: tvOnly ?? this.tvOnly,
      ironOnly: ironOnly ?? this.ironOnly,
      washerOnly: washerOnly ?? this.washerOnly,
      fridgeOnly: fridgeOnly ?? this.fridgeOnly,
      cookwareOnly: cookwareOnly ?? this.cookwareOnly,
      bbqOnly: bbqOnly ?? this.bbqOnly,
      kidsPlayOnly: kidsPlayOnly ?? this.kidsPlayOnly,
      babyGearOnly: babyGearOnly ?? this.babyGearOnly,
      roomCount: roomCount ?? this.roomCount,
      adults: adults ?? this.adults,
      children: children ?? this.children,
      childrenAges: childrenAges ?? this.childrenAges,
      pageSize: pageSize ?? this.pageSize,
    );
  }

  RoomSearchQuery clearAdvancedFilters() {
    return RoomSearchQuery(
      tenPhong: tenPhong,
      viTriId: viTriId,
      locationLabel: locationLabel,
      minGuests: minGuests,
      petsOnly: petsOnly,
      minPets: minPets,
      checkIn: checkIn,
      checkOut: checkOut,
      sort: sort,
      roomCount: roomCount,
      adults: adults,
      children: children,
      childrenAges: childrenAges,
      pageSize: pageSize,
    );
  }

  String get cacheKey {
    String d(DateTime? v) => v == null ? '' : '${v.year}-${v.month}-${v.day}';
    return [
      tenPhong?.trim() ?? '',
      loaiHinhId ?? '',
      viTriId ?? '',
      minPrice?.round() ?? '',
      maxPrice?.round() ?? '',
      minGuests ?? '',
      roomCount,
      phongNgu ?? '',
      phongTam ?? '',
      giuong ?? '',
      petsOnly,
      minPets ?? '',
      d(checkIn),
      d(checkOut),
      sort ?? '',
      wifiOnly,
      poolOnly,
      acOnly,
      kitchenOnly,
      parkingOnly,
      tvOnly,
      ironOnly,
      washerOnly,
      fridgeOnly,
      cookwareOnly,
      bbqOnly,
      kidsPlayOnly,
      babyGearOnly,
      pageSize,
    ].join('|');
  }
}
