import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<ScaffoldMessengerState> _pumpMessenger(
  WidgetTester tester, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox())));
  return tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger));
}

void main() {
  const expectations = {
    StaylySnackBarType.success: (
      Icons.check_circle_rounded,
      AppColors.success,
      Duration(seconds: 3),
    ),
    StaylySnackBarType.error: (
      Icons.error_rounded,
      AppColors.error,
      Duration(seconds: 5),
    ),
    StaylySnackBarType.warning: (
      Icons.warning_amber_rounded,
      AppColors.warning,
      Duration(seconds: 5),
    ),
    StaylySnackBarType.info: (
      Icons.info_outline_rounded,
      Colors.white,
      Duration(seconds: 3),
    ),
  };

  for (final MapEntry(key: type, value: expected) in expectations.entries) {
    testWidgets('$type hiện icon, màu icon và thời gian mặc định đúng', (
      tester,
    ) async {
      final messenger = await _pumpMessenger(tester);
      messenger.showStaylySnackBar('Thông báo thử', type: type);
      await tester.pump();

      final (icon, color, duration) = expected;
      expect(tester.widget<Icon>(find.byIcon(icon)).color, color);
      expect(find.text('Thông báo thử'), findsOneWidget);
      final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(snackBar.duration, duration);
      expect(snackBar.behavior, SnackBarBehavior.floating);
      expect(snackBar.width, isNull);
    });
  }

  testWidgets('Gọi liên tiếp chỉ giữ SnackBar mới nhất, không xếp hàng', (
    tester,
  ) async {
    final messenger = await _pumpMessenger(tester);
    messenger.showStaylySnackBar('Thông báo A');
    await tester.pump();
    messenger.showStaylySnackBar('Thông báo B');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Thông báo A'), findsNothing);
    expect(find.text('Thông báo B'), findsOneWidget);
  });

  testWidgets('Màn rộng giới hạn bề rộng 560 và nhận duration tùy chỉnh', (
    tester,
  ) async {
    final messenger = await _pumpMessenger(tester, size: const Size(900, 1024));
    messenger.showStaylySnackBar(
      'Đã sao chép',
      duration: const Duration(seconds: 2),
    );
    await tester.pump();

    final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snackBar.width, 560);
    expect(snackBar.duration, const Duration(seconds: 2));
  });
}
