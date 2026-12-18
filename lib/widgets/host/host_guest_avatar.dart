import 'package:app_stayly/widgets/common/stayly_avatar.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:flutter/material.dart';

class HostGuestAvatar extends StatelessWidget {
  const HostGuestAvatar({
    super.key,
    required this.name,
    this.avatarUrl,
    this.size = 38,
  });

  final String name;
  final String? avatarUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    return StaylyAvatar(
      name: name,
      avatarUrl: avatarUrl,
      size: size,
      backgroundColor: HostColors.brandTint,
      foregroundColor: HostColors.brand,
      semanticLabel: name.trim().isEmpty ? null : 'Ảnh đại diện $name',
    );
  }
}
