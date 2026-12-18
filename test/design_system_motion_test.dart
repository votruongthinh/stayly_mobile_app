import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/widgets/common/stayly_skeleton.dart';
import 'package:app_stayly/widgets/common/stayly_sticky_action_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: Scaffold(body: child),
  ),
);

void main() {
  group('AppMotion', () {
    testWidgets('trả về thời lượng gốc khi không giảm chuyển động', (
      tester,
    ) async {
      late Duration value;
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) {
              value = AppMotion.of(context, AppMotion.normal);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(value, AppMotion.normal);
    });

    testWidgets('trả về Duration.zero khi bật giảm chuyển động', (
      tester,
    ) async {
      late Duration value;
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) {
              value = AppMotion.of(context, AppMotion.slow);
              return const SizedBox();
            },
          ),
          disableAnimations: true,
        ),
      );
      expect(value, Duration.zero);
    });
  });

  group('StaylySkeleton', () {
    testWidgets('giảm chuyển động: không chạy animation lặp', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const StaylySkeletonBox(width: 80, height: 20),
          disableAnimations: true,
        ),
      );
      // Không có ticker lặp → pumpAndSettle kết thúc thay vì timeout.
      await tester.pumpAndSettle();
      expect(find.byType(StaylySkeletonBox), findsOneWidget);
    });

    testWidgets('bình thường: skeleton có nhịp lặp', (tester) async {
      await tester.pumpWidget(
        _wrap(const StaylySkeletonBox(width: 80, height: 20)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.binding.hasScheduledFrame, isTrue);
    });
  });

  group('StaylyStickyActionBar', () {
    testWidgets('bọc nội dung trong SafeArea đáy, không tràn ở 320px', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(960, 1800);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrap(
          StaylyStickyActionBar(
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {},
                    child: const Text('Hủy đơn'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    onPressed: () {},
                    child: const Text('Xác nhận'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byType(StaylyStickyActionBar),
          matching: find.byType(SafeArea),
        ),
        findsOneWidget,
      );
      expect(find.text('Xác nhận'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
