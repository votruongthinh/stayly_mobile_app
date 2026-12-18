import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/host/host_review_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/host/host_review_provider.dart';
import 'package:app_stayly/providers/host/host_room_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_filter_chip.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:app_stayly/widgets/common/stayly_pagination.dart';
import 'package:app_stayly/widgets/common/stayly_search_bar.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Chỉ hiển thị và lọc đánh giá theo `GET /api/comments/host` (không tạo trả lời giả).
class HostReviewsScreen extends StatefulWidget {
  const HostReviewsScreen({super.key});

  @override
  State<HostReviewsScreen> createState() => _HostReviewsScreenState();
}

class _HostReviewsScreenState extends State<HostReviewsScreen> {
  final TextEditingController _searchController = TextEditingController();
  int? _selectedRoomId;
  int? _selectedRating;
  String _selectedSort = 'newest';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final roomProvider = Provider.of<HostRoomProvider?>(
        context,
        listen: false,
      );
      if (roomProvider != null && roomProvider.rooms.isEmpty) {
        roomProvider.fetchRooms(page: 1, pageSize: 50);
      }
      _loadReviews(page: 1);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadReviews({int page = 1}) async {
    final provider = Provider.of<HostReviewProvider?>(context, listen: false);
    if (provider == null) return;
    await provider.fetchReviews(
      page: page,
      pageSize: 15,
      search: _searchController.text,
      roomId: _selectedRoomId,
      rating: _selectedRating,
      sort: _selectedSort,
    );
  }

  @override
  Widget build(BuildContext context) {
    final reviewProvider = Provider.of<HostReviewProvider?>(context);
    final roomProvider = Provider.of<HostRoomProvider?>(context);
    final rooms = roomProvider?.rooms ?? const <RoomModel>[];

    return Scaffold(
      backgroundColor: HostColors.canvas,
      appBar: const StaylyAppBar(title: 'Đánh giá từ khách'),
      body: reviewProvider == null
          ? const SizedBox.shrink()
          : RefreshIndicator(
              color: HostColors.brand,
              onRefresh: () => _loadReviews(page: reviewProvider.page),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  _buildFilterPanel(reviewProvider, rooms),
                  const SizedBox(height: 14),
                  ..._buildListItems(reviewProvider),
                ],
              ),
            ),
    );
  }

  Widget _buildFilterPanel(
    HostReviewProvider reviewProvider,
    List<RoomModel> rooms,
  ) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: HostColors.brandTint,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(Icons.star_rounded, size: 30, color: HostColors.brand),
              const SizedBox(width: 10),
              Text(
                reviewProvider.averageRating.toStringAsFixed(1),
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: HostColors.inkPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Điểm trung bình • ${reviewProvider.totalItem} đánh giá',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: HostColors.inkSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        StaylySearchBar(
          controller: _searchController,
          hintText: 'Tìm nội dung bình luận hoặc tên khách...',
          onSubmitted: (_) => _loadReviews(page: 1),
          onClear: () {
            _searchController.clear();
            _loadReviews(page: 1);
          },
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: DropdownButtonFormField<int?>(
                initialValue: rooms.any((r) => r.id == _selectedRoomId)
                    ? _selectedRoomId
                    : null,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Theo phòng',
                  filled: true,
                  fillColor: HostColors.canvas,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: HostColors.border),
                  ),
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Tất cả phòng'),
                  ),
                  ...rooms.map(
                    (r) => DropdownMenuItem<int?>(
                      value: r.id,
                      child: Text(r.tenPhong, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: (val) {
                  setState(() => _selectedRoomId = val);
                  _loadReviews(page: 1);
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<int?>(
                initialValue: _selectedRating,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Số sao',
                  filled: true,
                  fillColor: HostColors.canvas,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: HostColors.border),
                  ),
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Tất cả'),
                  ),
                  for (var s = 5; s >= 1; s--)
                    DropdownMenuItem<int?>(value: s, child: Text('$s sao')),
                ],
                onChanged: (val) {
                  setState(() => _selectedRating = val);
                  _loadReviews(page: 1);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final option in const [
                (key: 'newest', label: 'Mới nhất'),
                (key: 'rating_desc', label: 'Sao cao nhất'),
                (key: 'rating_asc', label: 'Sao thấp nhất'),
              ]) ...[
                StaylyFilterChip(
                  label: option.label,
                  selected: _selectedSort == option.key,
                  onSelected: () {
                    if (_selectedSort == option.key) return;
                    setState(() => _selectedSort = option.key);
                    _loadReviews(page: 1);
                  },
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildListItems(HostReviewProvider provider) {
    if (provider.isLoading && provider.reviews.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: CircularProgressIndicator(color: HostColors.brand),
          ),
        ),
      ];
    }

    if (provider.errorMessage != null && provider.reviews.isEmpty) {
      return [
        StaylyErrorView(
          title: 'Không tải được đánh giá',
          message: provider.errorMessage!,
          onRetry: () => _loadReviews(page: provider.page),
        ),
      ];
    }

    if (provider.reviews.isEmpty) {
      return const [
        StaylyEmptyView(
          icon: Icons.rate_review_outlined,
          title: 'Chưa có đánh giá nào khớp bộ lọc',
          description: 'Thử bỏ bớt điều kiện lọc phòng hoặc số sao.',
        ),
      ];
    }

    return [
      for (var i = 0; i < provider.reviews.length; i++) ...[
        _ReviewItemCard(review: provider.reviews[i]),
        if (i < provider.reviews.length - 1) const SizedBox(height: 10),
      ],
      if (provider.totalPage > 1) ...[
        const SizedBox(height: 16),
        StaylyPagination(
          page: provider.page,
          totalPage: provider.totalPage,
          isLoading: provider.isLoading,
          onPageChanged: (page) => _loadReviews(page: page),
        ),
      ],
    ];
  }
}

class _ReviewItemCard extends StatelessWidget {
  const _ReviewItemCard({required this.review});

  final HostReviewModel review;

  @override
  Widget build(BuildContext context) {
    final comment = review.comment;
    final avatar = comment.avatarNguoiBinhLuan?.trim();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HostColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HostColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipOval(
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: (avatar != null && avatar.isNotEmpty)
                      ? CachedNetworkImage(
                          imageUrl: avatar,
                          memCacheWidth: networkImageCacheWidth(context, 40),
                          fit: BoxFit.cover,
                          placeholder: (_, _) => _defaultAvatar(),
                          errorWidget: (_, _, _) => _defaultAvatar(),
                        )
                      : _defaultAvatar(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      comment.tenNguoiBinhLuan ?? 'Khách',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: HostColors.inkPrimary,
                      ),
                    ),
                    if (review.roomName != null &&
                        review.roomName!.trim().isNotEmpty)
                      Text(
                        review.roomName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: HostColors.inkSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: HostColors.warningTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: HostColors.warning,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${comment.saoBinhLuan}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: HostColors.warning,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            comment.noiDung,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: HostColors.inkPrimary,
            ),
          ),
          if (comment.ngayBinhLuan != null) ...[
            const SizedBox(height: 8),
            Text(
              'Ngày đánh giá: ${formatViDate(comment.ngayBinhLuan!)}',
              style: const TextStyle(
                fontSize: 11.5,
                color: HostColors.inkSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _defaultAvatar() {
    return Container(
      color: HostColors.brandTint,
      alignment: Alignment.center,
      child: const Icon(
        Icons.person_rounded,
        size: 20,
        color: HostColors.brand,
      ),
    );
  }
}
