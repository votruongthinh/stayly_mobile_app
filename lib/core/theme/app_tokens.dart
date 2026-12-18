import 'package:flutter/material.dart';

abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
}

abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));
}

abstract final class AppSizes {
  static const double minTouchTarget = 48;
  static const double buttonHeight = 48;
  static const double compactButtonHeight = 44;
  static const double inputHeight = 50;
  static const double avatarSm = 36;
  static const double avatarMd = 48;
  static const double avatarLg = 88;
}

abstract final class AppBreakpoints {
  static const double compactMax = 600;
  static const double mediumMax = 840;
  static const double maxContentWidth = 840;
  static const double maxFormWidth = 540;

  static bool isTablet(double width) => width >= compactMax;
  static bool isExpanded(double width) => width >= mediumMax;

  static int statColumns(double width) {
    if (width >= mediumMax) return 3;
    return 2;
  }

  static int listGridColumns(double width) {
    if (width >= mediumMax) return 3;
    if (width >= compactMax) return 2;
    return 1;
  }
}

abstract final class AppShadows {
  static const List<BoxShadow> card = <BoxShadow>[
    BoxShadow(color: Color(0x0A000000), blurRadius: 12, offset: Offset(0, 3)),
  ];

  static const List<BoxShadow> stickyBar = <BoxShadow>[
    BoxShadow(color: Color(0x12000000), blurRadius: 16, offset: Offset(0, -3)),
  ];
}

abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 350);
  static const Curve curve = Curves.easeOutCubic;

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration of(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;
}
