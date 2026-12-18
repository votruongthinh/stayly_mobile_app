import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/favorite/favorite_provider.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    super.key,
    required this.roomId,
    this.room,
    this.size = 20,
    this.showBackground = true,
    this.inactiveIconColor,
  });

  final int roomId;
  final RoomModel? room;
  final double size;
  final bool showBackground;
  final Color? inactiveIconColor;

  static const Color _activeRed = AppColors.primary;

  Future<void> _handlePressed(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final auth = context.read<AuthProvider>();

    if (!auth.isAuthenticated || auth.user == null) {
      messenger.showStaylySnackBar(
        'Vui lòng đăng nhập để lưu phòng yêu thích.',
      );
      return;
    }

    if (!auth.user!.isUser) {
      messenger.showStaylySnackBar(
        'Chỉ tài khoản khách lưu trú (USER) mới có thể lưu phòng yêu thích.',
      );
      return;
    }

    if (roomId <= 0) {
      messenger.showStaylySnackBar(
        'Phòng mẫu giao diện không hỗ trợ lưu vào danh sách yêu thích.',
      );
      return;
    }

    final favoriteProvider = Provider.of<FavoriteProvider?>(
      context,
      listen: false,
    );
    if (favoriteProvider == null) return;
    if (favoriteProvider.isPending(roomId)) return;

    final wasFavorite = favoriteProvider.isFavorite(roomId);
    final success = await favoriteProvider.toggleFavorite(roomId, room: room);

    if (!context.mounted) return;

    if (!success) {
      final errorMsg =
          favoriteProvider.actionErrorMessage ??
          (wasFavorite
              ? 'Không thể bỏ yêu thích phòng này.'
              : 'Không thể thêm phòng vào danh sách yêu thích.');
      messenger.showStaylySnackBar(errorMsg, type: StaylySnackBarType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final favoriteProvider = Provider.of<FavoriteProvider?>(context);
    final isFav = favoriteProvider?.isFavorite(roomId) ?? false;
    final isPending = favoriteProvider?.isPending(roomId) ?? false;

    final defaultInactiveColor =
        inactiveIconColor ??
        (showBackground ? AppColors.textPrimary : AppColors.textSecondary);

    final tooltipLabel = isFav
        ? 'Bỏ khỏi danh sách yêu thích'
        : 'Lưu vào danh sách yêu thích';

    final Widget iconWidget = isPending
        ? SizedBox(
            width: size * 0.85,
            height: size * 0.85,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: isFav ? _activeRed : defaultInactiveColor,
            ),
          )
        : AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: Icon(
              isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              key: ValueKey<bool>(isFav),
              size: size,
              color: isFav ? _activeRed : defaultInactiveColor,
            ),
          );

    if (!showBackground) {
      return Semantics(
        button: true,
        toggled: isFav,
        label: tooltipLabel,
        child: Tooltip(
          message: tooltipLabel,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: isPending ? null : () => _handlePressed(context),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: iconWidget,
              ),
            ),
          ),
        ),
      );
    }

    final double containerSize = size + 16;

    return Semantics(
      button: true,
      toggled: isFav,
      label: tooltipLabel,
      child: Tooltip(
        message: tooltipLabel,
        child: Material(
          color: AppColors.surface.withValues(alpha: 0.94),
          shape: const CircleBorder(),
          elevation: 1,
          shadowColor: Colors.black.withValues(alpha: 0.14),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: isPending ? null : () => _handlePressed(context),
            child: SizedBox(
              width: containerSize,
              height: containerSize,
              child: Center(child: iconWidget),
            ),
          ),
        ),
      ),
    );
  }
}
