import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/services/booking_service.dart';
import 'package:flutter/material.dart'
    show ChangeNotifier, DateTimeRange, TimeOfDay;

class BookingProvider extends ChangeNotifier {
  BookingProvider({BookingService? bookingService})
    : _bookingService = bookingService ?? BookingService();

  final BookingService _bookingService;

  static const TimeOfDay defaultCheckInTime = TimeOfDay(hour: 14, minute: 0);
  static const TimeOfDay defaultCheckOutTime = TimeOfDay(hour: 12, minute: 0);

  int? _currentRoomId;
  bool _isHotelRoom = false;
  RoomTypeModel? _selectedRoomType;
  int _roomQuantity = 1;
  DateTime? _checkIn;
  DateTime? _checkOut;
  TimeOfDay _checkInTime = defaultCheckInTime;
  TimeOfDay _checkOutTime = defaultCheckOutTime;
  bool _checkOutTimeAutoAdjustedForSameDay = false;
  int _adultsCount = 1;
  List<int?> _childrenAges = const [];
  int _petsCount = 0;

  List<BookingUnavailableRange> _unavailableRanges = const [];
  List<BookingUnavailableRange> _hotelUnavailableRanges = const [];
  List<RoomTypeAvailabilityModel> _roomTypesAvailability = const [];
  bool _isLoadingAvailability = false;
  int _availabilityRequestId = 0;
  DateTime? _lastAvailabilityFetchedAt;
  String? _availabilityErrorMessage;

  List<BookingModel> _myBookings = const [];
  bool _isLoadingMyBookings = false;
  String? _myBookingsError;
  String _selectedFilter = 'upcoming';

  bool _isSubmitting = false;
  String? _errorMessage;

  int? get currentRoomId => _currentRoomId;
  bool get isHotelRoom => _isHotelRoom;
  RoomTypeModel? get selectedRoomType => _selectedRoomType;
  int get roomQuantity => _roomQuantity;
  DateTime? get checkIn => _checkIn;
  DateTime? get checkOut => _checkOut;
  TimeOfDay get checkInTime => _checkInTime;
  TimeOfDay get checkOutTime => _checkOutTime;
  int get adultsCount => _adultsCount;
  int get childrenCount => _childrenAges.length;
  List<int?> get childrenAges => _childrenAges;
  int get petsCount => _petsCount;
  int get guestCount => _adultsCount + _childrenAges.length;
  bool get hasUnselectedChildAges => _childrenAges.any((age) => age == null);

  List<BookingUnavailableRange> get unavailableRanges => _unavailableRanges;

  List<BookingUnavailableRange> activeUnavailableRanges([DateTime? now]) {
    final current = now ?? DateTime.now();
    return _unavailableRanges
        .where((range) => range.isActiveAt(current))
        .toList(growable: false);
  }

  BookingUnavailableRange? findFirstOverlapInRange(
    DateTime start,
    DateTime end, {
    DateTime? now,
  }) {
    for (final range in activeUnavailableRanges(now)) {
      if (range.overlapsRange(start, end)) return range;
    }
    return null;
  }

  ({
    StayNightStatus status,
    DateTime? holdUntil,
    List<({DateTime night, StayNightStatus status})> nights,
  })
  draftAvailability(BookingDraft draft, {DateTime? now}) {
    final current = now ?? DateTime.now();
    // Lịch đang nạp là của phòng/hạng phòng khác thì chưa đủ dữ liệu để kết luận.
    final sameTarget =
        _currentRoomId == draft.roomId &&
        (draft.roomTypeId == null || _selectedRoomType?.id == draft.roomTypeId);
    final overlaps = sameTarget
        ? activeUnavailableRanges(current)
              .where((r) => r.overlapsRange(draft.checkIn, draft.checkOut))
              .toList(growable: false)
        : const <BookingUnavailableRange>[];

    StayNightStatus statusOf(Iterable<BookingUnavailableRange> ranges) =>
        ranges.any((r) => r.isBooked)
        ? StayNightStatus.booked
        : (ranges.isNotEmpty
              ? StayNightStatus.holding
              : StayNightStatus.available);

    final avail = sameTarget && draft.roomTypeId != null
        ? availabilityForRoomType(draft.roomTypeId!)
        : null;
    // Khách sạn còn phòng nhưng không đủ số phòng khách chọn (không ai đang giữ chỗ).
    final notEnoughRooms =
        avail != null &&
        avail.hasDateRange &&
        avail.holdingRooms == 0 &&
        avail.remainingRooms < draft.roomQuantity;
    final status = notEnoughRooms ? StayNightStatus.booked : statusOf(overlaps);

    DateTime? holdUntil;
    for (final r in overlaps) {
      final expiry = r.isHolding ? r.holdExpiresAt : null;
      if (expiry != null && (holdUntil == null || expiry.isAfter(holdUntil))) {
        holdUntil = expiry;
      }
    }

    final checkIn = draft.checkIn.toLocal();
    final checkOut = draft.checkOut.toLocal();
    final end = DateTime(checkOut.year, checkOut.month, checkOut.day);
    final nights = <({DateTime night, StayNightStatus status})>[];
    for (
      var day = DateTime(checkIn.year, checkIn.month, checkIn.day);
      day.isBefore(end);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      nights.add((
        night: day,
        status: notEnoughRooms
            ? StayNightStatus.booked
            : statusOf(overlaps.where((r) => r.occupiesStayNight(day))),
      ));
    }
    return (status: status, holdUntil: holdUntil, nights: nights);
  }

