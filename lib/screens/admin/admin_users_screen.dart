import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/providers/admin/admin_users_provider.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/widgets/admin/admin_common_widgets.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_avatar.dart';
import 'package:app_stayly/widgets/common/stayly_buttons.dart';
import 'package:app_stayly/widgets/common/stayly_data_card.dart';
import 'package:app_stayly/widgets/common/stayly_filter_chip.dart';
import 'package:app_stayly/widgets/common/stayly_pagination.dart';
import 'package:app_stayly/widgets/common/stayly_search_bar.dart';
import 'package:app_stayly/widgets/common/stayly_segmented_tabs.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/common/stayly_status_badge.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key, this.initialTab});

  final String? initialTab;

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final TextEditingController _userSearchController = TextEditingController();
  final TextEditingController _requestSearchController =
      TextEditingController();
  late int _segmentIndex;

  @override
  void initState() {
    super.initState();
    _segmentIndex = widget.initialTab == 'requests' ? 1 : 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ensureLoadedForSegment(_segmentIndex);
    });
  }

  @override
  void didUpdateWidget(covariant AdminUsersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab &&
        widget.initialTab != null) {
      final target = widget.initialTab == 'requests' ? 1 : 0;
      if (_segmentIndex != target) {
        setState(() => _segmentIndex = target);
        _ensureLoadedForSegment(target);
      }
    }
  }

  void _ensureLoadedForSegment(int index) {
    final provider = Provider.of<AdminUsersProvider?>(context, listen: false);
    if (provider == null) return;
    if (index == 0 && !provider.hasLoadedUsers) {
      provider.loadUsers();
    } else if (index == 1 && !provider.hasLoadedRequests) {
      provider.loadHostRequests();
    }
  }

  @override
  void dispose() {
    _userSearchController.dispose();
    _requestSearchController.dispose();
    super.dispose();
  }

  Future<void> _openCreateUserSheet(AdminUsersProvider provider) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (_) => _CreateUserSheet(provider: provider),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AdminUsersProvider?>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StaylyAppBar(
        title: 'Người dùng & Chủ nhà',
        automaticallyImplyLeading: false,
        actions: [
          if (provider != null && _segmentIndex == 0)
            TextButton.icon(
              onPressed: provider.isSubmitting
                  ? null
                  : () => _openCreateUserSheet(provider),
              icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
              label: const Text('Thêm'),
            ),
        ],
      ),
      body: provider == null
          ? const StaylyLoadingView(
              message: 'Đang khởi tạo dữ liệu người dùng...',
            )
          : provider.isUnauthorized
          ? StaylyUnauthorizedView(
              onAction: () => context.read<AuthProvider>().logout(),
            )
          : AdminResponsiveContainer(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.xs,
                    ),
                    child: StaylySegmentedTabs(
                      labels: const ['Tài khoản', 'Hồ sơ Chủ nhà'],
                      selectedIndex: _segmentIndex,
                      onChanged: (next) {
                        if (_segmentIndex == next) return;
                        setState(() => _segmentIndex = next);
                        _ensureLoadedForSegment(next);
                      },
                    ),
                  ),
                  Expanded(
                    child: _segmentIndex == 0
                        ? _UsersListTab(
                            provider: provider,
                            searchController: _userSearchController,
                          )
                        : _HostRequestsListTab(
                            provider: provider,
                            searchController: _requestSearchController,
                          ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _UsersListTab extends StatelessWidget {
  const _UsersListTab({required this.provider, required this.searchController});

  final AdminUsersProvider provider;
  final TextEditingController searchController;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StaylySearchBar(
                controller: searchController,
                hintText: 'Tìm theo tên, email, số điện thoại...',
                onSubmitted: provider.setUserSearch,
                onClear: () => provider.setUserSearch(''),
              ),
              const SizedBox(height: AppSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    StaylyFilterChip(
                      label: 'Tất cả (${provider.userTotalItem})',
                      selected: provider.roleFilter == null,
                      onSelected: () => provider.setRoleFilter(null),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Khách hàng',
                      selected: provider.roleFilter == 2,
                      onSelected: () => provider.setRoleFilter(2),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Chủ nhà',
                      selected: provider.roleFilter == 3,
                      onSelected: () => provider.setRoleFilter(3),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Quản trị',
                      selected: provider.roleFilter == 1,
                      onSelected: () => provider.setRoleFilter(1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: !provider.hasLoadedUsers && provider.isLoadingUsers
              ? const StaylyLoadingView(
                  message: 'Đang tải danh sách tài khoản...',
                )
              : provider.usersError != null && !provider.hasLoadedUsers
              ? StaylyErrorView(
                  message: provider.usersError!,
                  onRetry: () => provider.loadUsers(forceRefresh: true),
                )
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => provider.loadUsers(forceRefresh: true),
                  child: provider.users.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 48),
                            StaylyEmptyView(
                              icon: Icons.group_off_outlined,
                              title: 'Không tìm thấy tài khoản',
                              description:
                                  'Thử thay đổi từ khóa tìm kiếm hoặc bộ lọc vai trò.',
                              actionLabel: 'Tải lại',
                              onAction: () =>
                                  provider.loadUsers(forceRefresh: true),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.xs,
                            AppSpacing.md,
                            AppSpacing.lg,
                          ),
                          itemCount: provider.users.length + 1,
                          itemBuilder: (context, index) {
                            if (index == provider.users.length) {
                              return StaylyPagination(
                                page: provider.userPage,
                                totalPage: provider.userTotalPage,
                                isLoading: provider.isLoadingUsers,
                                onPageChanged: (page) => provider.loadUsers(
                                  page: page,
                                  forceRefresh: true,
                                ),
                              );
                            }
                            final user = provider.users[index];
                            final phoneText =
                                (user.phone != null && user.phone!.isNotEmpty)
                                ? user.phone!
                                : 'Chưa cập nhật SĐT';
                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: StaylyDataCard(
                                leading: StaylyAvatar(
                                  name: user.name,
                                  avatarUrl: user.avatar,
                                ),
                                title: user.name.isNotEmpty
                                    ? user.name
                                    : 'Người dùng #${user.id}',
                                subtitle: user.email,
                                caption: 'ID #${user.id} • $phoneText',
                                badge: AdminRoleBadge(roleId: user.roleId),
                                onTap: () =>
                                    context.go('/admin/users/${user.id}'),
                              ),
                            );
                          },
                        ),
                ),
        ),
      ],
    );
  }
}

