import 'dart:async';

import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/profile/profile_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/profile/profile_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/profile/profile_avatar_header.dart';
import 'package:app_stayly/widgets/profile/profile_info_section.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();

  bool? _selectedGender;
  DateTime? _selectedBirthDay;

  String _initialName = '';
  String _initialEmail = '';
  String _initialPhone = '';
  bool? _initialGender;
  DateTime? _initialBirthDay;
  bool _initialized = false;
  String? _submitErrorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncFromProviders(onlyIfUninitialized: true);
      unawaited(
        context.read<ProfileProvider>().fetchProfile().then((_) {
          if (mounted && !_hasDirtyChanges) {
            _syncFromProviders(onlyIfUninitialized: false);
          }
        }),
      );
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _syncFromProviders({required bool onlyIfUninitialized}) {
    if (onlyIfUninitialized && _initialized) return;
    final profile = context.read<ProfileProvider>().profile;
    final authUser = context.read<AuthProvider>().user;

    final nextName = (profile?.name ?? authUser?.name ?? '').trim();
    final nextEmail = (profile?.email ?? authUser?.email ?? '').trim();
    final nextPhone = (profile?.phone ?? '').trim();

    setState(() {
      _initialized = true;
      _initialName = nextName;
      _initialEmail = nextEmail;
      _initialPhone = nextPhone;
      _initialGender = profile?.gender;
      _initialBirthDay = profile?.birthDay;

      _nameController.text = nextName;
      _emailController.text = nextEmail;
      _phoneController.text = nextPhone;
      _selectedGender = profile?.gender;
      _selectedBirthDay = profile?.birthDay;
    });
  }

  bool get _hasDirtyChanges {
    if (!_initialized) return false;
    return _nameController.text.trim() != _initialName ||
        _emailController.text.trim() != _initialEmail ||
        _phoneController.text.trim() != _initialPhone ||
        _selectedGender != _initialGender ||
        _selectedBirthDay != _initialBirthDay;
  }

  String _resolveChangeAvatarRoute(BuildContext context) {
    final homeRoute =
        Provider.of<AuthProvider?>(context, listen: false)?.homeRoute ??
        '/home';
    return '$homeRoute/profile/edit/change-avatar';
  }

  Future<void> _pickBirthDay() async {
    final now = DateTime.now();
    final fallback = DateTime(now.year - 25, now.month, now.day);
    final initial = _selectedBirthDay ?? fallback;
    final firstDate = DateTime(1920);
    final lastDate = DateTime(now.year - 18, now.month, now.day);

    final effectiveInitial = initial.isBefore(firstDate)
        ? firstDate
        : (initial.isAfter(lastDate) ? lastDate : initial);

    final picked = await showDatePicker(
      context: context,
      initialDate: effectiveInitial,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'Chọn ngày sinh',
      cancelText: 'Hủy',
      confirmText: 'Xong',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedBirthDay = picked;
      _submitErrorMessage = null;
    });
  }

  Future<bool> _confirmDiscardIfNeeded() async {
    if (!_hasDirtyChanges) return true;
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Bỏ thay đổi chưa lưu?'),
        content: const Text(
          'Những thông tin bạn vừa chỉnh sửa sẽ không được lưu nếu rời khỏi màn hình.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Tiếp tục sửa'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Bỏ thay đổi'),
          ),
        ],
      ),
    );
    return shouldLeave == true;
  }

  Future<void> _handleSave() async {
    setState(() => _submitErrorMessage = null);
    if (!_formKey.currentState!.validate()) return;

    final trimmedName = _nameController.text.trim();
    final trimmedEmail = _emailController.text.trim();
    final trimmedPhone = _phoneController.text.trim();

    final request = UpdateProfileRequest(
      name: trimmedName,
      email: trimmedEmail,
      phone: trimmedPhone.isNotEmpty ? trimmedPhone : null,
      birthDay: _selectedBirthDay,
      gender: _selectedGender,
    );

    final profileProvider = context.read<ProfileProvider>();
    final success = await profileProvider.updatePersonalInfo(request);
    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showStaylySnackBar(
        'Cập nhật thông tin cá nhân thành công.',
        type: StaylySnackBarType.success,
      );
      Navigator.of(context).pop();
      return;
    }

    setState(() {
      _submitErrorMessage =
          profileProvider.errorMessage ??
          'Không thể lưu thay đổi. Vui lòng thử lại.';
    });
  }

  String? _validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Vui lòng nhập họ và tên.';
    if (trimmed.length < 2) return 'Họ và tên phải có ít nhất 2 ký tự.';
    return null;
  }

  String? _validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Vui lòng nhập email.';
    final emailRegex = RegExp(r'^[\w.+\-]+@[a-zA-Z0-9\-]+\.[a-zA-Z]{2,}$');
    if (!emailRegex.hasMatch(trimmed)) return 'Email không hợp lệ.';
    return null;
  }

  String? _validatePhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final phoneRegex = RegExp(r'^(0[35789])\d{8}$');
    if (!phoneRegex.hasMatch(trimmed)) {
      return 'Số điện thoại không hợp lệ (ví dụ: 0987654321).';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();
    final authUser = context.watch<AuthProvider>().user;
    final avatarUrl = profileProvider.profile?.avatar ?? authUser?.avatar;
    final isSaving = profileProvider.isUpdatingInfo;
    final canSave = !isSaving && _hasDirtyChanges;

    return PopScope(
      canPop: !_hasDirtyChanges,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final discard = await _confirmDiscardIfNeeded();
        if (discard && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: StaylyAppBar(
          title: 'Chỉnh sửa hồ sơ',
          actions: [
            TextButton(
              key: const Key('edit_profile_save_button'),
              onPressed: canSave ? _handleSave : null,
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Lưu'),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _AvatarSection(
                      avatarUrl: avatarUrl,
                      isUploading: profileProvider.isUploadingAvatar,
                      onChangeAvatar: () =>
                          context.push(_resolveChangeAvatarRoute(context)),
                    ),
                    if (_submitErrorMessage != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      _SubmitErrorBanner(message: _submitErrorMessage!),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    ProfileSectionCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Thông tin cơ bản',
                            style: AppTypography.heading3,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            key: const Key('edit_profile_name_field'),
                            controller: _nameController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Họ và tên',
                              hintText: 'Nhập họ và tên của bạn',
                              prefixIcon: Icon(Icons.person_outline_rounded),
                            ),
                            validator: _validateName,
                            onChanged: (_) =>
                                setState(() => _submitErrorMessage = null),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            key: const Key('edit_profile_email_field'),
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              hintText: 'email@example.com',
                              prefixIcon: Icon(Icons.mail_outline_rounded),
                            ),
                            validator: _validateEmail,
                            onChanged: (_) =>
                                setState(() => _submitErrorMessage = null),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            key: const Key('edit_profile_phone_field'),
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.done,
                            decoration: const InputDecoration(
                              labelText: 'Số điện thoại',
                              hintText: 'Ví dụ: 0987654321',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                            validator: _validatePhone,
                            onChanged: (_) =>
                                setState(() => _submitErrorMessage = null),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _GenderSelector(
                            selected: _selectedGender,
                            onChanged: (gender) => setState(() {
                              _selectedGender = gender;
                              _submitErrorMessage = null;
                            }),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _BirthDayField(
                            birthDay: _selectedBirthDay,
                            onTap: _pickBirthDay,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton(
                      onPressed: canSave ? _handleSave : null,
                      child: Text(isSaving ? 'Đang lưu...' : 'Lưu thay đổi'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AvatarSection extends StatelessWidget {
  const _AvatarSection({
    required this.avatarUrl,
    required this.isUploading,
    required this.onChangeAvatar,
  });

  final String? avatarUrl;
  final bool isUploading;
  final VoidCallback onChangeAvatar;

  @override
  Widget build(BuildContext context) {
    return ProfileSectionCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              AirbnbProfileAvatar(
                avatarUrl: avatarUrl,
                size: AppSizes.avatarLg,
                isUploading: isUploading,
                onTap: () =>
                    showProfileAvatarActions(context, avatarUrl: avatarUrl),
              ),
              Positioned(
                right: -4,
                bottom: -4,
                child: Material(
                  color: AppColors.surface,
                  shape: const CircleBorder(
                    side: BorderSide(color: AppColors.border),
                  ),
                  child: IconButton(
                    key: const Key('edit_profile_camera_button'),
                    tooltip: 'Đổi ảnh đại diện',
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: isUploading ? null : onChangeAvatar,
                    icon: const Icon(
                      Icons.camera_alt_outlined,
                      size: 18,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          TextButton(
            onPressed: onChangeAvatar,
            child: const Text('Chọn ảnh đại diện mẫu'),
          ),
        ],
      ),
    );
  }
}

class _SubmitErrorBanner extends StatelessWidget {
  const _SubmitErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.errorTint,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.error,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: AppTypography.body.copyWith(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _GenderSelector extends StatelessWidget {
  const _GenderSelector({required this.selected, required this.onChanged});

  /// `null` = chưa cập nhật.
  final bool? selected;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Giới tính',
          style: AppTypography.body.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            ChoiceChip(
              label: const Text('Nam'),
              selected: selected == true,
              onSelected: (_) => onChanged(true),
            ),
            ChoiceChip(
              label: const Text('Nữ'),
              selected: selected == false,
              onSelected: (_) => onChanged(false),
            ),
            ChoiceChip(
              label: const Text('Chưa cập nhật'),
              selected: selected == null,
              onSelected: (_) => onChanged(null),
            ),
          ],
        ),
      ],
    );
  }
}

class _BirthDayField extends StatelessWidget {
  const _BirthDayField({required this.birthDay, required this.onTap});

  final DateTime? birthDay;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ngày sinh',
          style: AppTypography.body.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        InkWell(
          key: const Key('edit_profile_birthday_field'),
          onTap: onTap,
          borderRadius: AppRadius.mdAll,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.cake_outlined,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    birthDay != null
                        ? formatViDate(birthDay!)
                        : 'Chọn ngày sinh',
                    style: AppTypography.body.copyWith(
                      color: birthDay != null
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      fontWeight: birthDay != null
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