  List<RoomTypeAvailabilityModel> get roomTypesAvailability =>
      _roomTypesAvailability;
  bool get isLoadingAvailability => _isLoadingAvailability;
  String? get availabilityErrorMessage => _availabilityErrorMessage;

  RoomTypeAvailabilityModel? availabilityForRoomType(int roomTypeId) {
    for (final item in _roomTypesAvailability) {
      if (item.loaiPhongId == roomTypeId) return item;
    }
    return null;
  }

  RoomTypeAvailabilityModel? get selectedRoomTypeAvailability =>
      _selectedRoomType != null
      ? availabilityForRoomType(_selectedRoomType!.id)
      : null;

  int? get selectedRoomTypeTotalRooms => _isHotelRoom
      ? (selectedRoomTypeAvailability?.soLuongPhong ??
            _selectedRoomType?.soLuongPhong)
      : null;

  List<RoomTypeOccupancySegment> activeOccupancySegmentsForSelectedRoomType([
    DateTime? now,
  ]) {
    if (!_isHotelRoom || _selectedRoomType == null) return const [];
    final avail = selectedRoomTypeAvailability;
    if (avail == null) return const [];
    return avail.activeOccupancySegments(now);
  }

  int get maxSelectableRoomQuantity {
    final rt = _selectedRoomType;
    if (rt == null) return 1;
    final avail = selectedRoomTypeAvailability;
    if (avail != null && avail.hasDateRange) {
      return avail.remainingRooms;
    }
    return rt.soLuongPhong;
  }

  int effectiveMaxGuests(RoomModel room) {
    if (room.isHotel && _selectedRoomType != null) {
      return (_selectedRoomType!.soKhachToiDa * _roomQuantity).clamp(1, 255);
    }
    return (room.khach != null && room.khach! > 0) ? room.khach! : 10;
  }

  bool effectivePetsAllowed(RoomModel room) {
    if (room.isHotel && _selectedRoomType != null) {
      return _selectedRoomType!.choPhepThuCung &&
          _selectedRoomType!.soThuCungToiDa > 0;
    }
    return room.choPhepThuCung && room.soThuCungToiDa > 0;
  }

  int effectiveMaxPets(RoomModel room) {
    if (!effectivePetsAllowed(room)) return 0;
    if (room.isHotel && _selectedRoomType != null) {
      return (_selectedRoomType!.soThuCungToiDa * _roomQuantity).clamp(0, 255);
    }
    return room.soThuCungToiDa;
  }

  double effectiveNightlyPrice(RoomModel room) {
    if (room.isHotel && _selectedRoomType != null) {
      return _selectedRoomType!.giaTien;
    }
    return room.giaTien;
  }

  List<BookingModel> get myBookings => _myBookings;
  bool get isLoadingMyBookings => _isLoadingMyBookings;
  String? get myBookingsError => _myBookingsError;
  String get selectedFilter => _selectedFilter;

  int countForTripGroup(TripTabGroup group) =>
      _myBookings.where((b) => b.tripTabGroup == group).length;

  int _upcomingPriority(BookingModel booking) {
    if (booking.isPending) return 0;
    if (booking.isCheckedIn) return 1;
    return 2;
  }

  List<BookingModel> get filteredMyBookings {
    switch (_selectedFilter) {
      case 'upcoming':
        final list = _myBookings
            .where((b) => b.tripTabGroup == TripTabGroup.upcoming)
            .toList();
        list.sort((a, b) {
          final p = _upcomingPriority(a).compareTo(_upcomingPriority(b));
          if (p != 0) return p;
          return a.ngayDen.compareTo(b.ngayDen);
        });
        return list;
      case 'completed':
        final list = _myBookings
            .where((b) => b.tripTabGroup == TripTabGroup.completed)
            .toList();
        list.sort((a, b) => b.ngayDi.compareTo(a.ngayDi));
        return list;
      case 'cancelled':
        final list = _myBookings
            .where((b) => b.tripTabGroup == TripTabGroup.cancelled)
            .toList();
        list.sort((a, b) {
          final timeA = a.ngayHuy ?? a.createdAt ?? a.ngayDen;
          final timeB = b.ngayHuy ?? b.createdAt ?? b.ngayDen;
          return timeB.compareTo(timeA);
        });
        return list;
      case 'pending':
        return _myBookings.where((b) => b.isPending).toList();
      case 'confirmed':
        return _myBookings.where((b) => b.isConfirmed).toList();
      case 'checked_in':
        return _myBookings.where((b) => b.isCheckedIn).toList();
      case 'expired':
        return _myBookings.where((b) => b.isExpired).toList();
      case 'no_show':
        return _myBookings.where((b) => b.isNoShow).toList();
      default:
        return _myBookings;
    }
  }

  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  int get totalNights {
    if (_checkIn == null || _checkOut == null) return 0;
    return calculateStayUnits(_checkIn!, _checkOut!);
  }

