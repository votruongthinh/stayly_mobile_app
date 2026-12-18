import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:flutter/material.dart';

class RoomAmenitiesSection extends StatelessWidget {
  const RoomAmenitiesSection({super.key, required this.room});

  final RoomModel room;

  List<_AmenityItem> _allAmenities() {
    return <_AmenityItem>[
      _AmenityItem(
        icon: Icons.wifi_rounded,
        label: 'Wi-Fi tốc độ cao',
        isAvailable: room.wifi == true,
      ),
      _AmenityItem(
        icon: Icons.ac_unit_rounded,
        label: 'Điều hòa nhiệt độ',
        isAvailable: room.dieuHoa == true,
      ),
      _AmenityItem(
        icon: Icons.tv_rounded,
        label: 'TV màn hình phẳng',
        isAvailable: room.tiVi == true,
      ),
      _AmenityItem(
        icon: Icons.kitchen_rounded,
        label: 'Bếp nấu ăn',
        isAvailable: room.bep == true,
      ),
      _AmenityItem(
        icon: Icons.local_laundry_service_rounded,
        label: 'Máy giặt',
        isAvailable: room.mayGiat == true,
      ),
      _AmenityItem(
        icon: Icons.iron_rounded,
        label: 'Bàn là / Bàn ủi',
        isAvailable: room.banLa == true,
      ),
      _AmenityItem(
        icon: Icons.local_parking_rounded,
        label: 'Chỗ đỗ xe trong khuôn viên',
        isAvailable: room.doXe == true,
      ),
      _AmenityItem(
        icon: Icons.pool_rounded,
        // Quyền sử dụng: căn hộ thường dùng chung hồ bơi tòa nhà, biệt thự thường có hồ bơi riêng.
        label: room.hoBoi != true
            ? 'Hồ bơi'
            : (room.hoBoiRieng ? 'Hồ bơi riêng' : 'Hồ bơi dùng chung'),
        isAvailable: room.hoBoi == true,
      ),
      _AmenityItem(
        icon: Icons.kitchen_outlined,
        label: 'Tủ lạnh',
        isAvailable: room.tuLanh,
      ),
      _AmenityItem(
        icon: Icons.soup_kitchen_outlined,
        label: 'Dụng cụ nấu ăn',
        isAvailable: room.dungCuNauAn,
      ),
      _AmenityItem(
        icon: Icons.outdoor_grill_outlined,
        label: 'Khu nướng BBQ',
        isAvailable: room.bbq,
      ),
      _AmenityItem(
        icon: Icons.child_care_outlined,
        label: 'Khu vui chơi trẻ em',
        isAvailable: room.khuVuiChoiTreEm,
      ),
      _AmenityItem(
        icon: Icons.crib_outlined,
        label: 'Nôi, ghế ăn trẻ em',
        isAvailable: room.tienIchTreEm,
      ),
      // Không gian chỉ có nghĩa với chỗ ở thuê nguyên căn; chỗ nghỉ theo hạng phòng không khai báo.
      if (!room.isHotel) ...[
        _AmenityItem(
          icon: Icons.weekend_outlined,
          label: 'Phòng khách',
          isAvailable: room.phongKhach,
        ),
        _AmenityItem(
          icon: Icons.dining_outlined,
          label: 'Phòng ăn',
          isAvailable: room.phongAn,
        ),
        _AmenityItem(
          icon: Icons.balcony_outlined,
          label: 'Ban công',
          isAvailable: room.banCong,
        ),
        _AmenityItem(
          icon: Icons.yard_outlined,
          label: 'Sân vườn',
          isAvailable: room.sanVuon,
        ),
      ],
    ];
  }

  void _showAllAmenitiesSheet(
    BuildContext context,
    List<_AmenityItem> allItems,
  ) {
    final available = allItems.where((item) => item.isAvailable).toList();
    final unavailable = allItems.where((item) => !item.isAvailable).toList();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          minChildSize: 0.45,
          maxChildSize: 0.9,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Tiện nghi nơi lưu trú cung cấp',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Đóng',
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      children: [
                        if (available.isNotEmpty) ...[
                          Text(
                            'Có sẵn (${available.length})',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...available.map(
                            (item) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                item.icon,
                                color: AppColors.primary,
                              ),
                              title: Text(
                                item.label,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (unavailable.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Không bao gồm (${unavailable.length})',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...unavailable.map(
                            (item) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                item.icon,
                                color: Colors.grey.shade400,
                              ),
                              title: Text(
                                item.label,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade500,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final allItems = _allAmenities();
    final activeList = allItems.where((item) => item.isAvailable).toList();
    final previewList = activeList.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Nơi này có những gì cho bạn',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade900,
          ),
        ),
        const SizedBox(height: 12),
        if (activeList.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Phòng hiện chưa cập nhật danh sách tiện nghi đi kèm.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
          )
        else ...[
          Column(
            children: previewList
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        Icon(item.icon, size: 22, color: Colors.grey.shade800),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade900,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => _showAllAmenitiesSheet(context, allItems),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.grey.shade900,
                side: BorderSide(color: Colors.grey.shade800),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Hiển thị tất cả ${activeList.length} tiện nghi',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _AmenityItem {
  const _AmenityItem({
    required this.icon,
    required this.label,
    required this.isAvailable,
  });

  final IconData icon;
  final String label;
  final bool isAvailable;
}
