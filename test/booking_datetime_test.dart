import 'package:app_stayly/core/theme/app_theme.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/providers/host/host_dashboard_provider.dart';
import 'package:app_stayly/providers/notification/notification_provider.dart';
import 'package:app_stayly/widgets/room/room_booking_bar.dart';
import 'package:app_stayly/widgets/room/room_booking_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

RoomModel _testRoom({bool choPhepThuCung = false, int soThuCungToiDa = 0}) =>
    RoomModel(
      id: 7,
      tenPhong: 'Studio Quận 1',
      phongNgu: 1,
      khach: 4,
      giuong: 1,
      phongTam: 1,
      moTa: 'Phòng trung tâm',
      giaTien: 500000,
      mayGiat: false,
      banLa: false,
      tiVi: true,
      dieuHoa: true,
      wifi: true,
      bep: false,
      doXe: false,
      hoBoi: false,

      choPhepThuCung: choPhepThuCung,
      soThuCungToiDa: soThuCungToiDa,
      viTriId: 1,
      hostId: 3,
      loaiHinhId: 1,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
      trangThai: 'approved',
    );

void main() {
  group('Booking datetime models & overlap logic', () {
    test(
      'calculateStayUnits returns >= 1 for same-day hourly stay and 0 if invalid',
      () {
        final sameDayIn = DateTime(2026, 12, 10, 10, 0);
        final sameDayOut = DateTime(2026, 12, 10, 18, 0);
        expect(calculateStayUnits(sameDayIn, sameDayOut), 1);
        expect(calculateStayUnits(sameDayOut, sameDayIn), 0);
        expect(calculateStayUnits(sameDayIn, sameDayIn), 0);

        final twoNightsOut = DateTime(2026, 12, 12, 12, 0);
        expect(
          calculateStayUnits(DateTime(2026, 12, 10, 14, 0), twoNightsOut),
          2,
        );
      },
    );

    test('BookingDraft.toJson serializes full UTC ISO-8601 timestamps', () {
      final checkIn = DateTime(2026, 12, 10, 14, 30);
      final checkOut = DateTime(2026, 12, 12, 11, 45);
      final draft = BookingDraft(
        roomId: 7,
        roomName: 'Studio Quận 1',
        checkIn: checkIn,
        checkOut: checkOut,
        guestCount: 2,
        nightlyPrice: 500000,
      );

      final payload = draft.toJson();
      expect(payload['ngay_den'], checkIn.toUtc().toIso8601String());
      expect(payload['ngay_di'], checkOut.toUtc().toIso8601String());
      expect(payload['ngay_den'].toString().contains('T'), isTrue);
      expect(draft.totalNights, 2);
    });

    test(
      'BookingUnavailableRange checks hour-level overlap accurately on changeover day',
      () {
        final existing = BookingUnavailableRange.fromJson({
          'ngay_den': DateTime(2026, 12, 10, 14, 0).toUtc().toIso8601String(),
          'ngay_di': DateTime(2026, 12, 12, 12, 0).toUtc().toIso8601String(),
        });

        expect(
          existing.overlapsRange(
            DateTime(2026, 12, 12, 14, 0),
            DateTime(2026, 12, 14, 12, 0),
          ),
          isFalse,
        );

        expect(
          existing.overlapsRange(
            DateTime(2026, 12, 12, 10, 0),
            DateTime(2026, 12, 14, 12, 0),
          ),
          isTrue,
        );
      },
    );
  });

  group('BookingProvider datetime state & RoomBookingSection UI', () {
    test(
      'BookingProvider applies default 14:00/12:00 and supports time edits + same-day stays',
      () {
        final provider = BookingProvider();
        final futureDay1 = DateTime.now().add(const Duration(days: 5));
        final dayOnly1 = DateTime(
          futureDay1.year,
          futureDay1.month,
          futureDay1.day,
        );
        final dayOnly2 = dayOnly1.add(const Duration(days: 2));

        expect(provider.setDateRange(dayOnly1, dayOnly2), isNull);
        expect(provider.checkIn?.hour, 14);
        expect(provider.checkIn?.minute, 0);
        expect(provider.checkOut?.hour, 12);
        expect(provider.checkOut?.minute, 0);

        expect(
          provider.setCheckInTime(const TimeOfDay(hour: 15, minute: 30)),
          isNull,
        );
        expect(provider.checkIn?.hour, 15);
        expect(provider.checkIn?.minute, 30);

        expect(provider.setDateRange(dayOnly1, dayOnly1), isNull);
        expect(provider.checkOut!.isAfter(provider.checkIn!), isTrue);
        expect(provider.totalNights, 1);

        final draft = provider.buildDraftForRoom(_testRoom());
        expect(draft, isNotNull);
        expect(draft!.checkIn.hour, 15);
        expect(draft.checkIn.minute, 30);
      },
    );

    testWidgets(
      'RoomBookingSection renders check-in/check-out date & time controls',
      (tester) async {
        final provider = BookingProvider();
        final room = _testRoom();
        final start = DateTime.now().add(const Duration(days: 3));
        final d1 = DateTime(start.year, start.month, start.day);
        final d2 = d1.add(const Duration(days: 2));
        provider.setDateRange(d1, d2);
        provider.setCheckInTime(const TimeOfDay(hour: 15, minute: 0));
        provider.setCheckOutTime(const TimeOfDay(hour: 11, minute: 30));

        await tester.pumpWidget(
          ChangeNotifierProvider<BookingProvider>.value(
            value: provider,
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: RoomBookingSection(room: room),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Nhận: 15:00'), findsOneWidget);
        expect(find.text('Trả: 11:30'), findsOneWidget);
        final fmt = DateFormat('dd/MM/yyyy');
        expect(find.text(fmt.format(d1)), findsOneWidget);
        expect(find.text(fmt.format(d2)), findsOneWidget);
        expect(find.text('2 đêm'), findsOneWidget);
        expect(find.widgetWithText(FilledButton, 'Đặt phòng'), findsNothing);
      },
    );

    testWidgets(
      'RoomBookingSection shows an arrow badge (no nights) before dates are chosen',
      (tester) async {
        await tester.pumpWidget(
          ChangeNotifierProvider<BookingProvider>.value(
            value: BookingProvider(),
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: RoomBookingSection(room: _testRoom()),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Chọn ngày'), findsNWidgets(2));
        expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
        expect(find.textContaining('đêm'), findsNothing);
        expect(find.text('Nhận: 14:00'), findsOneWidget);
        expect(find.text('Trả: 12:00'), findsOneWidget);
      },
    );

    testWidgets('Date/time panel does not overflow on a 320px-wide phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final provider = BookingProvider();
      final start = DateTime.now().add(const Duration(days: 3));
      final d1 = DateTime(start.year, start.month, start.day);
      provider.setDateRange(d1, d1.add(const Duration(days: 12)));

      await tester.pumpWidget(
        ChangeNotifierProvider<BookingProvider>.value(
          value: provider,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: RoomBookingSection(room: _testRoom()),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nhận: 14:00'));
      await tester.pumpAndSettle();

      expect(find.text('12 đêm'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Tapping the check-in time opens the inline tray and a quick chip updates the time',
      (tester) async {
        final provider = BookingProvider();
        await tester.pumpWidget(
          ChangeNotifierProvider<BookingProvider>.value(
            value: provider,
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: RoomBookingSection(room: _testRoom()),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('16:00'), findsNothing);
        await tester.tap(find.text('Nhận: 14:00'));
        await tester.pumpAndSettle();

        expect(find.text('Giờ khác'), findsOneWidget);
        await tester.tap(find.text('16:00'));
        await tester.pumpAndSettle();

        expect(provider.checkInTime, const TimeOfDay(hour: 16, minute: 0));
        expect(find.text('Nhận: 16:00'), findsOneWidget);
        expect(find.text('Giờ khác'), findsNothing);

        await tester.tap(find.text('Trả: 12:00'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('11:00'));
        await tester.pumpAndSettle();
        expect(provider.checkOutTime, const TimeOfDay(hour: 11, minute: 0));
      },
    );

    test(
      'canSelectCalendarDay blocks occupied nights and preserves changeover days',
      () {
        final provider = BookingProvider();
        provider.markDatesAsBooked(
          DateTime(2026, 12, 10, 14, 0),
          DateTime(2026, 12, 12, 12, 0),
        );

        expect(
          provider.canSelectCalendarDay(DateTime(2026, 12, 10), null, null),
          isFalse,
        );
        expect(
          provider.canSelectCalendarDay(DateTime(2026, 12, 11), null, null),
          isFalse,
        );
        expect(
          provider.canSelectCalendarDay(DateTime(2026, 12, 12), null, null),
          isTrue,
        );

        expect(
          provider.canSelectCalendarDay(
            DateTime(2026, 12, 10),
            DateTime(2026, 12, 8),
            null,
          ),
          isTrue,
        );
        expect(
          provider.canSelectCalendarDay(
            DateTime(2026, 12, 11),
            DateTime(2026, 12, 8),
            null,
          ),
          isFalse,
        );
        expect(
          provider.canSelectCalendarDay(
            DateTime(2026, 12, 13),
            DateTime(2026, 12, 8),
            null,
          ),
          isFalse,
        );
      },
    );

    test(
      'Providers clear cached state when auth session logs out or switches',
      () {
        final bookingProvider = BookingProvider();
        bookingProvider.syncAuthSession(isAuthenticated: true, userId: 10);
        bookingProvider.markDatesAsBooked(
          DateTime(2026, 12, 10, 14, 0),
          DateTime(2026, 12, 12, 12, 0),
        );
        expect(bookingProvider.unavailableRanges, isNotEmpty);

        bookingProvider.syncAuthSession(isAuthenticated: true, userId: 20);
        expect(bookingProvider.unavailableRanges, isEmpty);

        final hostDashboard = HostDashboardProvider();
        hostDashboard.syncAuthSession(isAuthenticated: true, userId: 10);
        hostDashboard.syncAuthSession(isAuthenticated: false, userId: null);
        expect(hostDashboard.hasLoaded, isFalse);

        final notificationProvider = NotificationProvider();
        notificationProvider.syncAuthSession(isAuthenticated: true, userId: 10);
        notificationProvider.syncAuthSession(
          isAuthenticated: false,
          userId: null,
        );
        expect(notificationProvider.items, isEmpty);
      },
    );
  });

  group('BookingProvider guest composition, child ages & pet policy', () {
    test(
      'BK-H5: chặn đơn quá 30 đêm ngay trên app (khớp giới hạn Backend)',
      () {
        final provider = BookingProvider();
        final room = _testRoom();
        final base = DateTime.now().add(const Duration(days: 2));
        final d1 = DateTime(base.year, base.month, base.day, 14);

        provider.setDateRange(d1, d1.add(const Duration(days: 31)));
        expect(
          provider.validateSelection(room: room),
          contains('tối đa 30 đêm'),
        );

        provider.setDateRange(d1, d1.add(const Duration(days: 30)));
        expect(provider.validateSelection(room: room), isNull);
      },
    );

    test(
      'preserves child ages on +/- and validates required ages, capacity, pets, and past check-in',
      () {
        final provider = BookingProvider();
        final roomWithPets = _testRoom(choPhepThuCung: true, soThuCungToiDa: 2);
        final tomorrow = DateTime.now().add(const Duration(days: 2));
        final d1 = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
        final d2 = d1.add(const Duration(days: 2));

        expect(provider.setDateRange(d1, d2), isNull);

        provider.setAdultsCount(2, maxGuests: roomWithPets.khach);
        provider.setChildrenCount(2, maxGuests: roomWithPets.khach);
        expect(provider.childrenAges, [null, null]);

        expect(provider.buildDraftForRoom(roomWithPets), isNull);
        expect(provider.errorMessage, contains('độ tuổi'));

        provider.setChildAge(0, 0);
        provider.setChildAge(1, 12);

        provider.setChildrenCount(1, maxGuests: roomWithPets.khach);
        expect(provider.childrenAges, [0]);
        provider.setChildrenCount(2, maxGuests: roomWithPets.khach);
        expect(provider.childrenAges, [0, null]);
        provider.setChildAge(1, 17);

        provider.setChildrenCount(3, maxGuests: roomWithPets.khach);
        expect(provider.childrenCount, 2);

        provider.setPetsCount(
          5,
          petsAllowed: roomWithPets.choPhepThuCung,
          maxPets: roomWithPets.soThuCungToiDa,
        );
        expect(provider.petsCount, 2);

        final draft = provider.buildDraftForRoom(roomWithPets);
        expect(draft, isNotNull);
        final json = draft!.toJson();
        expect(json['so_nguoi_lon'], 2);
        expect(json['so_tre_em'], 2);
        expect(json['do_tuoi_tre_em'], [0, 17]);
        expect(json['so_thu_cung'], 2);
        expect(json['so_luong_khach'], 4);

        final yesterday = DateTime.now().subtract(const Duration(days: 1));
        expect(
          provider.setDateRange(yesterday, d2),
          contains('nhỏ hơn thời điểm hiện tại'),
        );
      },
    );

    test(
      'BookingModel parses TreEmDatPhong, price snapshot, and legacy confirmed fallback',
      () {
        final legacyBooking = BookingModel.fromJson({
          'id': 90,
          'ma_phong': 7,
          'ngay_den': '2025-01-01T14:00:00.000Z',
          'ngay_di': '2025-01-03T12:00:00.000Z',
          'so_luong_khach': 3,
          'so_nguoi_lon': 1,
          'so_tre_em': 0,
          'ma_nguoi_dat': 10,
          'trang_thai': 'confirmed',
          'ThanhToan': [],
        });

        expect(legacyBooking.soNguoiLon, 3);
        // Không suy diễn isCompleted từ confirmed + ngay_di <= now; chỉ dùng trang_thai từ backend.
        expect(legacyBooking.isConfirmed, isTrue);
        expect(legacyBooking.isCompleted, isFalse);
        expect(legacyBooking.displayStatusText, 'Đã xác nhận');

        final modernBooking = BookingModel.fromJson({
          'id': 91,
          'ma_phong': 7,
          'ngay_den': '2026-12-10T14:00:00.000Z',
          'ngay_di': '2026-12-12T12:00:00.000Z',
          'so_luong_khach': 3,
          'so_nguoi_lon': 2,
          'so_tre_em': 1,
          'so_thu_cung': 1,
          'gia_don_vi': 550000,
          'tong_tien': 1100000,
          'TreEmDatPhong': [
            {'id': 1, 'tuoi': 0},
          ],
          'ma_nguoi_dat': 10,
          'trang_thai': 'confirmed',
        });

        expect(modernBooking.doTuoiTreEm, [0]);
        expect(modernBooking.soThuCung, 1);
        expect(modernBooking.giaDonVi, 550000);
        expect(modernBooking.totalPaidOrEstimated, 1100000);
        expect(modernBooking.guestSummaryText, contains('2 người lớn'));
        expect(modernBooking.guestSummaryText, contains('<1 tuổi'));
        expect(modernBooking.guestSummaryText, contains('1 thú cưng'));
      },
    );

    testWidgets(
      'RoomBookingSection toggles child age dropdowns (0..17) and disables pets when room disallows',
      (tester) async {
        final provider = BookingProvider();
        final room = _testRoom(choPhepThuCung: false, soThuCungToiDa: 0);

        await tester.pumpWidget(
          ChangeNotifierProvider<BookingProvider>.value(
            value: provider,
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: RoomBookingSection(room: room),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Người lớn'), findsOneWidget);
        expect(find.text('Trẻ em'), findsOneWidget);
        expect(find.text('Thú cưng'), findsOneWidget);
        expect(
          find.text('Chỗ nghỉ không cho phép mang theo thú cưng'),
          findsOneWidget,
        );

        await tester.tap(find.byTooltip('Tăng số thú cưng'));
        await tester.pump();
        expect(provider.petsCount, 0);

        await tester.tap(find.byTooltip('Tăng số trẻ em'));
        await tester.pumpAndSettle();
        expect(provider.childrenCount, 1);
        expect(
          find.byKey(const ValueKey('child_age_dropdown_0')),
          findsOneWidget,
        );

        await tester.ensureVisible(
          find.byKey(const ValueKey('child_age_dropdown_0')),
        );
        await tester.tap(find.byKey(const ValueKey('child_age_dropdown_0')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dưới 1 tuổi').last);
        await tester.pumpAndSettle();

        expect(provider.childrenAges, [0]);
      },
    );

    test(
      'buildSafeInitialDateRange handles booked overlap & changeover endDay, and same-day checkout time does not leak',
      () {
        final provider = BookingProvider();
        final base = DateTime.now().add(const Duration(days: 4));
        final d1 = DateTime(base.year, base.month, base.day);
        final d2 = d1.add(const Duration(days: 1));
        final d3 = d1.add(const Duration(days: 3));
        final d4 = d1.add(const Duration(days: 4));
        final today = DateTime(
          DateTime.now().year,
          DateTime.now().month,
          DateTime.now().day,
        );
        final lastDate = today.add(const Duration(days: 365));

        expect(provider.setDateRange(d1, d2), isNull);
        provider.markDatesAsBooked(
          DateTime(d1.year, d1.month, d1.day, 14, 0),
          DateTime(d2.year, d2.month, d2.day, 12, 0),
        );
        expect(provider.hasCurrentScheduleIssue, isTrue);
        // Phải trả null để showDateRangePicker không văng AssertionError
        expect(
          provider.buildSafeInitialDateRange(
            firstDate: today,
            lastDate: lastDate,
          ),
          isNull,
        );

        provider.markDatesAsBooked(
          DateTime(d3.year, d3.month, d3.day, 14, 0),
          DateTime(d4.year, d4.month, d4.day, 12, 0),
        );
        expect(provider.setDateRange(d2, d3), isNull);
        expect(provider.canSelectCalendarDay(d3, d2, d3), isTrue);
        final safeRange = provider.buildSafeInitialDateRange(
          firstDate: today,
          lastDate: lastDate,
        );
        expect(safeRange, isNotNull);
        expect(safeRange!.start, d2);
        expect(safeRange.end, d3);

        final dFree1 = d4.add(const Duration(days: 2));
        final dFree2 = dFree1.add(const Duration(days: 2));
        expect(provider.setDateRange(dFree1, dFree1), isNull);
        expect(provider.checkOut!.hour, 18);
        expect(provider.setDateRange(dFree1, dFree2), isNull);
        expect(provider.checkOut!.hour, 12);
        expect(provider.checkOut!.minute, 0);

        provider.markDatesAsBooked(
          DateTime(dFree1.year, dFree1.month, dFree1.day, 14, 0),
          DateTime(dFree2.year, dFree2.month, dFree2.day, 12, 0),
          clearSelection: true,
        );
        expect(provider.checkIn, isNull);
        expect(provider.checkOut, isNull);
        expect(provider.errorMessage, isNull);
      },
    );

    testWidgets(
      'RoomBookingSection opens date picker cleanly when current selection conflicts and lets user pick new range',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final provider = BookingProvider();
        final room = _testRoom();
        final now = DateTime.now();
        final bookedStart = DateTime(
          now.year,
          now.month,
          now.day,
        ).add(const Duration(days: 1));
        final bookedEnd = bookedStart.add(const Duration(days: 1));
        final freeStart = bookedStart.add(const Duration(days: 2));
        final freeEnd = freeStart.add(const Duration(days: 2));

        expect(provider.setDateRange(bookedStart, bookedEnd), isNull);
        provider.markDatesAsBooked(
          DateTime(bookedStart.year, bookedStart.month, bookedStart.day, 14, 0),
          DateTime(bookedEnd.year, bookedEnd.month, bookedEnd.day, 12, 0),
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<BookingProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.light,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              supportedLocales: const [Locale('vi', 'VN'), Locale('en', 'US')],
              locale: const Locale('vi', 'VN'),
              home: Builder(
                builder: (context) => Scaffold(
                  body: SingleChildScrollView(
                    child: RoomBookingSection(room: room),
                  ),
                  bottomNavigationBar: Consumer<BookingProvider>(
                    builder: (_, bp, _) => RoomBookingBar(
                      formattedPrice: '500.000 VNĐ',
                      totalNights: bp.totalNights,
                      formattedTotalPrice: '500.000 VNĐ',
                      hasScheduleError: bp.hasCurrentScheduleIssue,
                      onBookPressed: () {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Chọn lại ngày'), findsOneWidget);

        await tester.tap(find.text('Nhận phòng'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Chọn ngày nhận và trả phòng'), findsOneWidget);

        String calKey(DateTime d) =>
            'booking_cal_${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

        if (freeStart.month != now.month || freeStart.year != now.year) {
          await tester.tap(find.byTooltip('Tháng sau'));
          await tester.pumpAndSettle();
        }

        final startFinder = find.byKey(ValueKey(calKey(freeStart)));
        final endFinder = find.byKey(ValueKey(calKey(freeEnd)));
        await tester.scrollUntilVisible(
          startFinder,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(startFinder);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          endFinder,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(endFinder);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('booking_cal_confirm_btn')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(provider.checkIn!.year, freeStart.year);
        expect(provider.checkIn!.month, freeStart.month);
        expect(provider.checkIn!.day, freeStart.day);
        expect(provider.checkOut!.year, freeEnd.year);
        expect(provider.checkOut!.month, freeEnd.month);
        expect(provider.checkOut!.day, freeEnd.day);
        expect(provider.errorMessage, isNull);
        expect(provider.hasCurrentScheduleIssue, isFalse);
        expect(find.text('Tiếp tục đặt'), findsOneWidget);
      },
    );
  });

  group('Phase 2: 7 statuses, surcharges & contact snapshot', () {
    test(
      'BookingDraft computes child (6-11) and pet surcharges and serializes contact info',
      () {
        final draft =
            BookingDraft(
              roomId: 9,
              roomName: 'Villa Đà Lạt',
              checkIn: DateTime(2026, 12, 20, 14, 0),
              checkOut: DateTime(2026, 12, 22, 12, 0),
              guestCount: 5,
              adultsCount: 2,
              childrenCount: 3,
              childrenAges: const [4, 7, 13],
              petsCount: 1,
              petsAllowed: true,
              maxPets: 2,
              nightlyPrice: 1000000,
              childSurchargePerNight: 150000,
              petSurchargePerNight: 200000,
            ).copyWithContact(
              guestName: 'Nguyễn Văn A',
              guestPhone: '0909123456',
              guestEmail: 'a@stayly.vn',
              specialRequest: 'Nhận phòng sớm',
            );

        expect(draft.totalNights, 2);
        expect(draft.chargeableChildrenCount, 1);
        expect(draft.roomSubtotal, 2000000);
        expect(draft.childSurchargeTotal, 300000);
        expect(draft.petSurchargeTotal, 400000);
        expect(draft.estimatedTotal, 2700000);

        final payload = draft.toJson();
        expect(payload['ten_nguoi_dat'], 'Nguyễn Văn A');
        expect(payload['sdt_nguoi_dat'], '0909123456');
        expect(payload['email_nguoi_dat'], 'a@stayly.vn');
        expect(payload['yeu_cau_dac_biet'], 'Nhận phòng sớm');
      },
    );

    test(
      'BookingModel displays all 7 lifecycle statuses and host-contact cancel notice flag',
      () {
        BookingModel makeWithStatus(
          String status, {
          List<Map<String, dynamic>> payments = const [],
        }) {
          return BookingModel.fromJson({
            'id': 200,
            'ma_phong': 5,
            'ma_nguoi_dat': 7,
            'ngay_den': '2026-12-20T14:00:00.000Z',
            'ngay_di': '2026-12-22T12:00:00.000Z',
            'so_luong_khach': 2,
            'tien_phong': 2000000,
            'phu_thu_tre_em': 300000,
            'phu_thu_thu_cung': 400000,
            'tong_tien': 2700000,
            'trang_thai': status,
            'ThanhToan': payments,
          });
        }

        final checkedIn = makeWithStatus('checked_in');
        expect(checkedIn.isCheckedIn, isTrue);
        expect(checkedIn.displayStatusText, 'Đang lưu trú');
        expect(checkedIn.requiresHostContactForCancel, isTrue);
        expect(checkedIn.roomSubtotalAmount, 2000000);
        expect(checkedIn.phuThuTreEm, 300000);
        expect(checkedIn.phuThuThuCung, 400000);

        final expired = makeWithStatus('expired');
        expect(expired.isExpired, isTrue);
        expect(expired.isPaymentHoldExpired, isTrue);
        expect(expired.displayStatusText, 'Hết hạn');
        expect(expired.requiresHostContactForCancel, isFalse);

        final noShow = makeWithStatus('no_show');
        expect(noShow.isNoShow, isTrue);
        expect(noShow.displayStatusText, 'Không đến');
        expect(noShow.requiresHostContactForCancel, isFalse);

        final completed = makeWithStatus('completed');
        expect(completed.isCompleted, isTrue);
        expect(completed.displayStatusText, 'Hoàn thành');

        final unpaidPending = makeWithStatus('pending');
        expect(unpaidPending.requiresHostContactForCancel, isFalse);
      },
    );
  });
}