  ({
    double roomSubtotal,
    double childSurcharge,
    double petSurcharge,
    int chargeableChildren,
    double total,
  })
  calculateEstimatedBreakdown(RoomModel room) {
    final nights = totalNights;
    if (nights <= 0) {
      return (
        roomSubtotal: 0.0,
        childSurcharge: 0.0,
        petSurcharge: 0.0,
        chargeableChildren: 0,
        total: 0.0,
      );
    }
    final validAges = _childrenAges.whereType<int>().toList(growable: false);
    final chargeableChildren = countChargeableChildren(validAges);
    final rt = room.isHotel ? _selectedRoomType : null;
    final unitPrice = rt?.giaTien ?? room.giaTien;
    final childFee = rt?.phuThuTreEm ?? room.phuThuTreEm;
    final petFee = rt?.phuThuThuCung ?? room.phuThuThuCung;
    final qty = rt != null ? _roomQuantity : 1;
    final roomSubtotal = unitPrice.roundToDouble() * nights * qty;
    final childSurcharge =
        chargeableChildren *
        (childFee > 0 ? childFee.roundToDouble() : 0.0) *
        nights;
    final petSurcharge =
        _petsCount * (petFee > 0 ? petFee.roundToDouble() : 0.0) * nights;
    return (
      roomSubtotal: roomSubtotal,
      childSurcharge: childSurcharge,
      petSurcharge: petSurcharge,
      chargeableChildren: chargeableChildren,
      total: roomSubtotal + childSurcharge + petSurcharge,
    );
  }

  void selectRoomType(RoomTypeModel roomType, {required RoomModel room}) {
    if (_selectedRoomType?.id == roomType.id) return;
    _selectedRoomType = roomType;
    final avail = availabilityForRoomType(roomType.id);
    final maxQty = (avail != null && avail.hasDateRange)
        ? avail.remainingRooms
        : roomType.soLuongPhong;
    _roomQuantity = maxQty > 0 ? _roomQuantity.clamp(1, maxQty) : 1;
    if (avail != null) {
      _unavailableRanges = List<BookingUnavailableRange>.unmodifiable(
        avail.unavailableRanges,
      );
    }
    _clampGuestCompositionForRoom(room);
    _revalidateCurrentRange();
  }

  void setRoomQuantity(int qty, {required RoomModel room}) {
    final maxQty = maxSelectableRoomQuantity;
    final clamped = maxQty > 0 ? qty.clamp(1, maxQty) : 1;
    if (_roomQuantity == clamped) return;
    _roomQuantity = clamped;
    _clampGuestCompositionForRoom(room);
    _errorMessage = null;
    notifyListeners();
  }

  void _syncActiveUnavailableRanges() {
    if (_isHotelRoom && _selectedRoomType != null) {
      final avail = availabilityForRoomType(_selectedRoomType!.id);
      if (avail != null) {
        _unavailableRanges = List<BookingUnavailableRange>.unmodifiable(
          avail.unavailableRanges,
        );
        if (avail.hasDateRange &&
            avail.remainingRooms > 0 &&
            _roomQuantity > avail.remainingRooms) {
          _roomQuantity = avail.remainingRooms;
        }
        return;
      }
    }
    _unavailableRanges = _hotelUnavailableRanges;
  }

  Future<void> initForRoom(RoomModel room, {bool forceRefresh = false}) async {
    final isDifferentRoom = _currentRoomId != room.id;
    _isHotelRoom = room.isHotel;
    if (isDifferentRoom) {
      _currentRoomId = room.id;
      _selectedRoomType = room.isHotel && room.activeLoaiPhongs.isNotEmpty
          ? room.activeLoaiPhongs.first
          : null;
      _roomQuantity = 1;
      _checkIn = null;
      _checkOut = null;
      _checkInTime = defaultCheckInTime;
      _checkOutTime = defaultCheckOutTime;
      _checkOutTimeAutoAdjustedForSameDay = false;
      _adultsCount = 1;
      _childrenAges = const [];
      _petsCount = 0;
      _unavailableRanges = const [];
      _hotelUnavailableRanges = const [];
      _roomTypesAvailability = const [];
      _availabilityErrorMessage = null;
      _errorMessage = null;
    } else {
      if (room.isHotel) {
        final active = room.activeLoaiPhongs;
        if (active.isEmpty) {
          _selectedRoomType = null;
          _roomQuantity = 1;
        } else {
          final matched = active.where((rt) => rt.id == _selectedRoomType?.id);
          _selectedRoomType = matched.isNotEmpty ? matched.first : active.first;
        }
      } else {
        _selectedRoomType = null;
        _roomQuantity = 1;
      }
      _clampGuestCompositionForRoom(room);
    }

    if (room.id <= 0) {
      notifyListeners();
      return;
    }

    await fetchRoomAvailability(
      room.id,
      forceRefresh: forceRefresh || isDifferentRoom,
    );
  }

