import 'dart:math' as math;

import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/widgets/common/stayly_logo.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _pageDuration = Duration(milliseconds: 360);

  final _controller = PageController();
  int _page = 0;
  final _items = const [
    _IntroData(
      'Kỳ nghỉ tuyệt vời bắt đầu từ đây',
      'Khám phá nơi lưu trú phù hợp cho mọi chuyến đi, từ căn hộ ấm cúng đến resort trong mơ.',
      _Artwork.hotel,
    ),
    _IntroData(
      'Chọn nơi ở theo cách của bạn',
      'Lọc nhanh theo ngân sách, tiện nghi và khu vực yêu thích để tìm chỗ nghỉ vừa ý trong vài giây.',
      _Artwork.search,
    ),
    _IntroData(
      'Đặt phòng an tâm, tận hưởng trọn vẹn',
      'Thông tin minh bạch, thanh toán bảo mật và hỗ trợ mọi lúc bạn cần.',
      _Artwork.booking,
    ),
  ];

  bool get _isLastPage => _page == _items.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    await context.read<AuthProvider>().completeOnboarding();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showStaylySnackBar('Chào mừng bạn đến với Stayly!');
    context.go('/splash');
  }

  Future<void> _continue() async {
    if (_page < _items.length - 1) {
      _controller.nextPage(duration: _pageDuration, curve: AppMotion.curve);
    } else {
      await _finishOnboarding();
    }
  }

  void _previous() {
    if (_page > 0) {
      _controller.previousPage(duration: _pageDuration, curve: AppMotion.curve);
    }
  }

  void _goToPage(int page) {
    _controller.animateToPage(
      page,
      duration: _pageDuration,
      curve: AppMotion.curve,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _OnboardingHeader(onSkip: _isLastPage ? null : _finishOnboarding),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _items.length,
                onPageChanged: (value) => setState(() => _page = value),
                itemBuilder: (_, index) => _IntroPage(
                  data: _items[index],
                  active: index == _page,
                  index: index,
                  pageController: _controller,
                ),
              ),
            ),
            _OnboardingControls(
              page: _page,
              pageCount: _items.length,
              onPrevious: _page > 0 ? _previous : null,
              onNext: _continue,
              onDotTap: _goToPage,
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingHeader extends StatelessWidget {
  const _OnboardingHeader({required this.onSkip});

  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.xs,
      AppSpacing.xs,
      AppSpacing.xs,
    ),
    child: Row(
      children: [
        const StaylyLogo(
          size: 36,
          borderRadius: AppRadius.md,
          showShadow: false,
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          'Stayly',
          style: AppTypography.heading3.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        TextButton(
          onPressed: onSkip,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
            minimumSize: const Size(
              AppSizes.minTouchTarget,
              AppSizes.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          ),
          child: const Text(
            'Bỏ qua',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _OnboardingControls extends StatelessWidget {
  const _OnboardingControls({
    required this.page,
    required this.pageCount,
    required this.onPrevious,
    required this.onNext,
    required this.onDotTap,
  });

  final int page;
  final int pageCount;
  final VoidCallback? onPrevious;
  final VoidCallback onNext;
  final ValueChanged<int> onDotTap;

  @override
  Widget build(BuildContext context) {
    final isLastPage = page == pageCount - 1;
    final duration = AppMotion.of(context, const Duration(milliseconds: 240));

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onPrevious,
            tooltip: 'Quay lại bước trước',
            icon: const Icon(Icons.arrow_back_rounded),
            style: IconButton.styleFrom(
              fixedSize: const Size.square(52),
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.textSecondary,
              disabledBackgroundColor: AppColors.surface,
              disabledForegroundColor: AppColors.border,
              side: const BorderSide(color: AppColors.border),
            ),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < pageCount; i++)
                  Semantics(
                    button: true,
                    selected: i == page,
                    label: 'Xem bước ${i + 1}',
                    child: InkWell(
                      onTap: () => onDotTap(i),
                      borderRadius: AppRadius.pillAll,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xxs,
                          vertical: AppSpacing.md,
                        ),
                        child: AnimatedContainer(
                          duration: duration,
                          curve: AppMotion.curve,
                          width: i == page ? 28 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == page
                                ? AppColors.primary
                                : AppColors.border,
                            borderRadius: AppRadius.pillAll,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          AnimatedContainer(
            duration: duration,
            curve: AppMotion.curve,
            width: isLastPage ? 148 : 56,
            height: 56,
            child: Tooltip(
              message: isLastPage ? 'Bắt đầu' : 'Tiếp tục',
              child: ElevatedButton(
                onPressed: onNext,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  // Padding nhỏ để nội dung "Bắt đầu" vừa cả lúc nút còn 56px
                  // và đang giãn ra.
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  shape: const StadiumBorder(),
                ),
                child: isLastPage
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              'Bắt đầu',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          SizedBox(width: AppSpacing.xs),
                          Icon(Icons.arrow_forward_rounded, size: 20),
                        ],
                      )
                    : const Icon(Icons.arrow_forward_rounded),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IntroPage extends StatelessWidget {
  const _IntroPage({
    required this.data,
    required this.active,
    required this.index,
    required this.pageController,
  });
  final _IntroData data;
  final bool active;
  final int index;
  final PageController pageController;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final fadeDuration = AppMotion.of(context, AppMotion.slow);

    return AnimatedBuilder(
      animation: pageController,
      builder: (context, child) {
        final page = pageController.hasClients
            ? (pageController.page ?? index.toDouble())
            : index.toDouble();
        final distance = (page - index).clamp(-1.0, 1.0).toDouble();
        final visibility = (1 - distance.abs()).clamp(0.0, 1.0).toDouble();

        return Transform.translate(
          offset: Offset(-distance * 42, 0),
          child: Opacity(opacity: .35 + visibility * .65, child: child),
        );
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Hero co theo cả chiều rộng lẫn chiều cao, nhưng không nhỏ hơn
          // mức đủ chứa thẻ minh họa; phần dư sẽ cuộn.
          final heroHeight = math
              .min(constraints.maxWidth * 0.88, constraints.maxHeight * 0.64)
              .clamp(300.0, 380.0);
          final titleSize = constraints.maxWidth < 380 ? 22.0 : 24.0;

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Column(
              children: [
                AnimatedScale(
                  duration: fadeDuration,
                  curve: AppMotion.curve,
                  scale: active ? 1 : .96,
                  child: _HeroArtwork(
                    type: data.artwork,
                    minHeight: heroHeight,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AnimatedSlide(
                  duration: fadeDuration,
                  curve: AppMotion.curve,
                  offset: active ? Offset.zero : const Offset(0, .12),
                  child: AnimatedOpacity(
                    duration: fadeDuration,
                    opacity: active ? 1 : 0,
                    child: Text(
                      data.title,
                      textAlign: TextAlign.center,
                      style: textTheme.headlineSmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontSize: titleSize,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                AnimatedOpacity(
                  duration: fadeDuration,
                  opacity: active ? 1 : 0,
                  child: Text(
                    data.description,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyLarge?.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HeroArtwork extends StatelessWidget {
  const _HeroArtwork({required this.type, required this.minHeight});
  final _Artwork type;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final (bubbleIcon, badgeIcon, badgeLabel, card) = switch (type) {
      _Artwork.hotel => (
        Icons.location_on_rounded,
        Icons.star_rounded,
        '4.9',
        const _HotelCard(),
      ),
      _Artwork.search => (
        Icons.tune_rounded,
        Icons.favorite_border_rounded,
        'Đã lưu 12 nơi',
        const _SearchCard(),
      ),
      _Artwork.booking => (
        Icons.location_on_rounded,
        Icons.flight_takeoff_rounded,
        'Hẹn gặp!',
        const _BookingCard(),
      ),
    };

    // Column không bị chặn chiều cao nên tự cao theo nội dung, tối thiểu
    // minHeight; spaceBetween đẩy thẻ xuống đáy như ảnh thiết kế.
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.primaryTint,
          borderRadius: BorderRadius.all(Radius.circular(24)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  _IconBubble(icon: bubbleIcon),
                  const Spacer(),
                  _HeroBadge(icon: badgeIcon, label: badgeLabel),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: card,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HotelCard extends StatelessWidget {
  const _HotelCard();

  @override
  Widget build(BuildContext context) => _CardShell(
    child: SizedBox(
      height: 146,
      child: Row(
        children: [
          const Expanded(
            flex: 11,
            child: _SkyPicture(
              borderRadius: AppRadius.mdAll,
              child: Stack(
                children: [
                  Positioned(
                    bottom: 0,
                    left: 17,
                    right: 17,
                    child: _Building(),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Icon(
                      Icons.wb_sunny_rounded,
                      color: Color(0xffffe29a),
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const _Line(50, 9),
                const SizedBox(height: 10),
                const _Line(70, 7, true),
                const SizedBox(height: 7),
                const _Line(53, 7, true),
                const SizedBox(height: AppSpacing.md),
                _Pill(
                  '4.9 ★',
                  foreground: AppColors.warning,
                  background: AppColors.warningTint,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _SearchCard extends StatelessWidget {
  const _SearchCard();

  static const _hotelImagePath = 'assets/images/onboarding_glory_hotel.jpg';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.search_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Cần Thơ · 06/12 – 07/12',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              ClipRRect(
                borderRadius: AppRadius.smAll,
                child: Image.asset(
                  _hotelImagePath,
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  cacheWidth: 168,
                  excludeFromSemantics: true,
                  // Thiếu file ảnh thì vẫn hiện hình minh họa thay vì lỗi.
                  errorBuilder: (_, _, _) => const _SkyPicture(
                    width: 56,
                    height: 56,
                    borderRadius: AppRadius.smAll,
                    child: Center(
                      child: Icon(
                        Icons.apartment_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Glory Hotel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      '1.000.000 VNĐ / đêm',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              _Pill(
                'Gần biển',
                foreground: AppColors.primary,
                background: AppColors.primaryTint,
              ),
              _Pill(
                '4.9 ★',
                foreground: AppColors.textSecondary,
                background: AppColors.surfaceSubtle,
              ),
              _Pill(
                'Miễn phí hủy',
                foreground: AppColors.success,
                background: AppColors.successTint,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard();

  @override
  Widget build(BuildContext context) => const _CardShell(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.verified_rounded, color: AppColors.success),
            SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                'Đặt phòng thành công',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
          ],
        ),
        SizedBox(height: AppSpacing.md),
        _Line(125, 8),
        SizedBox(height: 9),
        _Line(96, 7, true),
        SizedBox(height: AppSpacing.md),
        _Pill(
          'Đã xác nhận',
          foreground: AppColors.success,
          background: AppColors.successTint,
        ),
      ],
    ),
  );
}

class _CardShell extends StatelessWidget {
  const _CardShell({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: AppRadius.lgAll,
      border: Border.all(color: AppColors.border),
      boxShadow: AppShadows.card,
    ),
    child: child,
  );
}

class _SkyPicture extends StatelessWidget {
  const _SkyPicture({
    required this.borderRadius,
    required this.child,
    this.width,
    this.height,
  });
  final BorderRadius borderRadius;
  final Widget child;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: borderRadius,
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xff8cd1d9), Color(0xff2d6986)],
      ),
    ),
    child: child,
  );
}

class _Building extends StatelessWidget {
  const _Building();
  @override
  Widget build(BuildContext context) => Container(
    height: 99,
    decoration: const BoxDecoration(
      color: Color(0xfffff6dc),
      borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
    ),
    child: Column(
      children: [
        const SizedBox(height: 13),
        const _Windows(),
        const SizedBox(height: 10),
        const _Windows(),
        const Spacer(),
        Container(
          width: 26,
          height: 29,
          decoration: const BoxDecoration(
            color: Color(0xff355a66),
            borderRadius: BorderRadius.vertical(top: Radius.circular(7)),
          ),
        ),
      ],
    ),
  );
}

class _Windows extends StatelessWidget {
  const _Windows();
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: List.generate(
      3,
      (_) => Container(
        width: 14,
        height: 10,
        decoration: BoxDecoration(
          color: const Color(0xff76b6c0),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    ),
  );
}

class _IconBubble extends StatelessWidget {
  const _IconBubble({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: const BoxDecoration(
      color: AppColors.surface,
      borderRadius: AppRadius.mdAll,
      boxShadow: AppShadows.card,
    ),
    child: Icon(icon, color: AppColors.primary, size: 22),
  );
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.sm,
      vertical: AppSpacing.xs,
    ),
    decoration: const BoxDecoration(
      color: AppColors.primary,
      borderRadius: AppRadius.pillAll,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Colors.white),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ],
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, {required this.foreground, required this.background});
  final String label;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: 10,
      vertical: AppSpacing.xxs,
    ),
    decoration: BoxDecoration(
      color: background,
      borderRadius: AppRadius.pillAll,
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: foreground,
      ),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line(this.width, this.height, [this.faded = false]);
  final double width, height;
  final bool faded;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: faded ? AppColors.border : AppColors.textPrimary,
      borderRadius: AppRadius.pillAll,
    ),
  );
}

class _IntroData {
  const _IntroData(this.title, this.description, this.artwork);
  final String title, description;
  final _Artwork artwork;
}

enum _Artwork { hotel, search, booking }