class _HostRequestsListTab extends StatelessWidget {
  const _HostRequestsListTab({
    required this.provider,
    required this.searchController,
  });

  final AdminUsersProvider provider;
  final TextEditingController searchController;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StaylySearchBar(
                controller: searchController,
                hintText: 'Tìm theo tên, email, CCCD...',
                onSubmitted: provider.setRequestSearch,
                onClear: () => provider.setRequestSearch(''),
              ),
              const SizedBox(height: AppSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    StaylyFilterChip(
                      label: 'Chờ duyệt',
                      selected: provider.requestStatusFilter == 'pending',
                      onSelected: () =>
                          provider.setRequestStatusFilter('pending'),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Tất cả',
                      selected: provider.requestStatusFilter == 'all',
                      onSelected: () => provider.setRequestStatusFilter('all'),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Đã duyệt',
                      selected: provider.requestStatusFilter == 'approved',
                      onSelected: () =>
                          provider.setRequestStatusFilter('approved'),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Từ chối',
                      selected: provider.requestStatusFilter == 'rejected',
                      onSelected: () =>
                          provider.setRequestStatusFilter('rejected'),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Đã thu hồi',
                      selected: provider.requestStatusFilter == 'revoked',
                      onSelected: () =>
                          provider.setRequestStatusFilter('revoked'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: !provider.hasLoadedRequests && provider.isLoadingRequests
              ? const StaylyLoadingView(
                  message: 'Đang tải hồ sơ đăng ký Chủ nhà...',
                )
              : provider.requestsError != null && !provider.hasLoadedRequests
              ? StaylyErrorView(
                  message: provider.requestsError!,
                  onRetry: () => provider.loadHostRequests(forceRefresh: true),
                )
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () =>
                      provider.loadHostRequests(forceRefresh: true),
                  child: provider.requests.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 48),
                            StaylyEmptyView(
                              icon: Icons.badge_outlined,
                              title: 'Không có hồ sơ Chủ nhà',
                              description:
                                  'Chưa có hồ sơ nào trong trạng thái đã chọn.',
                              actionLabel: 'Tải lại',
                              onAction: () =>
                                  provider.loadHostRequests(forceRefresh: true),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.xs,
                            AppSpacing.md,
                            AppSpacing.lg,
                          ),
                          itemCount: provider.requests.length + 1,
                          itemBuilder: (context, index) {
                            if (index == provider.requests.length) {
                              return StaylyPagination(
                                page: provider.requestPage,
                                totalPage: provider.requestTotalPage,
                                isLoading: provider.isLoadingRequests,
                                onPageChanged: (page) =>
                                    provider.loadHostRequests(
                                      page: page,
                                      forceRefresh: true,
                                    ),
                              );
                            }
                            final req = provider.requests[index];
                            final applicantName =
                                (req.applicant?.name ?? '').isNotEmpty
                                ? req.applicant!.name
                                : 'Người dùng #${req.userId}';
                            final dateText = req.createdAt != null
                                ? formatViDate(req.createdAt!)
                                : '—';
                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: StaylyDataCard(
                                leading: StaylyAvatar(
                                  name: applicantName,
                                  avatarUrl: req.applicant?.avatar,
                                ),
                                title: applicantName,
                                subtitle:
                                    req.applicant?.email ??
                                    'SĐT: ${req.soDienThoai ?? '—'}',
                                caption:
                                    'Hồ sơ #${req.id} • CCCD ${req.cccd ?? '—'} • $dateText',
                                badge: StaylyStatusBadge.fromHostRequestStatus(
                                  req.trangThai,
                                ),
                                onTap: () => context.go(
                                  '/admin/users/request/${req.id}',
                                ),
                              ),
                            );
                          },
                        ),
                ),
        ),
      ],
    );
  }
}

