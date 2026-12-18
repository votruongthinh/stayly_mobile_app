import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/screens/booking/booking_availability_calendar_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class TripEditModal extends StatefulWidget {
  const TripEditModal({super.key, required this.booking});

  final BookingModel booking;

  static Future<bool?> show(BuildContext context, BookingModel booking) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TripEditModal(booking: booking),
    );
  }

  @override
  State<TripEditModal> createState() => _TripEditModalState();
}

class _TripEditModalState extends State<TripEditModal> {
  late DateTime _checkIn;
  late DateTime _checkOut;
  late TimeOfDay _checkInTime;
  late TimeOfDay _checkOutTime;
  late int _adultsCount;
  late List<int?> _childrenAges;
  late int _petsCount;
  late int _roomQuantity;

  List<BookingUnavailableRange> _otherUnavailableRanges = const [];
  bool _isLoadingRanges = false;
  String? _validationError;

  bool get _isHotelRoomTypeBooking => widget.booking.loaiPhongId != null;

  RoomTypeModel? get _bookingRoomType {
    final rtId = widget.booking.loaiPhongId;
    if (rtId == null) return null;
    final list = widget.booking.phong?.loaiPhongs ?? const <RoomTypeModel>[];
    for (final item in list) {
      if (item.id == rtId) return item;
    }
    return null;
  }

  int get _maxRooms => _bookingRoomType?.soLuongPhong ?? 50;

  @override
  void initState() {
    super.initState();
    _checkIn = widget.booking.ngayDen.toLocal();
    _checkOut = widget.booking.ngayDi.toLocal();
    _checkInTime = TimeOfDay(hour: _checkIn.hour, minute: _checkIn.minute);
    _checkOutTime = TimeOfDay(hour: _checkOut.hour, minute: _checkOut.minute);
    _roomQuantity = widget.booking.soLuongPhongDat.clamp(1, 50);
    _adultsCount = widget.booking.soNguoiLon.clamp(1, 255);
    _childrenAges = List<int?>.generate(widget.booking.soTreEm, (index) {
      if (index < widget.booking.doTuoiTreEm.length) {
        return widget.booking.doTuoiTreEm[index];
      }
      return null;
    });
    _petsCount = widget.booking.soThuCung;
    _loadOtherUnavailableRanges();
  }

  Future<List<BookingUnavailableRange>> _fetchOtherUnavailableRanges() async {
    final bookingProvider = Provider.of<BookingProvider?>(
      context,
      listen: false,
    );
    if (bookingProvider == null || widget.booking.maPhong <= 0) {
      return _otherUnavailableRanges;
    }
    final allRanges = await bookingProvider.getRoomUnavailableRanges(
      widget.booking.maPhong,
      loaiPhongId: widget.booking.loaiPhongId,
    );
    var skippedOwnRange = false;
    final filtered = <BookingUnavailableRange>[];
    for (final range in allRanges) {
      final matchesOwn =
          !skippedOwnRange &&
          range.checkIn.difference(widget.booking.ngayDen).inSeconds.abs() <=
              60 &&
          range.checkOut.difference(widget.booking.ngayDi).inSeconds.abs() <=
              60;
      if (matchesOwn) {
        skippedOwnRange = true;
        continue;
      }
      filtered.add(range);
    }
    return filtered;
  }