  Future<void> fetchRoomAvailability(
    int roomId, {
    bool forceRefresh = false,
  }) async {
    if (roomId <= 0) return;
    if (!forceRefresh && _isLoadingAvailability) return;
    final hasFreshCache =
        _currentRoomId == roomId &&
        _lastAvailabilityFetchedAt != null &&
        DateTime.now().difference(_lastAvailabilityFetchedAt!) <
            const Duration(seconds: 20);
    if (!forceRefresh &&
        hasFreshCache &&
        (_unavailableRanges.isNotEmpty || _roomTypesAvailability.isNotEmpty)) {
      return;
    }

    final requestId = ++_availabilityRequestId;
    _currentRoomId = roomId;
    _isLoadingAvailability = true;
    _availabilityErrorMessage = null;
    notifyListeners();

    try {
      final result = await _bookingService.getRoomAvailabilityDetail(
        roomId,
        checkIn: _checkIn,
        checkOut: _checkOut,
      );
      if (requestId != _availabilityRequestId) return;
      _lastAvailabilityFetchedAt = DateTime.now();
      _isHotelRoom = result.isHotel || _isHotelRoom;
      _hotelUnavailableRanges = List<BookingUnavailableRange>.unmodifiable(
        result.unavailableRanges,
      );
      _roomTypesAvailability = List<RoomTypeAvailabilityModel>.unmodifiable(
        result.roomTypesAvailability,
      );
      _syncActiveUnavailableRanges();
      if (_checkIn != null &&
          _checkOut != null &&
          hasOverlapInRange(_checkIn!, _checkOut!)) {
        _errorMessage =
            'Khoảng ngày đã chọn vừa có người đặt trước. Vui lòng chọn lại ngày khác.';
      } else if (_checkIn != null &&
          _checkOut != null &&
          !hasCurrentScheduleIssue) {
        _errorMessage = null;
      }
    } on BookingException catch (error) {
      if (requestId != _availabilityRequestId) return;
      _availabilityErrorMessage = error.message;
    } catch (_) {
      if (requestId != _availabilityRequestId) return;
      _availabilityErrorMessage = 'Không thể tải lịch trống của phòng.';
    } finally {
      if (requestId == _availabilityRequestId) {
        _isLoadingAvailability = false;
        notifyListeners();
      }
    }
  }

  bool canSelectCalendarDay(
    DateTime day,
    DateTime? selectedStartDay,
    DateTime? selectedEndDay,
  ) {
    return canSelectCalendarDayForRanges(
      day: day,
      selectedStartDay: selectedStartDay,
      selectedEndDay: selectedEndDay,
      unavailableRanges: _unavailableRanges,
      checkInTime: _checkInTime,
      checkOutTime: _checkOutTime,
    );
  }

  /// Trả về `initialDateRange` an toàn (hoặc `null` nếu lịch đang chọn không hợp lệ/đã bị đặt)
  /// để `showDateRangePicker` không bao giờ văng AssertionError.
  DateTimeRange? buildSafeInitialDateRange({
    required DateTime firstDate,
    required DateTime lastDate,
  }) {
    return buildSafeInitialDateRangeForRanges(
      currentCheckIn: _checkIn,
      currentCheckOut: _checkOut,
      firstDate: firstDate,
      lastDate: lastDate,
      unavailableRanges: _unavailableRanges,
      checkInTime: _checkInTime,
      checkOutTime: _checkOutTime,
    );
  }

  bool get hasCurrentScheduleIssue {
    if (_checkIn == null || _checkOut == null) return true;
    if (_isCheckInInPast(_checkIn!)) return true;
    if (!_checkOut!.isAfter(_checkIn!)) return true;
    if (hasOverlapInRange(_checkIn!, _checkOut!)) return true;
    return false;
  }

  void clearDateSelection({bool resetTimesToDefault = false}) {
    _checkIn = null;
    _checkOut = null;
    _errorMessage = null;
    if (resetTimesToDefault || _checkOutTimeAutoAdjustedForSameDay) {
      if (resetTimesToDefault) {
        _checkInTime = defaultCheckInTime;
      }
      _checkOutTime = defaultCheckOutTime;
      _checkOutTimeAutoAdjustedForSameDay = false;
    }
    notifyListeners();
  }

  void clearBookingSelection() {
    _checkIn = null;
    _checkOut = null;
    _checkInTime = defaultCheckInTime;
    _checkOutTime = defaultCheckOutTime;
    _checkOutTimeAutoAdjustedForSameDay = false;
    _adultsCount = 1;
    _childrenAges = const [];
    _petsCount = 0;
    _errorMessage = null;
    notifyListeners();
  }