class _CreateUserSheet extends StatefulWidget {
  const _CreateUserSheet({required this.provider});

  final AdminUsersProvider provider;

  @override
  State<_CreateUserSheet> createState() => _CreateUserSheetState();
}

class _CreateUserSheetState extends State<_CreateUserSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  DateTime _birthDay = DateTime(DateTime.now().year - 20, 1, 1);
  bool _gender = true;
  int _roleId = 2;
  bool _submitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final maxDate = DateTime(now.year - 18, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDay.isAfter(maxDate) ? maxDate : _birthDay,
      firstDate: DateTime(1940),
      lastDate: maxDate,
    );
    if (picked != null && mounted) {
      setState(() => _birthDay = picked);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);
    final result = await widget.provider.createUser(
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      password: _passCtrl.text,
      phone: _phoneCtrl.text.trim(),
      birthDay: _birthDay,
      gender: _gender,
      roleId: _roleId,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    ScaffoldMessenger.of(context).showStaylySnackBar(
      result.message,
      type: result.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
    if (result.ok) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tạo tài khoản mới', style: textTheme.headlineMedium),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Họ và tên'),
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'Vui lòng nhập họ tên'
                    : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (value) {
                  final text = (value ?? '').trim();
                  if (!text.contains('@') || !text.contains('.')) {
                    return 'Email không hợp lệ';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _passCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Mật khẩu (>= 6 ký tự)',
                ),
                validator: (value) => (value ?? '').length < 6
                    ? 'Mật khẩu tối thiểu 6 ký tự'
                    : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Số điện thoại VN (09...)',
                ),
                validator: (value) {
                  final text = (value ?? '').trim();
                  if (!RegExp(r'^0[35789]\d{8}$').hasMatch(text)) {
                    return 'Số điện thoại không đúng định dạng Việt Nam';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickBirthDate,
                      borderRadius: AppRadius.mdAll,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Ngày sinh',
                        ),
                        child: Text(formatViDate(_birthDay)),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: DropdownButtonFormField<bool>(
                      initialValue: _gender,
                      decoration: const InputDecoration(labelText: 'Giới tính'),
                      items: const [
                        DropdownMenuItem(value: true, child: Text('Nam')),
                        DropdownMenuItem(value: false, child: Text('Nữ')),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _gender = value);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<int>(
                initialValue: _roleId,
                decoration: const InputDecoration(labelText: 'Vai trò'),
                items: const [
                  DropdownMenuItem(value: 2, child: Text('Khách hàng')),
                  DropdownMenuItem(value: 3, child: Text('Chủ nhà')),
                  DropdownMenuItem(value: 1, child: Text('Quản trị viên')),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _roleId = value);
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              StaylyPrimaryButton(
                label: 'Tạo tài khoản',
                isLoading: _submitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
