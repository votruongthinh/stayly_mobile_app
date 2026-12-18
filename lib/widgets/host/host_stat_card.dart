import 'package:app_stayly/widgets/common/stayly_stat_card.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';

class HostStatCard extends StaylyStatCard {
  const HostStatCard({
    super.key,
    required super.label,
    required super.value,
    required super.icon,
    super.accentColor = HostColors.brand,
    super.tintColor = HostColors.brandTint,
    super.subtitle,
    super.onTap,
  });
}
