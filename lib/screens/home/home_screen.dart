import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/auth/user_model.dart';
import 'package:app_stayly/models/location/location_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/models/vip/vip_model.dart';
import 'package:app_stayly/models/voucher/voucher_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/favorite/favorite_provider.dart';
import 'package:app_stayly/providers/location/location_provider.dart';
import 'package:app_stayly/providers/notification/notification_provider.dart';
import 'package:app_stayly/providers/room/room_provider.dart';
import 'package:app_stayly/providers/vip/vip_provider.dart';
import 'package:app_stayly/providers/voucher/voucher_provider.dart';
import 'package:app_stayly/screens/location/location_search_screen.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/home/home_category_strip.dart';
import 'package:app_stayly/widgets/home/home_featured_locations.dart';
import 'package:app_stayly/widgets/home/home_header.dart';
import 'package:app_stayly/widgets/home/home_loading_skeleton.dart';
import 'package:app_stayly/widgets/home/home_recommended_carousel.dart';
import 'package:app_stayly/widgets/home/home_search_bar.dart';
import 'package:app_stayly/widgets/home/home_vip_voucher_sections.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const double _backToTopOffsetThreshold = 340.0;
  static const int _featuredHomeLimit = 6;

  late final ScrollController _scrollController;
  bool _showBackToTop = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadInitialHomeData();
    });
  }

  void _loadInitialHomeData() {
    final authProvider = Provider.of<AuthProvider?>(context, listen: false);
    final isGuestAuthenticated =
        authProvider?.isAuthenticated == true &&
        (authProvider?.user?.isUser ?? false);

    final roomProvider = Provider.of<RoomProvider?>(context, listen: false);
    roomProvider?.fetchFeaturedHomeRooms(limit: _featuredHomeLimit);
    roomProvider?.fetchBusinessTypes();
    Provider.of<LocationProvider?>(context, listen: false)?.fetchLocations();
    Provider.of<VipProvider?>(
      context,
      listen: false,
    )?.loadHomeVipShowcase(isGuestAuthenticated: isGuestAuthenticated);
    Provider.of<VoucherProvider?>(context, listen: false)?.loadGuestVouchers();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients || !mounted) return;
    final shouldShow = _scrollController.offset >= _backToTopOffsetThreshold;
    if (shouldShow != _showBackToTop) {
      setState(() => _showBackToTop = shouldShow);
    }
  }

  void _scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  String _greetingByHour() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Chào buổi sáng';
    if (hour < 18) return 'Chào buổi chiều';
    return 'Chào buổi tối';
  }

  Future<void> _openLocationSearch(BuildContext context) async {
    final base =
        Provider.of<RoomProvider?>(context, listen: false)?.activeSearchQuery ??
        const RoomSearchQuery();
    final locations =
        Provider.of<LocationProvider?>(context, listen: false)?.locations ??
        const <LocationModel>[];
    final current = base.viTriId == null
        ? null
        : locations.where((l) => l.id == base.viTriId).firstOrNull;

    final result = await context.push<LocationSearchResult>(
      '/home/location-search',
      extra: base.isUnfiltered
          ? null
          : LocationSearchResult.fromQuery(base, location: current),
    );
    if (result == null || !context.mounted) return;
    context.push('/home/search-results', extra: result.mergeInto(base));
  }

  void _openCategory(BuildContext context, int? categoryId) {
    if (categoryId == null) return;
    context.push(
      '/home/search-results',
      extra: RoomSearchQuery(loaiHinhId: categoryId),
    );
  }

  void _openLocation(BuildContext context, LocationModel location) {
    context.push(
      '/home/search-results',
      extra: RoomSearchQuery(
        viTriId: location.id,
        locationLabel: location.tenHienThi,
      ),
    );
  }

  String _categoryLabelForRoom(RoomModel room) {
    return formatAccommodationTypeLabel(
      rawName: room.tenLoaiHinh,
      categoryId: room.loaiHinhId,
    );
  }

  void _openRoomDetail(BuildContext context, RoomModel room) {
    context.push('/home/room/${room.id}', extra: room);
  }

  void _openVipDetail(BuildContext context) {
    context.push('/home/vip');
  }

  void _openVoucherHub(BuildContext context) {
    context.go('/home/vouchers');
  }

  Future<void> _handleClaimVoucher(
    BuildContext context,
    VoucherModel voucher,
  ) async {
    final voucherProvider = Provider.of<VoucherProvider?>(
      context,
      listen: false,
    );
    if (voucherProvider == null) return;
    final res = await voucherProvider.claimVoucher(voucherId: voucher.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showStaylySnackBar(
      res.message,
      type: res.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  Future<void> _refreshAll(BuildContext context) async {
    final authProvider = Provider.of<AuthProvider?>(context, listen: false);
    final isGuestAuthenticated =
        authProvider?.isAuthenticated == true &&
        (authProvider?.user?.isUser ?? false);

    final roomProvider = Provider.of<RoomProvider?>(context, listen: false);
    final locationProvider = Provider.of<LocationProvider?>(
      context,
      listen: false,
    );
    final favoriteProvider = Provider.of<FavoriteProvider?>(
      context,
      listen: false,
    );
    final vipProvider = Provider.of<VipProvider?>(context, listen: false);
    final voucherProvider = Provider.of<VoucherProvider?>(
      context,
      listen: false,
    );

    await Future.wait([
      if (roomProvider != null)
        roomProvider.fetchFeaturedHomeRooms(
          limit: _featuredHomeLimit,
          forceRefresh: true,
        ),
      if (roomProvider != null)
        roomProvider.fetchBusinessTypes(forceRefresh: true),
      if (locationProvider != null)
        locationProvider.fetchLocations(forceRefresh: true),
      if (favoriteProvider != null && favoriteProvider.canUseFavorite)
        favoriteProvider.loadFavorites(forceRefresh: true),
      if (vipProvider != null)
        vipProvider.loadHomeVipShowcase(
          isGuestAuthenticated: isGuestAuthenticated,
          forceRefresh: true,
        ),
      if (voucherProvider != null)
        voucherProvider.loadGuestVouchers(forceRefresh: true),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthProvider, UserModel?>((auth) => auth.user);
    final roomProvider = Provider.of<RoomProvider?>(context);
    final locationProvider = Provider.of<LocationProvider?>(context);
    final vipProvider = Provider.of<VipProvider?>(context);
    final voucherProvider = Provider.of<VoucherProvider?>(context);
    final unreadNotifications =
        Provider.of<NotificationProvider?>(context)?.unreadCount ?? 0;

    final featuredRooms =
        (roomProvider?.featuredHomeRooms ?? const <RoomModel>[])
            .where((room) => !room.isDeleted)
            .toList(growable: false);
    final isLoadingRooms = roomProvider?.isLoadingFeaturedHome ?? false;
    final roomsError = roomProvider?.featuredHomeError;

    final locations = locationProvider?.locations ?? const <LocationModel>[];
    final isLoadingLocations = locationProvider?.isLoading ?? false;
    final locationError = locationProvider?.errorMessage;

    final vipOverview = vipProvider?.myOverview;
    final vipTiers = vipProvider?.publicTiers ?? const <VipTierModel>[];
    final isLoadingVip =
        (vipProvider?.isLoadingMyVip ?? false) ||
        (vipProvider?.isLoadingPublicTiers ?? false);

    final publicVouchers =
        voucherProvider?.publicVouchers ?? const <VoucherModel>[];
    final walletAvailableCount =
        voucherProvider?.availableWalletVouchers.length ?? 0;
    final isLoadingVouchers = voucherProvider?.isLoadingGuest ?? false;
    final isMutatingVoucher = voucherProvider?.isMutating ?? false;

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: _BackToTopFab(
        visible: _showBackToTop,
        onPressed: _scrollToTop,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _refreshAll(context),
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: HomeHeader(
                    greeting: _greetingByHour(),
                    userName: (user?.name != null && user!.name.isNotEmpty)
                        ? user.name
                        : 'Khách Stayly',
                    avatarUrl: user?.avatar,
                    unreadNotifications: unreadNotifications,
                    onAvatarTap: () => context.go('/home/profile'),
                    onNotificationTap: () =>
                        context.push('/home/notifications'),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  child: HomeSearchBar(
                    onTap: () => _openLocationSearch(context),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        child: HomeSectionHeader(title: 'Danh Mục Lưu Trú'),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      HomeCategoryStrip(
                        selectedCategoryId: null,
                        businessTypes: roomProvider?.businessTypes,
                        showAllOption: false,
                        onSelect: (id) => _openCategory(context, id),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        child: HomeSectionHeader(title: 'Điểm nổi bật'),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: _buildLocationsSection(
                          context: context,
                          isLoading: isLoadingLocations,
                          errorMessage: locationError,
                          locations: locations,
                          locationProvider: locationProvider,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        child: HomeSectionHeader(title: 'Phòng được đề xuất'),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _buildRecommendedRoomsSection(
                        context: context,
                        isLoading: isLoadingRooms,
                        errorMessage: roomsError,
                        featuredRooms: featuredRooms,
                        roomProvider: roomProvider,
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xl),
                  child: HomeVipShowcaseSection(
                    overview: vipOverview,
                    tiers: vipTiers,
                    isLoading: isLoadingVip,
                    onOpenVipDetail: () => _openVipDetail(context),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.xl,
                    bottom: AppSpacing.xl + 44,
                  ),
                  child: HomeVoucherShowcaseSection(
                    vouchers: publicVouchers,
                    walletAvailableCount: walletAvailableCount,
                    isLoading: isLoadingVouchers,
                    isMutating: isMutatingVoucher,
                    onClaimVoucher: (voucher) =>
                        _handleClaimVoucher(context, voucher),
                    onOpenVoucherHub: () => _openVoucherHub(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLocationsSection({
    required BuildContext context,
    required bool isLoading,
    required String? errorMessage,
    required List<LocationModel> locations,
    required LocationProvider? locationProvider,
  }) {
    if (isLoading && locations.isEmpty) {
      return const HomeLocationsSkeleton(key: ValueKey('locations_skeleton'));
    }

    if (errorMessage != null && locations.isEmpty) {
      return Padding(
        key: const ValueKey('locations_error'),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: StaylyErrorView(
          title: 'Không thể tải điểm nổi bật',
          message: errorMessage,
          onRetry: () => locationProvider?.fetchLocations(forceRefresh: true),
        ),
      );
    }

    if (locations.isEmpty) {
      return const Padding(
        key: ValueKey('locations_empty'),
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: StaylyEmptyView(
          icon: Icons.explore_outlined,
          title: 'Chưa có điểm nổi bật',
          description: 'Các điểm nổi bật sẽ sớm được cập nhật.',
        ),
      );
    }

    return SizedBox(
      key: const ValueKey('locations_list'),
      height: 172,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        scrollDirection: Axis.horizontal,
        itemCount: locations.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final location = locations[index];
          return HomeFeaturedLocationCard(
            location: location,
            isSelected: false,
            onTap: () => _openLocation(context, location),
          );
        },
      ),
    );
  }

  Widget _buildRecommendedRoomsSection({
    required BuildContext context,
    required bool isLoading,
    required String? errorMessage,
    required List<RoomModel> featuredRooms,
    required RoomProvider? roomProvider,
  }) {
    if (isLoading && featuredRooms.isEmpty) {
      return const HomeRecommendedCarouselSkeleton();
    }

    if (errorMessage != null && featuredRooms.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: StaylyErrorView(
          title: 'Không thể tải phòng được đề xuất',
          message: errorMessage,
          onRetry: () => roomProvider?.fetchFeaturedHomeRooms(
            limit: _featuredHomeLimit,
            forceRefresh: true,
          ),
        ),
      );
    }

    if (featuredRooms.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: StaylyEmptyView(
          icon: Icons.hotel_outlined,
          title: 'Chưa có phòng đề xuất',
          description: 'Các chỗ ở nổi bật sẽ hiển thị ngay khi được cập nhật.',
        ),
      );
    }

    return HomeRecommendedCarousel(
      rooms: featuredRooms,
      categoryLabelBuilder: _categoryLabelForRoom,
      onRoomTap: (room) => _openRoomDetail(context, room),
    );
  }
}

class _BackToTopFab extends StatelessWidget {
  const _BackToTopFab({required this.visible, required this.onPressed});

  final bool visible;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        child: AnimatedScale(
          scale: visible ? 1.0 : 0.75,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          child: Semantics(
            button: true,
            label: 'Về đầu trang',
            child: Tooltip(
              message: 'Về đầu trang',
              child: Material(
                color: AppColors.primary,
                shape: const CircleBorder(),
                elevation: 4,
                shadowColor: Colors.black.withValues(alpha: 0.22),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onPressed,
                  child: const SizedBox(
                    width: 46,
                    height: 46,
                    child: Icon(
                      Icons.arrow_upward_rounded,
                      color: AppColors.surface,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
