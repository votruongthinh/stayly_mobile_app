import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:flutter/material.dart';

class HostRoomStatusSection extends StatelessWidget {
  const HostRoomStatusSection({
    super.key,
    required this.totalRooms,
    required this.approvedCount,
    required this.pendingCount,
    required this.rejectedCount,
    this.onManageRoomsTap,
  });

  final int totalRooms;
  final int approvedCount;
  final int pendingCount;
  final int rejectedCount;

  final VoidCallback? onManageRoomsTap;

  @override
  Widget build(BuildContext context) {
    final total = totalRooms > 0
        ? totalRooms
        : approvedCount + pendingCount + rejectedCount;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HostColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HostColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Tình trạng phòng',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: HostColors.inkPrimary,
                  ),
                ),
              ),
              if (onManageRoomsTap != null)
                TextButton(
                  onPressed: onManageRoomsTap,
                  style: TextButton.styleFrom(
                    foregroundColor: HostColors.brand,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Quản lý phòng →',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (total == 0)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              decoration: BoxDecoration(
                color: HostColors.canvas,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.home_work_outlined,
                    size: 18,
                    color: HostColors.inkSecondary,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Bạn chưa có phòng nào được tạo.',
                      style: TextStyle(
                        fontSize: 13,
                        color: HostColors.inkSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            _SegmentedStatusBar(
              approvedCount: approvedCount,
              pendingCount: pendingCount,
              rejectedCount: rejectedCount,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _RoomStatusPill(
                    label: 'Đang hoạt động',
                    count: approvedCount,
                    color: HostColors.success,
                    tint: HostColors.successTint,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _RoomStatusPill(
                    label: 'Chờ duyệt',
                    count: pendingCount,
                    color: HostColors.warning,
                    tint: HostColors.warningTint,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _RoomStatusPill(
                    label: 'Bị từ chối',
                    count: rejectedCount,
                    color: HostColors.danger,
                    tint: HostColors.dangerTint,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SegmentedStatusBar extends StatelessWidget {
  const _SegmentedStatusBar({
    required this.approvedCount,
    required this.pendingCount,
    required this.rejectedCount,
  });

  final int approvedCount;
  final int pendingCount;
  final int rejectedCount;

  @override
  Widget build(BuildContext context) {
    final hasAny = approvedCount + pendingCount + rejectedCount > 0;
    if (!hasAny) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Container(height: 8, color: HostColors.neutralTint),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        height: 8,
        child: Row(
          children: [
            if (approvedCount > 0)
              Expanded(
                flex: approvedCount,
                child: Container(color: HostColors.success),
              ),
            if (pendingCount > 0)
              Expanded(
                flex: pendingCount,
                child: Container(color: HostColors.warning),
              ),
            if (rejectedCount > 0)
              Expanded(
                flex: rejectedCount,
                child: Container(color: HostColors.danger),
              ),
          ],
        ),
      ),
    );
  }
}

class _RoomStatusPill extends StatelessWidget {
  const _RoomStatusPill({
    required this.label,
    required this.count,
    required this.color,
    required this.tint,
  });

  final String label;
  final int count;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                count.toString(),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: HostColors.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
