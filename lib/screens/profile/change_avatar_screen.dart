import 'dart:io';

import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/models/profile/profile_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/profile/profile_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

class ChangeAvatarScreen extends StatefulWidget {
  const ChangeAvatarScreen({super.key, this.imagePicker});

  final ImagePicker? imagePicker;

  @override
  State<ChangeAvatarScreen> createState() => _ChangeAvatarScreenState();
}

class _ChangeAvatarScreenState extends State<ChangeAvatarScreen> {
  late final ImagePicker _imagePicker = widget.imagePicker ?? ImagePicker();

  XFile? _previewFile;
  String? _selectedPresetUrl;

  static const List<String> _presetAvatars = [
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=400&q=80',
    'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=400&q=80',
    'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=400&q=80',
    'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=400&q=80',
    'https://images.unsplash.com/photo-1490750967868-88aa4486c946?auto=format&fit=crop&w=400&q=80',
    'https://images.unsplash.com/photo-1467269204594-9661b134dd2b?auto=format&fit=crop&w=400&q=80',
  ];

  String _profileEditRoute(BuildContext context) {
    final homeRoute =
        Provider.of<AuthProvider?>(context, listen: false)?.homeRoute ??
        '/home';
    return '$homeRoute/profile/edit';
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showStaylySnackBar(message, type: StaylySnackBarType.error);
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? picked;
    try {
      picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 88,
      );
    } on PlatformException catch (error) {
      if (mounted) _showError(_mapPickerPermissionError(error));
      return;
    } catch (_) {
      if (mounted) {
        _showError('Không thể mở trình chọn ảnh. Vui lòng thử lại.');
      }
      return;
    }
    if (picked == null || !mounted) return;

    final validationError = await Provider.of<ProfileProvider?>(
      context,
      listen: false,
    )?.validateSelectedAvatar(picked);
    if (!mounted) return;
    if (validationError != null) {
      _showError(validationError);
      return;
    }

