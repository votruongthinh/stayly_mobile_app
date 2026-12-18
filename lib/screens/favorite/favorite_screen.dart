import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/models/favorite/favorite_model.dart';
import 'package:app_stayly/providers/favorite/favorite_provider.dart';
import 'package:app_stayly/providers/location/location_provider.dart';
import 'package:app_stayly/providers/room/room_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/favorite/favorite_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class FavoriteScreen extends StatefulWidget {
  const FavoriteScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<FavoriteScreen> createState() => _FavoriteScreenState();
}

class _FavoriteScreenState extends State<FavoriteScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final favoriteProvider = Provider.of<FavoriteProvider?>(
        context,
        listen: false,
      );
      final roomProvider = Provider.of<RoomProvider?>(context, listen: false);
      final locationProvider = Provider.of<LocationProvider?>(
        context,
        listen: false,
      );

      roomProvider?.fetchRooms();
      locationProvider?.fetchLocations();
      if (favoriteProvider != null && !favoriteProvider.hasLoaded) {
        favoriteProvider.loadFavorites();
      }
    });
  }

  void _handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  Future<void> _handleShare(
    BuildContext context,
    List<FavoriteModel> favorites,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    if (favorites.isEmpty) {
      messenger.showStaylySnackBar('Danh sách yêu thích hiện đang trống.');
      return;
    }

    final summaryLines = favorites
        .map((item) {
          final name = item.phong?.tenPhong ?? 'Phòng lưu trú';
          final place = item.phong?.diaDiemHienThi ?? 'Việt Nam';
          return '• $name ($place)';
        })
        .join('\n');

    await Clipboard.setData(
      ClipboardData(
        text: 'Danh sách phòng yêu thích trên Stayly:\n$summaryLines',
      ),
    );

    if (!context.mounted) return;
    messenger.showStaylySnackBar(
      'Đã sao chép danh sách phòng yêu thích để chia sẻ.',
      duration: const Duration(seconds: 2),
    );
  }

  void _openRoomDetail(BuildContext context, FavoriteModel favorite) {
    context.push('/home/room/${favorite.maPhong}', extra: favorite.phong);
  }

  @override
  Widget build(BuildContext context) {
    final favoriteProvider = Provider.of<FavoriteProvider?>(context);
    final favorites = favoriteProvider?.favorites ?? const <FavoriteModel>[];
    final isLoading = favoriteProvider?.isLoading ?? false;
    final errorMessage = favoriteProvider?.errorMessage;

    final body = RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        if (favoriteProvider != null) {
          await favoriteProvider.loadFavorites(forceRefresh: true);
        }
      },
      child: _buildContent(
        context: context,
        favorites: favorites,
        isLoading: isLoading,
        errorMessage: errorMessage,
        onRetry: () {
          favoriteProvider?.loadFavorites(forceRefresh: true);
        },
      ),
    );

    if (widget.embedded) {
      return ColoredBox(color: AppColors.surfaceSubtle, child: body);
    }

    return Scaffold(
      backgroundColor: AppColors.surfaceSubtle,
      appBar: StaylyAppBar(
        title: 'Yêu thích',
        centerTitle: true,
        leading: IconButton(
          tooltip: 'Quay lại',
          onPressed: () => _handleBack(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        actions: [
          IconButton(
            tooltip: 'Chia sẻ danh sách',
            onPressed: () => _handleShare(context, favorites),
            icon: const Icon(Icons.ios_share_rounded, size: 20),
          ),
        ],
      ),
      body: body,
    );
  }

  Widget _buildContent({
    required BuildContext context,
    required List<FavoriteModel> favorites,
    required bool isLoading,
    required String? errorMessage,
    required VoidCallback onRetry,
  }) {
    if (isLoading && favorites.isEmpty) {
      return const FavoriteSkeletonList();
    }

    if (errorMessage != null && favorites.isEmpty) {
      return FavoriteErrorState(message: errorMessage, onRetry: onRetry);
    }

    if (favorites.isEmpty) {
      return FavoriteEmptyState(onExplorePressed: () => context.go('/home'));
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      itemCount: favorites.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final item = favorites[index];
        return FavoriteCard(
          key: ValueKey<String>('fav_${item.maPhong}_${item.id}'),
          favorite: item,
          onTap: () => _openRoomDetail(context, item),
        );
      },
    );
  }
}
