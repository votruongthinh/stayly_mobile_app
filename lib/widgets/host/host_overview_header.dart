import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/host/host_analytics_model.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:app_stayly/widgets/host/host_stat_card.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class HostOverviewHeader extends StatelessWidget {
  const HostOverviewHeader({
    super.key,
    required this.name,
    this.avatarUrl,
    this.onAvatarTap,
    this.nowOverride,
  });

  final String name;
  final String? avatarUrl;
  final VoidCallback? onAvatarTap;

  final DateTime? nowOverride;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _HeaderAvatar(avatarUrl: avatarUrl, onTap: onAvatarTap),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formatViHeaderDate(nowOverride ?? DateTime.now()),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: HostColors.inkSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Xin chào, $name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: HostColors.inkPrimary,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class HostOverviewKpiStrip extends StatelessWidget {
  const HostOverviewKpiStrip({
    super.key,
    required this.analytics,
    required this.totalRooms,
    required this.approvedRooms,
    required this.onRevenueTap,
    required this.onBookingsTap,
    required this.onRoomsTap,
  });

  final HostAnalyticsModel analytics;
  final int totalRooms;
  final int approvedRooms;
  final VoidCallback onRevenueTap;
  final VoidCallback onBookingsTap;
  final VoidCallback onRoomsTap;

  static const double _cardWidth = 172;

  double? get _monthOverMonthGrowth {
    final months = analytics.revenueByMonth;
    if (months.length < 2) return null;
    final previous = months[months.length - 2].amount;
    if (previous <= 0) return null;
    return ((months.last.amount - previous) / previous) * 100;
  }

  @override
  Widget build(BuildContext context) {
    final summary = analytics.summary;
    final growth = _monthOverMonthGrowth;
    final growthText = growth == null
        ? 'Chưa có kỳ trước để so sánh'
        : '${growth >= 0 ? '▲' : '▼'} ${growth.abs().toStringAsFixed(0)}% so với tháng trước';

    final cards = [
      HostStatCard(
        label: 'Doanh thu tháng này',
        value: formatVnd(summary.revenueThisMonth),
        icon: Icons.payments_outlined,
        accentColor: HostColors.success,
        tintColor: HostColors.successTint,
        subtitle: growthText,
        onTap: onRevenueTap,
      ),
      HostStatCard(
        label: 'Đơn đang hiệu lực',
        value: summary.activeBookings.toString(),
        icon: Icons.event_available_outlined,
        accentColor: HostColors.inkPrimary,
        tintColor: HostColors.neutralTint,
        subtitle: 'Trên tổng ${summary.totalBookings} đơn',
        onTap: onBookingsTap,
      ),
      HostStatCard(
        label: 'Phòng đang mở',
        value: '$approvedRooms/$totalRooms',
        icon: Icons.home_work_outlined,
        subtitle: 'Đã được duyệt',
        onTap: onRoomsTap,
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              SizedBox(width: _cardWidth, child: cards[i]),
              if (i < cards.length - 1) const SizedBox(width: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeaderAvatar extends StatelessWidget {
  const _HeaderAvatar({this.avatarUrl, this.onTap});

  final String? avatarUrl;
  final VoidCallback? onTap;

  bool _isValidHttpUrl(String? raw) {
    if (raw == null) return false;
    final uri = Uri.tryParse(raw.trim());
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = avatarUrl?.trim();
    final avatar = _isValidHttpUrl(trimmed)
        ? ClipOval(
            child: CachedNetworkImage(
              imageUrl: trimmed!,
              memCacheWidth: networkImageCacheWidth(context, 48),
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              placeholder: (_, _) => _fallbackAvatar(),
              errorWidget: (_, _, _) => _fallbackAvatar(),
            ),
          )
        : _fallbackAvatar();

    if (onTap == null) return avatar;

    return Semantics(
      button: true,
      label: 'Mở hồ sơ chủ nhà',
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: avatar,
        ),
      ),
    );
  }

  Widget _fallbackAvatar() {
    return Container(
      width: 48,
      height: 48,
      decoration: const BoxDecoration(
        color: HostColors.brandTint,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.person_rounded,
        size: 26,
        color: HostColors.brand,
      ),
    );
  }
}