  bool hasOverlapInRange(DateTime start, DateTime end) {
    return findFirstOverlapInRange(start, end) != null;
  }

  String? setDateRange(DateTime? checkIn, DateTime? checkOut) {
    _errorMessage = null;
    if (checkIn == null || checkOut == null) {
      _checkIn = checkIn;
      _checkOut = checkOut;
      notifyListeners();
      return null;
    }

    final hasExplicitInTime = checkIn.hour != 0 || checkIn.minute != 0;
    final hasExplicitOutTime = checkOut.hour != 0 || checkOut.minute != 0;
    final isSameCalendarDay =
        checkIn.year == checkOut.year &&
        checkIn.month == checkOut.month &&
        checkIn.day == checkOut.day;

    final inTime = hasExplicitInTime
        ? TimeOfDay(hour: checkIn.hour, minute: checkIn.minute)
        : _checkInTime;
    var outTime = hasExplicitOutTime
        ? TimeOfDay(hour: checkOut.hour, minute: checkOut.minute)
        : (!isSameCalendarDay && _checkOutTimeAutoAdjustedForSameDay
              ? defaultCheckOutTime
              : _checkOutTime);

    final resolvedIn = DateTime(
      checkIn.year,
      checkIn.month,
      checkIn.day,
      inTime.hour,
      inTime.minute,
    );
    var resolvedOut = DateTime(
      checkOut.year,
      checkOut.month,
      checkOut.day,
      outTime.hour,
      outTime.minute,
    );

    var nextAutoAdjustedSameDay = false;
    if (isSameCalendarDay &&
        !hasExplicitOutTime &&
        !resolvedOut.isAfter(resolvedIn) &&
        inTime.hour < 23) {
      final autoEndHour = (inTime.hour + 4).clamp(inTime.hour + 1, 23);
      outTime = TimeOfDay(hour: autoEndHour, minute: inTime.minute);
      resolvedOut = DateTime(
        checkOut.year,
        checkOut.month,
        checkOut.day,
        outTime.hour,
        outTime.minute,
      );
      nextAutoAdjustedSameDay = true;
    }

    if (!resolvedOut.isAfter(resolvedIn)) {
      _errorMessage = 'Ngày giờ trả phòng phải sau ngày giờ nhận phòng.';
      notifyListeners();
      return _errorMessage;
    }

    if (_isCheckInInPast(resolvedIn)) {
      _errorMessage =
          'Ngày giờ nhận phòng không được nhỏ hơn thời điểm hiện tại.';
      notifyListeners();
      return _errorMessage;
    }

    if (hasOverlapInRange(resolvedIn, resolvedOut)) {
      _errorMessage =
          'Khoảng thời gian này đã có người đặt trước. Vui lòng chọn ngày hoặc giờ khác.';
      notifyListeners();
      return _errorMessage;
    }

    _checkInTime = inTime;
    _checkOutTime = outTime;
    _checkOutTimeAutoAdjustedForSameDay = nextAutoAdjustedSameDay;
    _checkIn = resolvedIn;
    _checkOut = resolvedOut;
    notifyListeners();
    if (_isHotelRoom && _currentRoomId != null && _currentRoomId! > 0) {
      fetchRoomAvailability(_currentRoomId!, forceRefresh: true);
    }
    return null;
  }

  String? setCheckInTime(TimeOfDay time) {
    _checkInTime = time;
    if (_checkIn == null) {
      _errorMessage = null;
      notifyListeners();
      return null;
    }
    _checkIn = DateTime(
      _checkIn!.year,
      _checkIn!.month,
      _checkIn!.day,
      time.hour,
      time.minute,
    );
    return _revalidateCurrentRange();
  }

  String? setCheckOutTime(TimeOfDay time) {
    _checkOutTime = time;
    _checkOutTimeAutoAdjustedForSameDay = false;
    if (_checkOut == null) {
      _errorMessage = null;
      notifyListeners();
      return null;
    }
    _checkOut = DateTime(
      _checkOut!.year,
      _checkOut!.month,
      _checkOut!.day,
      time.hour,
      time.minute,
    );
    return _revalidateCurrentRange();
  }

  bool _isCheckInInPast(DateTime checkIn) {
    final earliestAllowed = DateTime.now().subtract(const Duration(minutes: 5));
    return checkIn.isBefore(earliestAllowed);
  }

  void _clampGuestCompositionForRoom(RoomModel room) {
    final maxGuests = effectiveMaxGuests(room);
    if (_adultsCount > maxGuests) {
      _adultsCount = maxGuests;
      _childrenAges = const [];
    } else if (_adultsCount + _childrenAges.length > maxGuests) {
      final allowedChildren = (maxGuests - _adultsCount).clamp(0, maxGuests);
      _childrenAges = List<int?>.unmodifiable(
        _childrenAges.sublist(0, allowedChildren),
      );
    }
    final petsAllowed = effectivePetsAllowed(room);
    final maxPets = effectiveMaxPets(room);
    if (!petsAllowed || maxPets <= 0) {
      _petsCount = 0;
    } else if (_petsCount > maxPets) {
      _petsCount = maxPets;
    }
  }