    setState(() {
      _previewFile = picked;
      _selectedPresetUrl = null;
    });
  }

  String _mapPickerPermissionError(PlatformException error) {
    final code = error.code.toLowerCase();
    if (code.contains('camera')) {
      return 'Quyền truy cập máy ảnh bị từ chối. Vui lòng cấp quyền trong Cài đặt thiết bị.';
    }
    if (code.contains('photo') || code.contains('permission')) {
      return 'Quyền truy cập thư viện ảnh bị từ chối. Vui lòng cấp quyền trong Cài đặt thiết bị.';
    }
    return 'Không thể truy cập ảnh trên thiết bị. Vui lòng thử lại.';
  }

  void _selectPreset(String url) {
    setState(() {
      _selectedPresetUrl = url;
      _previewFile = null;
    });
  }

  Future<void> _handleConfirmUpdate() async {
    final profileProvider = Provider.of<ProfileProvider?>(
      context,
      listen: false,
    );
    if (profileProvider == null) return;

    final messenger = ScaffoldMessenger.of(context);
    bool success = false;
    if (_previewFile != null) {
      success = await profileProvider.uploadAvatar(_previewFile!);
    } else if (_selectedPresetUrl != null) {
      success = await profileProvider.uploadAvatarFromUrl(_selectedPresetUrl!);
    } else {
      return;
    }

    if (!mounted) return;

    if (success) {
      messenger.showStaylySnackBar(
        'Cập nhật ảnh đại diện thành công.',
        type: StaylySnackBarType.success,
      );
      if (context.canPop()) {
        context.pop(true);
      } else {
        context.go(_profileEditRoute(context));
      }
    } else {
      messenger.showStaylySnackBar(
        profileProvider.errorMessage ??
            'Không thể tải lên ảnh đại diện. Vui lòng thử lại.',
        type: StaylySnackBarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profileProvider = Provider.of<ProfileProvider?>(context);

    final displayProfile =
        profileProvider?.profile ??
        (auth.user != null ? UserProfileModel.fromUserModel(auth.user!) : null);

    final currentAvatarUrl = displayProfile?.avatar?.trim();
    final isUploading = profileProvider?.isUploadingAvatar ?? false;

    final hasSelection =
        _previewFile != null ||
        (_selectedPresetUrl != null && _selectedPresetUrl != currentAvatarUrl);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: StaylyAppBar(
        title: 'Thay đổi ảnh đại diện',
        centerTitle: true,
        leading: IconButton(
          tooltip: 'Quay lại',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(_profileEditRoute(context));
            }
          },
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
              child: Column(
                children: [
                  const SizedBox(height: AppSpacing.sm),
                  _buildAvatarPreview(currentAvatarUrl),
                  const SizedBox(height: AppSpacing.xxl),
                  Row(
                    children: [
                      Expanded(
                        child: _AvatarActionTile(
                          icon: Icons.camera_alt_rounded,
                          label: 'Chụp ảnh',
                          backgroundColor: AppColors.primaryTint,
                          foregroundColor: AppColors.primary,
                          onTap: isUploading
                              ? null
                              : () => _pickImage(ImageSource.camera),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _AvatarActionTile(
                          icon: Icons.photo_library_rounded,
                          label: 'Chọn từ thư viện',
                          backgroundColor: AppColors.surfaceSubtle,
                          foregroundColor: AppColors.textPrimary,
                          onTap: isUploading
                              ? null
                              : () => _pickImage(ImageSource.gallery),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      const Expanded(child: Divider(color: AppColors.border)),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        child: Text(
                          'Hoặc chọn ảnh gợi ý',
                          style: AppTypography.caption.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const Expanded(child: Divider(color: AppColors.border)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _buildPresetAvatarsGrid(),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xl,
                AppSpacing.md,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: (!hasSelection || isUploading)
                      ? null
                      : _handleConfirmUpdate,
                  child: isUploading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.surface,
                          ),
                        )
                      : const Text('Cập nhật ảnh'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarPreview(String? currentAvatarUrl) {
    const double size = 180;

    ImageProvider? imageProvider;
    if (_previewFile != null) {
      if (kIsWeb) {
        imageProvider = NetworkImage(_previewFile!.path);
      } else {
        imageProvider = FileImage(File(_previewFile!.path));
      }
    } else if (_selectedPresetUrl != null &&
        _selectedPresetUrl!.trim().isNotEmpty) {
      imageProvider = CachedNetworkImageProvider(_selectedPresetUrl!);
    } else if (currentAvatarUrl != null && currentAvatarUrl.isNotEmpty) {
      imageProvider = CachedNetworkImageProvider(currentAvatarUrl);
    }

    return Center(
      child: Semantics(
        image: true,
        label: 'Ảnh đại diện xem trước',
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.background,
                border: Border.all(color: AppColors.border, width: 3),
                boxShadow: AppShadows.card,
              ),
              child: ClipOval(
                child: imageProvider != null
                    ? Image(
                        image: imageProvider,
                        width: size,
                        height: size,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            _buildFallbackAvatar(),
                      )
                    : _buildFallbackAvatar(),
              ),
            ),
            Positioned(
              right: 8,
              bottom: 8,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.textPrimary,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 2.5),
                ),
                child: const Icon(
                  Icons.edit_rounded,
                  size: 16,
                  color: AppColors.surface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFallbackAvatar() {
    return Container(
      color: AppColors.surfaceSubtle,
      child: const Center(
        child: Icon(
          Icons.person_rounded,
          size: 88,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _buildPresetAvatarsGrid() {
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      alignment: WrapAlignment.center,
      children: List.generate(_presetAvatars.length, (index) {
        final url = _presetAvatars[index];
        final isSelected = _selectedPresetUrl == url;
        return Semantics(
          button: true,
          selected: isSelected,
          label: 'Chọn ảnh gợi ý ${index + 1}',
          child: GestureDetector(
            onTap: () => _selectPreset(url),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.border,
                  width: isSelected ? 3 : 1.5,
                ),
              ),
              child: ClipOval(
                child: CachedNetworkImage(
                  imageUrl: url,
                  memCacheWidth: networkImageCacheWidth(context, 72),
                  fit: BoxFit.cover,
                  placeholder: (_, _) =>
                      Container(color: AppColors.surfaceSubtle),
                  errorWidget: (_, _, _) => const Icon(
                    Icons.person_outline_rounded,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _AvatarActionTile extends StatelessWidget {
  const _AvatarActionTile({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: Ink(
          height: AppSizes.buttonHeight,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: AppRadius.mdAll,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: foregroundColor),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: foregroundColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
