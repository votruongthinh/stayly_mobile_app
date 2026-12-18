import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:flutter/material.dart';

/// Bước 1 – Thông tin khách hàng (người đặt). Controller do màn hình chứa sở hữu để giữ dữ liệu khi chuyển bước.
String? validateBookingPhone(String? value) {
  final trimmed = (value ?? '').trim();
  if (trimmed.isEmpty) return 'Vui lòng nhập số điện thoại liên hệ';
  if (!isValidVietnamPhone(trimmed)) {
    return 'Số điện thoại không đúng định dạng Việt Nam';
  }
  return null;
}

String? validateBookingEmail(String? value) {
  final trimmed = (value ?? '').trim();
  if (trimmed.isEmpty) return null;
  if (!kSimpleEmailRegex.hasMatch(trimmed)) return 'Email không đúng định dạng';
  return null;
}

class BookingCustomerStep extends StatelessWidget {
  const BookingCustomerStep({
    super.key,
    required this.formKey,
    required this.nameController,
    required this.phoneController,
    required this.emailController,
    required this.enabled,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController emailController;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Thông tin người đặt', style: AppTypography.heading3),
            const SizedBox(height: 4),
            Text(
              'Chủ nhà dùng thông tin này để liên hệ về đơn đặt phòng.',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const _FieldLabel('Họ và tên người đặt'),
            TextFormField(
              key: const ValueKey('booking_guest_name_field'),
              controller: nameController,
              enabled: enabled,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Nguyễn Văn A',
                prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                isDense: true,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const _FieldLabel('Số điện thoại liên hệ', required: true),
            TextFormField(
              key: const ValueKey('booking_guest_phone_field'),
              controller: phoneController,
              enabled: enabled,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Ví dụ: 0909123456',
                prefixIcon: Icon(Icons.phone_outlined, size: 20),
                isDense: true,
              ),
              validator: validateBookingPhone,
            ),
            const SizedBox(height: AppSpacing.md),
            const _FieldLabel('Email nhận thông tin'),
            TextFormField(
              key: const ValueKey('booking_guest_email_field'),
              controller: emailController,
              enabled: enabled,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: 'Không bắt buộc',
                prefixIcon: Icon(Icons.email_outlined, size: 20),
                isDense: true,
              ),
              validator: validateBookingEmail,
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {this.required = false});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.caption.copyWith(
      color: AppColors.textSecondary,
      fontWeight: FontWeight.w600,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text.rich(
        TextSpan(
          text: text,
          style: style,
          children: [
            if (required)
              TextSpan(
                text: ' *',
                style: style.copyWith(color: AppColors.error),
              ),
          ],
        ),
      ),
    );
  }
}