  Future<void> _loadOtherUnavailableRanges() async {
    final bookingProvider = Provider.of<BookingProvider?>(
      context,
      listen: false,
    );
    if (bookingProvider == null || widget.booking.maPhong <= 0) return;

    setState(() => _isLoadingRanges = true);
    try {
      final filtered = await _fetchOtherUnavailableRanges();
      if (!mounted) return;
      setState(() => _otherUnavailableRanges = filtered);
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() => _isLoadingRanges = false);
      }
    }
  }

  int get _maxGuests {
    final rt = _bookingRoomType;
    if (rt != null) {
      return (rt.soKhachToiDa * _roomQuantity).clamp(1, 255);
    }
    final cap = widget.booking.phong?.khach;
    if (_isHotelRoomTypeBooking) {
      return ((cap != null && cap > 0 ? cap : 2) * _roomQuantity).clamp(1, 255);
    }
    return (cap != null && cap > 0) ? cap : 20;
  }

  bool get _petsAllowed {
    final rt = _bookingRoomType;
    if (rt != null) {
      return rt.choPhepThuCung && rt.soThuCungToiDa > 0;
    }
    return widget.booking.phong?.choPhepThuCung == true &&
        (widget.booking.phong?.soThuCungToiDa ?? 0) > 0;
  }

  int get _maxPets {
    if (!_petsAllowed) return 0;
    final rt = _bookingRoomType;
    if (rt != null) {
      return (rt.soThuCungToiDa * _roomQuantity).clamp(0, 255);
    }
    final base = widget.booking.phong?.soThuCungToiDa ?? 0;
    return _isHotelRoomTypeBooking
        ? (base * _roomQuantity).clamp(0, 255)
        : base;
  }

  int get _humanGuests => _adultsCount + _childrenAges.length;

  int get _stayUnits {
    final units = calculateStayUnits(_checkIn, _checkOut);
    return units > 0 ? units : 1;
  }

  double get _unitPrice =>
      widget.booking.giaDonVi ??
      _bookingRoomType?.giaTien ??
      widget.booking.phong?.giaTien ??
      0;

  double get _childSurchargeTotal {
    final perNight =
        _bookingRoomType?.phuThuTreEm ?? widget.booking.phong?.phuThuTreEm ?? 0;
    if (perNight <= 0) return 0;
    final validAges = _childrenAges.whereType<int>().toList(growable: false);
    return countChargeableChildren(validAges) * perNight * _stayUnits;
  }

  double get _petSurchargeTotal {
    final perNight =
        _bookingRoomType?.phuThuThuCung ??
        widget.booking.phong?.phuThuThuCung ??
        0;
    if (perNight <= 0 || _petsCount <= 0) return 0;
    return _petsCount * perNight * _stayUnits;
  }

  double get _estimatedTotal =>
      (_unitPrice *
          _stayUnits *
          (_isHotelRoomTypeBooking ? _roomQuantity : 1)) +
      _childSurchargeTotal +
      _petSurchargeTotal;

  bool get _hasScheduleChanged =>
      _checkIn.millisecondsSinceEpoch !=
          widget.booking.ngayDen.toLocal().millisecondsSinceEpoch ||
      _checkOut.millisecondsSinceEpoch !=
          widget.booking.ngayDi.toLocal().millisecondsSinceEpoch ||
      _roomQuantity != widget.booking.soLuongPhongDat;

  bool _overlapsOther(DateTime start, DateTime end) {
    final now = DateTime.now();
    for (final range in _otherUnavailableRanges) {
      if (!range.isActiveAt(now)) continue;
      if (range.overlapsRange(start, end)) return true;
    }
    return false;
  }

  Future<void> _pickDateRange() async {
    final picked = await openBookingAvailabilityCalendar(
      context,
      roomTitle: widget.booking.phong?.tenPhong ?? 'Chỗ nghỉ Stayly',
      roomTypeName: widget.booking.tenLoaiPhongSnapshot,
      initialCheckIn: _checkIn,
      initialCheckOut: _checkOut,
      checkInTime: _checkInTime,
      checkOutTime: _checkOutTime,
      unavailableRanges: _otherUnavailableRanges,
      isLoading: _isLoadingRanges,
      title: 'Chọn lại ngày nhận và trả phòng',
      onRefreshAvailability: () async {
        final refreshed = await _fetchOtherUnavailableRanges();
        if (mounted) {
          setState(() => _otherUnavailableRanges = refreshed);
        }
        return refreshed;
      },
    );
    if (picked == null || !mounted) return;

    final nextIn = DateTime(
      picked.start.year,
      picked.start.month,
      picked.start.day,
      _checkInTime.hour,
      _checkInTime.minute,
    );
    var nextOut = DateTime(
      picked.end.year,
      picked.end.month,
      picked.end.day,
      _checkOutTime.hour,
      _checkOutTime.minute,
    );
    if (!nextOut.isAfter(nextIn) && _checkInTime.hour < 23) {
      final autoHour = (_checkInTime.hour + 4).clamp(_checkInTime.hour + 1, 23);
      _checkOutTime = TimeOfDay(hour: autoHour, minute: _checkInTime.minute);
      nextOut = DateTime(
        picked.end.year,
        picked.end.month,
        picked.end.day,
        _checkOutTime.hour,
        _checkOutTime.minute,
      );
    }

    setState(() {
      _checkIn = nextIn;
      _checkOut = nextOut;
      _validationError = _validateLocal();
    });
  }

  Future<void> _pickTime({required bool isCheckIn}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isCheckIn ? _checkInTime : _checkOutTime,
      helpText: isCheckIn ? 'Chọn giờ nhận phòng' : 'Chọn giờ trả phòng',
      cancelText: 'Hủy',
      confirmText: 'Xong',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;

    setState(() {
      if (isCheckIn) {
        _checkInTime = picked;
        _checkIn = DateTime(
          _checkIn.year,
          _checkIn.month,
          _checkIn.day,
          picked.hour,
          picked.minute,
        );
      } else {
        _checkOutTime = picked;
        _checkOut = DateTime(
          _checkOut.year,
          _checkOut.month,
          _checkOut.day,
          picked.hour,
          picked.minute,
        );
      }
      _validationError = _validateLocal();
    });
  }

  String? _validateLocal() {
    final earliestAllowed = DateTime.now().subtract(const Duration(minutes: 5));
    if (_checkIn.isBefore(earliestAllowed)) {
      return 'Ngày giờ nhận phòng không được nhỏ hơn thời điểm hiện tại.';
    }
    if (!_checkOut.isAfter(_checkIn)) {
      return 'Ngày giờ trả phòng phải sau ngày giờ nhận phòng.';
    }
    if (!hasAtLeastOneCalendarNight(_checkIn, _checkOut)) {
      return 'Thời gian lưu trú phải tối thiểu 1 đêm (ngày trả phòng sau ngày nhận phòng).';
    }
    if (_overlapsOther(_checkIn, _checkOut)) {
      return 'Khoảng thời gian này đã có đơn khác đặt trước.';
    }
    if (_humanGuests > _maxGuests) {
      return 'Tổng số khách vượt quá sức chứa tối đa ($_maxGuests khách).';
    }
    if (_childrenAges.any((age) => age == null)) {
      return 'Vui lòng chọn đầy đủ độ tuổi cho từng trẻ em (0 – 17 tuổi).';
    }
    if (_petsCount > 0 && (!_petsAllowed || _petsCount > _maxPets)) {
      return 'Số thú cưng vượt quá chính sách của chỗ nghỉ.';
    }
    return null;
  }

  Future<void> _submit() async {
    final err = _validateLocal();
    if (err != null) {
      setState(() => _validationError = err);
      return;
    }

    final bookingProvider = context.read<BookingProvider>();
    final updated = await bookingProvider.updateBooking(
      widget.booking.id,
      checkIn: _checkIn,
      checkOut: _checkOut,
      adultsCount: _adultsCount,
      childrenCount: _childrenAges.length,
      childAges: _childrenAges.whereType<int>().toList(growable: false),
      petsCount: _petsCount,
      roomTypeId: widget.booking.loaiPhongId,
      roomQuantity: _isHotelRoomTypeBooking ? _roomQuantity : null,
    );

    if (!mounted) return;
    if (updated != null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _validationError =
            bookingProvider.errorMessage ?? 'Không thể cập nhật đơn đặt phòng.';
      });
    }
  }

  String _formatTimeOfDay(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final bookingProvider = context.watch<BookingProvider>();
    final isSubmitting = bookingProvider.isSubmitting;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl + 4),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHeader(isSubmitting),
          const Divider(height: 1, color: AppColors.border),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_isLoadingRanges)
                    const Padding(
                      padding: EdgeInsets.only(bottom: AppSpacing.sm),
                      child: LinearProgressIndicator(minHeight: 2),
                    ),
                  Text(
                    'Thời gian lưu trú',
                    style: AppTypography.bodyLarge.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _buildStayTimeCard(isSubmitting),
                  ..._buildRoomQuantitySection(isSubmitting),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Thành phần khách (tối đa $_maxGuests khách)',
                    style: AppTypography.bodyLarge.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _buildGuestsCard(isSubmitting),
                  ..._buildNotices(),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _isHotelRoomTypeBooking && _roomQuantity > 1
                            ? 'Tạm tính ($_stayUnits đêm × $_roomQuantity phòng)'
                            : 'Tạm tính ($_stayUnits đêm)',
                        style: AppTypography.body,
                      ),
                      Text(
                        formatVnd(_estimatedTotal),
                        style: AppTypography.heading3.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: isSubmitting ? null : _submit,
                      child: Text(
                        isSubmitting ? 'Đang lưu...' : 'Lưu thay đổi',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isSubmitting) {
    final roomTitle = widget.booking.phong?.tenPhong ?? 'Chỗ nghỉ Stayly';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Chỉnh sửa đơn đặt phòng', style: AppTypography.heading3),
                Text(
                  roomTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Đóng',
            onPressed: isSubmitting
                ? null
                : () => Navigator.of(context).pop(false),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildStayTimeCard(bool isSubmitting) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: AppRadius.smAll,
            onTap: isSubmitting ? null : _pickDateRange,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Nhận phòng', style: AppTypography.caption),
                      Text(
                        '${formatViDate(_checkIn)} • ${_formatTimeOfDay(_checkInTime)}',
                        style: AppTypography.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Trả phòng', style: AppTypography.caption),
                      Text(
                        '${formatViDate(_checkOut)} • ${_formatTimeOfDay(_checkOutTime)}',
                        style: AppTypography.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.calendar_month_outlined,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
          const Divider(height: AppSpacing.md),
          _buildTimeButtons(isSubmitting),
        ],
      ),
    );
  }

  Widget _buildTimeButtons(bool isSubmitting) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: isSubmitting ? null : () => _pickTime(isCheckIn: true),
            icon: const Icon(Icons.schedule_rounded, size: 16),
            label: Text(
              'Giờ nhận: ${_formatTimeOfDay(_checkInTime)}',
              style: const TextStyle(fontSize: 12.5),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: isSubmitting ? null : () => _pickTime(isCheckIn: false),
            icon: const Icon(Icons.schedule_rounded, size: 16),
            label: Text(
              'Giờ trả: ${_formatTimeOfDay(_checkOutTime)}',
              style: const TextStyle(fontSize: 12.5),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildRoomQuantitySection(bool isSubmitting) {
    return [
      if (_isHotelRoomTypeBooking) ...[
        const SizedBox(height: AppSpacing.md),
        Text(
          'Hạng phòng & Số lượng',
          style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.xs),
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: AppColors.border),
          ),
          child: _EditStepperRow(
            title: widget.booking.tenLoaiPhongSnapshot ?? 'Số phòng đặt',
            subtitle: 'Số lượng phòng cùng hạng',
            value: _roomQuantity,
            onDecrement: _roomQuantity > 1 && !isSubmitting
                ? () => setState(() {
                    _roomQuantity--;
                    if (_humanGuests > _maxGuests) {
                      final excess = _humanGuests - _maxGuests;
                      final trimChildren = excess.clamp(
                        0,
                        _childrenAges.length,
                      );
                      _childrenAges = _childrenAges.sublist(
                        0,
                        _childrenAges.length - trimChildren,
                      );
                      final remainingExcess = excess - trimChildren;
                      if (remainingExcess > 0) {
                        _adultsCount = (_adultsCount - remainingExcess).clamp(
                          1,
                          _maxGuests,
                        );
                      }
                    }
                    if (_petsCount > _maxPets) {
                      _petsCount = _maxPets;
                    }
                    _validationError = _validateLocal();
                  })
                : null,
            onIncrement: _roomQuantity < _maxRooms && !isSubmitting
                ? () => setState(() {
                    _roomQuantity++;
                    _validationError = _validateLocal();
                  })
                : null,
          ),
        ),
      ],
    ];
  }

  Widget _buildGuestsCard(bool isSubmitting) {
    final remainingHumans = (_maxGuests - _humanGuests).clamp(0, _maxGuests);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _EditStepperRow(
            title: 'Người lớn',
            subtitle: 'Từ 18 tuổi trở lên',
            value: _adultsCount,
            onDecrement: _adultsCount > 1 && !isSubmitting
                ? () => setState(() {
                    _adultsCount--;
                    _validationError = _validateLocal();
                  })
                : null,
            onIncrement: remainingHumans > 0 && !isSubmitting
                ? () => setState(() {
                    _adultsCount++;
                    _validationError = _validateLocal();
                  })
                : null,
          ),
          const Divider(height: AppSpacing.md),
          _EditStepperRow(
            title: 'Trẻ em',
            subtitle: 'Độ tuổi 0 – 17',
            value: _childrenAges.length,
            onDecrement: _childrenAges.isNotEmpty && !isSubmitting
                ? () => setState(() {
                    _childrenAges = _childrenAges.sublist(
                      0,
                      _childrenAges.length - 1,
                    );
                    _validationError = _validateLocal();
                  })
                : null,
            onIncrement: remainingHumans > 0 && !isSubmitting
                ? () => setState(() {
                    _childrenAges = [..._childrenAges, null];
                    _validationError = _validateLocal();
                  })
                : null,
          ),
          ..._buildChildAgeFields(isSubmitting),
          const Divider(height: AppSpacing.md),
          _EditStepperRow(
            title: 'Thú cưng',
            subtitle: _petsAllowed
                ? 'Tối đa $_maxPets thú cưng'
                : 'Chỗ nghỉ không nhận thú cưng',
            value: _petsCount,
            onDecrement: _petsCount > 0 && !isSubmitting
                ? () => setState(() {
                    _petsCount--;
                    _validationError = _validateLocal();
                  })
                : null,
            onIncrement: _petsAllowed && _petsCount < _maxPets && !isSubmitting
                ? () => setState(() {
                    _petsCount++;
                    _validationError = _validateLocal();
                  })
                : null,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildChildAgeFields(bool isSubmitting) {
    return [
      if (_childrenAges.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.sm),
        for (var i = 0; i < _childrenAges.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: DropdownButtonFormField<int>(
              initialValue: _childrenAges[i],
              isExpanded: true,
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: AppColors.surface,
                labelText: 'Tuổi trẻ em ${i + 1}',
                border: OutlineInputBorder(borderRadius: AppRadius.smAll),
              ),
              items: [
                for (var age = 0; age <= 17; age++)
                  DropdownMenuItem(
                    value: age,
                    child: Text(formatChildAgeLabel(age)),
                  ),
              ],
              onChanged: isSubmitting
                  ? null
                  : (val) => setState(() {
                      final next = List<int?>.from(_childrenAges);
                      next[i] = val;
                      _childrenAges = next;
                      _validationError = _validateLocal();
                    }),
            ),
          ),
      ],
    ];
  }

  List<Widget> _buildNotices() {
    return [
      if (_hasScheduleChanged) ...[
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.warningTint,
            borderRadius: AppRadius.smAll,
          ),
          child: const Text(
            'Thay đổi ngày lưu trú sẽ tính lại tổng tiền theo giá phòng hiện tại và tạo phiên thanh toán mới.',
            style: TextStyle(fontSize: 12.5),
          ),
        ),
      ],
      if (_validationError != null) ...[
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.errorTint,
            borderRadius: AppRadius.smAll,
          ),
          child: Text(
            _validationError!,
            style: const TextStyle(
              color: AppColors.error,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ];
  }
}

class _EditStepperRow extends StatelessWidget {
  const _EditStepperRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String title;
  final String subtitle;
  final int value;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(subtitle, style: AppTypography.caption),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Giảm $title',
          onPressed: onDecrement,
          icon: const Icon(Icons.remove_circle_outline_rounded),
        ),
        SizedBox(
          width: 24,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          tooltip: 'Tăng $title',
          onPressed: onIncrement,
          icon: const Icon(Icons.add_circle_outline_rounded),
        ),
      ],
    );
  }
}