  String? _revalidateCurrentRange() {
    _errorMessage = null;
    if (_checkIn != null && _isCheckInInPast(_checkIn!)) {
      _errorMessage =
          'Ngày giờ nhận phòng không được nhỏ hơn thời điểm hiện tại.';
    } else if (_checkIn != null && _checkOut != null) {
      if (!_checkOut!.isAfter(_checkIn!)) {
        _errorMessage = 'Ngày giờ trả phòng phải sau ngày giờ nhận phòng.';
      } else if (hasOverlapInRange(_checkIn!, _checkOut!)) {
        _errorMessage =
            'Khoảng thời gian này đã có người đặt trước. Vui lòng chọn giờ khác.';
      }
    }
    notifyListeners();
    return _errorMessage;
  }

  void setAdultsCount(int count, {int? maxGuests}) {
    final limit = (maxGuests != null && maxGuests > 0) ? maxGuests : 20;
    final maxAdults = (limit - _childrenAges.length).clamp(1, limit);
    final nextCount = count.clamp(1, maxAdults);
    if (_adultsCount == nextCount) return;
    _adultsCount = nextCount;
    _errorMessage = null;
    notifyListeners();
  }

  void setChildrenCount(int count, {int? maxGuests}) {
    final limit = (maxGuests != null && maxGuests > 0) ? maxGuests : 20;
    final maxChildren = (limit - _adultsCount).clamp(0, limit);
    final nextCount = count.clamp(0, maxChildren);
    if (nextCount == _childrenAges.length) return;

    _childrenAges = List<int?>.unmodifiable(
      List<int?>.generate(
        nextCount,
        (index) => index < _childrenAges.length ? _childrenAges[index] : null,
      ),
    );
    _errorMessage = null;
    notifyListeners();
  }

  void setChildAge(int index, int? age) {
    if (index < 0 || index >= _childrenAges.length) return;
    if (age != null && (age < 0 || age > 17)) return;
    final next = List<int?>.from(_childrenAges);
    next[index] = age;
    _childrenAges = List<int?>.unmodifiable(next);
    _errorMessage = null;
    notifyListeners();
  }

  void setPetsCount(int count, {bool petsAllowed = true, int maxPets = 5}) {
    final limit = petsAllowed && maxPets > 0 ? maxPets : 0;
    final nextCount = count.clamp(0, limit);
    if (_petsCount == nextCount) return;
    _petsCount = nextCount;
    _errorMessage = null;
    notifyListeners();
  }

  String? validateSelection({required RoomModel room}) {
    if (room.trangThai != null &&
        room.trangThai!.trim().isNotEmpty &&
        room.trangThai!.trim().toLowerCase() != 'approved') {
      return 'Phòng hiện chưa sẵn sàng nhận đặt phòng.';
    }

    if (room.isHotel) {
      if (!room.hasActiveRoomTypes) {
        return 'Chỗ nghỉ hiện chưa mở bán hạng phòng nào.';
      }
      if (_selectedRoomType == null) {
        return 'Vui lòng chọn hạng phòng trước khi tiếp tục.';
      }
      final avail = selectedRoomTypeAvailability;
      if (avail != null && avail.hasDateRange) {
        if (avail.remainingRooms <= 0) {
          if (avail.effectiveHoldingRooms() > 0) {
            return 'Hạng phòng "${_selectedRoomType!.tenLoaiPhong}" đang có khách khác giữ chỗ chờ thanh toán. Vui lòng thử lại sau ít phút hoặc chọn hạng phòng khác.';
          }
          return 'Hạng phòng "${_selectedRoomType!.tenLoaiPhong}" đã hết phòng trong khoảng ngày đã chọn.';
        }
        if (_roomQuantity > avail.remainingRooms) {
          return 'Hạng phòng "${_selectedRoomType!.tenLoaiPhong}" chỉ còn ${avail.remainingRooms} phòng trống.';
        }
      } else if (_roomQuantity > _selectedRoomType!.soLuongPhong) {
        return 'Hạng phòng "${_selectedRoomType!.tenLoaiPhong}" chỉ có tối đa ${_selectedRoomType!.soLuongPhong} phòng.';
      }
    }

    if (_checkIn == null || _checkOut == null) {
      return 'Vui lòng chọn ngày nhận phòng và ngày trả phòng.';
    }

    if (_isCheckInInPast(_checkIn!)) {
      return 'Ngày giờ nhận phòng không được nhỏ hơn thời điểm hiện tại.';
    }

    if (!_checkOut!.isAfter(_checkIn!)) {
      return 'Ngày giờ trả phòng phải lớn hơn ngày giờ nhận phòng.';
    }

    if (calculateStayUnits(_checkIn!, _checkOut!) > kMaxBookingNights) {
      return 'Mỗi đơn đặt phòng chỉ được tối đa $kMaxBookingNights đêm.';
    }

    if (_adultsCount < 1) {
      return 'Số người lớn phải ít nhất 1.';
    }

    if (hasUnselectedChildAges) {
      return 'Vui lòng chọn độ tuổi cho từng trẻ em trước khi tiếp tục.';
    }

    final maxGuests = effectiveMaxGuests(room);
    if (guestCount > maxGuests) {
      return room.isHotel && _roomQuantity > 1
          ? '$_roomQuantity phòng chỉ cho phép tối đa $maxGuests khách.'
          : 'Phòng chỉ cho phép tối đa $maxGuests khách.';
    }

    final petsAllowed = effectivePetsAllowed(room);
    final maxPets = effectiveMaxPets(room);
    if (_petsCount > 0 && (!petsAllowed || maxPets <= 0)) {
      return 'Chỗ nghỉ này không cho phép mang theo thú cưng.';
    }

    if (petsAllowed && _petsCount > maxPets) {
      return 'Chỗ nghỉ chỉ cho phép tối đa $maxPets thú cưng.';
    }

    if (hasOverlapInRange(_checkIn!, _checkOut!)) {
      return room.isHotel
          ? 'Hạng phòng đã hết phòng trong khoảng thời gian này. Vui lòng chọn ngày hoặc hạng phòng khác.'
          : 'Phòng đã được đặt trong khoảng thời gian này. Vui lòng chọn ngày khác.';
    }

    return null;
  }

