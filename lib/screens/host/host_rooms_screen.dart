import 'package:app_stayly/providers/host/host_dashboard_provider.dart';
import 'package:app_stayly/providers/host/host_room_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_filter_chip.dart';
import 'package:app_stayly/widgets/common/stayly_pagination.dart';
import 'package:app_stayly/widgets/common/stayly_search_bar.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/host/host_room_card.dart';
import 'package:app_stayly/widgets/host/host_room_status_section.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class HostRoomsScreen extends StatefulWidget {
  const HostRoomsScreen({super.key});

  @override
  State<HostRoomsScreen> createState() => _HostRoomsScreenState();
}

class _HostRoomsScreenState extends State<HostRoomsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedStatus = 'all';

  static const _filters = [
    (key: 'all', label: 'Tất cả'),
    (key: 'approved', label: 'Đã duyệt'),
    (key: 'pending', label: 'Chờ duyệt'),
    (key: 'rejected', label: 'Từ chối'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadRooms();
      // Số liệu tình trạng phòng dùng chung với Tổng quan (không tải lại nếu đã có).
      Provider.of<HostDashboardProvider?>(context, listen: false)?.load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRooms({int page = 1}) async {
    final provider = Provider.of<HostRoomProvider?>(context, listen: false);
    if (provider == null) return;
    await provider.fetchRooms(
      page: page,
      pageSize: 20,
      tenPhong: _searchController.text,
      trangThai: _selectedStatus == 'all' ? null : _selectedStatus,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<HostRoomProvider?>(context);

    return Scaffold(
      backgroundColor: HostColors.canvas,
      appBar: StaylyAppBar(
        title: 'Phòng của tôi',
        automaticallyImplyLeading: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () => context.push('/host/rooms/create'),
              style: FilledButton.styleFrom(
                backgroundColor: HostColors.brand,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: const Size(0, 40),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text(
                'Thêm phòng',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
      body: provider == null
          ? const Center(
              child: Text(
                'Chức năng quản lý phòng chưa được khởi tạo.',
                style: TextStyle(color: HostColors.inkSecondary),
              ),
            )
          : Column(
              children: [
                _buildFilterHeader(),
                Expanded(child: _buildBody(context, provider)),
              ],
            ),
    );
  }

  Widget _buildFilterHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 0, 8),
      decoration: const BoxDecoration(
        color: HostColors.surface,
        border: Border(bottom: BorderSide(color: HostColors.border)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: StaylySearchBar(
              controller: _searchController,
              hintText: 'Tìm theo tên phòng...',
              onSubmitted: (_) => _loadRooms(),
              onClear: () {
                _searchController.clear();
                _loadRooms();
              },
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 16),
              itemCount: _filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final item = _filters[index];
                return StaylyFilterChip(
                  label: item.label,
                  selected: _selectedStatus == item.key,
                  onSelected: () {
                    if (_selectedStatus == item.key) return;
                    setState(() => _selectedStatus = item.key);
                    _loadRooms();
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget? _buildStatusSummary() {
    final dashboard = Provider.of<HostDashboardProvider?>(context);
    if (dashboard == null || !dashboard.hasLoaded) return null;
    return HostRoomStatusSection(
      totalRooms: dashboard.totalRooms,
      approvedCount: dashboard.approvedRoomsCount,
      pendingCount: dashboard.pendingRoomsCount,
      rejectedCount: dashboard.rejectedRoomsCount,
    );
  }

  Widget _buildBody(BuildContext context, HostRoomProvider provider) {
    if (provider.isLoading && provider.rooms.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: HostColors.brand),
      );
    }

    if (provider.errorMessage != null && provider.rooms.isEmpty) {
      return StaylyErrorView(
        title: 'Không tải được danh sách phòng',
        message: provider.errorMessage!,
        onRetry: () => _loadRooms(page: provider.page),
      );
    }

    final rooms = provider.rooms;
    final statusSummary = _buildStatusSummary();
    final isFiltered =
        _selectedStatus != 'all' || _searchController.text.trim().isNotEmpty;

    return RefreshIndicator(
      color: HostColors.brand,
      onRefresh: () => _loadRooms(page: provider.page),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          if (statusSummary != null) ...[
            statusSummary,
            const SizedBox(height: 14),
          ],
          if (rooms.isEmpty)
            StaylyEmptyView(
              icon: Icons.home_work_outlined,
              title: isFiltered
                  ? 'Không tìm thấy phòng phù hợp bộ lọc'
                  : 'Bạn chưa có phòng nào',
              description: isFiltered
                  ? 'Hãy thử đổi từ khóa tìm kiếm hoặc chọn trạng thái khác.'
                  : 'Bấm "Thêm phòng" để tạo chỗ nghỉ đầu tiên của bạn.',
            )
          else ...[
            Text(
              'Hiển thị ${rooms.length}/${provider.totalItem} phòng',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: HostColors.inkSecondary,
              ),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < rooms.length; i++) ...[
              HostRoomCard(
                room: rooms[i],
                onTap: () => context.push('/host/rooms/${rooms[i].id}'),
                onEditTap: () =>
                    context.push('/host/rooms/${rooms[i].id}/edit'),
                onImagesTap: () =>
                    context.push('/host/rooms/${rooms[i].id}/images'),
              ),
              if (i < rooms.length - 1) const SizedBox(height: 12),
            ],
            if (provider.totalPage > 1) ...[
              const SizedBox(height: 16),
              StaylyPagination(
                page: provider.page,
                totalPage: provider.totalPage,
                isLoading: provider.isLoading,
                onPageChanged: (page) => _loadRooms(page: page),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