  BookingDraft? buildDraftForRoom(RoomModel room) {
    final validationError = validateSelection(room: room);
    if (validationError != null) {
      _errorMessage = validationError;
      notifyListeners();
      return null;
    }

    final rt = room.isHotel ? _selectedRoomType : null;
    final qty = rt != null ? _roomQuantity : 1;

    return BookingDraft(
      roomId: room.id,
      roomName: room.tenPhong,
      roomTypeId: rt?.id,
      roomTypeName: rt?.tenLoaiPhong,
      roomQuantity: qty,
      maxRoomQuantity: rt != null ? maxSelectableRoomQuantity : 1,
      roomAddress: room.diaChiDayDu,
      roomImageUrl: room.anhDaiDien,
      hostName: room.tenChuNha,
      maxGuests: effectiveMaxGuests(room),
      checkIn: _checkIn!,
      checkOut: _checkOut!,
      guestCount: guestCount,
      adultsCount: _adultsCount,
      childrenCount: childrenCount,
      childrenAges: _childrenAges.whereType<int>().toList(growable: false),
      petsCount: _petsCount,
      petsAllowed: effectivePetsAllowed(room),
      maxPets: effectiveMaxPets(room),
      nightlyPrice: rt?.giaTien ?? room.giaTien,
      childSurchargePerNight: rt?.phuThuTreEm ?? room.phuThuTreEm,
      petSurchargePerNight: rt?.phuThuThuCung ?? room.phuThuThuCung,
    );
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  /// Với khách sạn nhiều phòng (`_isHotelRoom`), chỉ khóa lịch cục bộ khi hạng phòng đã hết phòng
  /// còn trống; ngược lại giữ lịch mở và đồng bộ lại từ Backend để không chặn nhầm phòng còn trống.
  void markDatesAsBooked(
    DateTime checkIn,
    DateTime checkOut, {
    bool clearSelection = false,
    BookingAvailabilityBlockType blockType =
        BookingAvailabilityBlockType.booked,
    DateTime? holdExpiresAt,
  }) {
    final shouldBlockRangeLocally =
        !_isHotelRoom ||
        (selectedRoomTypeAvailability != null &&
            selectedRoomTypeAvailability!.hasDateRange &&
            selectedRoomTypeAvailability!.remainingRooms <= _roomQuantity);
    if (shouldBlockRangeLocally) {
      _unavailableRanges = List<BookingUnavailableRange>.unmodifiable([
        ..._unavailableRanges,
        BookingUnavailableRange(
          checkIn: checkIn.toLocal(),
          checkOut: checkOut.toLocal(),
          blockType: blockType,
          holdExpiresAt: holdExpiresAt,
        ),
      ]);
      _lastAvailabilityFetchedAt = null;
    }
    if (clearSelection) {
      _checkIn = null;
      _checkOut = null;
      _errorMessage = null;
      if (_checkOutTimeAutoAdjustedForSameDay) {
        _checkOutTime = defaultCheckOutTime;
        _checkOutTimeAutoAdjustedForSameDay = false;
      }
    }
    notifyListeners();
    if (_isHotelRoom &&
        !shouldBlockRangeLocally &&
        _currentRoomId != null &&
        _currentRoomId! > 0) {
      fetchRoomAvailability(_currentRoomId!, forceRefresh: true);
    }
  }

  void setFilter(String filter) {
    if (_selectedFilter == filter) return;
    _selectedFilter = filter;
    notifyListeners();
  }

  int? _activeUserId;

  void syncAuthSession({required bool isAuthenticated, int? userId}) {
    if (!isAuthenticated || userId == null) {
      if (_activeUserId != null ||
          _myBookings.isNotEmpty ||
          _checkIn != null ||
          _checkOut != null ||
          _errorMessage != null) {
        clear();
      }
      return;
    }
    if (_activeUserId != userId) {
      clear();
      _activeUserId = userId;
    }
  }

  /// Tăng khi [clear] (đổi/đăng xuất tài khoản): chuyến đi của người trước về muộn bị bỏ qua.
  int _generation = 0;

  void clear() {
    _generation++;
    _activeUserId = null;
    _currentRoomId = null;
    _isHotelRoom = false;
    _selectedRoomType = null;
    _roomQuantity = 1;
    _checkIn = null;
    _checkOut = null;
    _checkInTime = defaultCheckInTime;
    _checkOutTime = defaultCheckOutTime;
    _checkOutTimeAutoAdjustedForSameDay = false;
    _adultsCount = 1;
    _childrenAges = const [];
    _petsCount = 0;
    _unavailableRanges = const [];
    _hotelUnavailableRanges = const [];
    _roomTypesAvailability = const [];
    _isLoadingAvailability = false;
    _lastAvailabilityFetchedAt = null;
    _availabilityErrorMessage = null;
    _myBookings = const [];
    _isLoadingMyBookings = false;
    _myBookingsError = null;
    _selectedFilter = 'upcoming';
    _isSubmitting = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> fetchMyBookings({bool forceRefresh = false}) async {
    if (_isLoadingMyBookings) return;
    if (!forceRefresh && _myBookings.isNotEmpty) return;

    _isLoadingMyBookings = true;
    _myBookingsError = null;
    notifyListeners();

    final generation = _generation;
    try {
      final bookings = await _bookingService.getMyBookings();
      if (generation != _generation) return;
      _myBookings = List<BookingModel>.unmodifiable(bookings);
      _myBookingsError = null;
    } on BookingException catch (e) {
      if (generation == _generation) _myBookingsError = e.message;
    } catch (_) {
      if (generation == _generation) {
        _myBookingsError =
            'Không thể tải danh sách chuyến đi. Vui lòng thử lại.';
      }
    } finally {
      if (generation == _generation) {
        _isLoadingMyBookings = false;
        notifyListeners();
      }
    }
  }

  Future<RefundPreviewModel?> fetchRefundPreview(int bookingId) async {
    _errorMessage = null;
    try {
      return await _bookingService.getRefundPreview(bookingId);
    } on BookingException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    } catch (_) {
      _errorMessage = 'Không thể tải thông tin hoàn tiền dự kiến.';
      notifyListeners();
      return null;
    }
  }

  Future<BookingModel?> cancelBookingWithResult(
    int bookingId, {
    String? reason,
  }) async {
    if (_isSubmitting) return null;

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final updated = await _bookingService.cancelBooking(
        bookingId,
        reason: reason,
      );
      _myBookings = List<BookingModel>.unmodifiable(
        _myBookings.map((item) => item.id == bookingId ? updated : item),
      );
      if (_currentRoomId == updated.maPhong) {
        // Tải lại thay vì xóa trắng: xóa sẽ làm đêm khách khác đã đặt hiện như còn trống.
        fetchRoomAvailability(updated.maPhong, forceRefresh: true);
      }
      return updated;
    } on BookingException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Không thể hủy đơn đặt phòng. Vui lòng thử lại.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> cancelBooking(int bookingId, {String? reason}) async {
    final updated = await cancelBookingWithResult(bookingId, reason: reason);
    return updated != null;
  }

  Future<List<BookingUnavailableRange>> getRoomUnavailableRanges(
    int roomId, {
    int? loaiPhongId,
  }) {
    return _bookingService.getRoomAvailability(
      roomId,
      loaiPhongId: loaiPhongId,
    );
  }

  Future<BookingModel?> updateBooking(
    int bookingId, {
    int? roomTypeId,
    int? roomQuantity,
    DateTime? checkIn,
    DateTime? checkOut,
    int? adultsCount,
    int? childrenCount,
    List<int>? childAges,
    int? petsCount,
  }) async {
    if (_isSubmitting) return null;

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final updated = await _bookingService.updateBooking(
        bookingId,
        roomTypeId: roomTypeId,
        roomQuantity: roomQuantity,
        checkIn: checkIn,
        checkOut: checkOut,
        adultsCount: adultsCount,
        childrenCount: childrenCount,
        childAges: childAges,
        petsCount: petsCount,
      );
      _myBookings = List<BookingModel>.unmodifiable(
        _myBookings.map((item) => item.id == bookingId ? updated : item),
      );
      if (_currentRoomId == updated.maPhong) {
        // Tải lại thay vì xóa trắng: xóa sẽ làm đêm khách khác đã đặt hiện như còn trống.
        fetchRoomAvailability(updated.maPhong, forceRefresh: true);
      }
      return updated;
    } on BookingException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Không thể cập nhật đơn đặt phòng. Vui lòng thử lại.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
