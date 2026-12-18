import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/auth/register_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_logo.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  DateTime? _birthDay;
  bool _gender = true;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    final data = RegisterModel(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      phone: _phoneController.text.trim(),
      birthDay: _birthDay!,
      gender: _gender,
    );
    final success = await context.read<AuthProvider>().register(data);
    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showStaylySnackBar(
        'Đăng ký thành công. Vui lòng đăng nhập.',
        type: StaylySnackBarType.success,
      );
      context.go('/login');
      return;
    }

    final message = context.read<AuthProvider>().errorMessage;
    ScaffoldMessenger.of(context).showStaylySnackBar(
      message ?? 'Đăng ký không thành công.',
      type: StaylySnackBarType.error,
    );
  }

  String? _validateName(String? value) {
    if ((value?.trim() ?? '').isEmpty) return 'Vui lòng nhập họ và tên';
    return null;
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Vui lòng nhập email';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Email không hợp lệ';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    if ((value?.trim() ?? '').isEmpty) return 'Vui lòng nhập số điện thoại';
    return null;
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Vui lòng nhập mật khẩu';
    if (password.length < 8 ||
        !RegExp(r'[a-z]').hasMatch(password) ||
        !RegExp(r'[A-Z]').hasMatch(password) ||
        !RegExp(r'[0-9]').hasMatch(password) ||
        !RegExp(r'[^A-Za-z0-9]').hasMatch(password)) {
      return 'Cần ít nhất 8 ký tự gồm chữ hoa, thường, số và ký tự đặc biệt';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if ((value ?? '').isEmpty) return 'Vui lòng xác nhận mật khẩu';
    if (value != _passwordController.text) {
      return 'Mật khẩu xác nhận không khớp';
    }
    return null;
  }

  void _goToLogin() {
    final transitioned = context.read<AuthProvider>().openLoginFromRegister();
    if (!transitioned) {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.select<AuthProvider, bool>(
      (provider) => provider.isLoading,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StaylyAppBar(
        title: 'Tạo tài khoản',
        leading: IconButton(
          tooltip: 'Quay lại đăng nhập',
          onPressed: isLoading ? null : _goToLogin,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: StaylyBrandLoadingOverlay(
        visible: isLoading,
        message: 'Đang tạo tài khoản Stayly...',
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const StaylyBrandHeader(
                      logoSize: 68,
                      borderRadius: 18,
                      subtitle: 'Đồng hành cùng mọi chuyến đi',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.xlAll,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _RegisterHeading(),
                            const SizedBox(height: AppSpacing.lg),
                            TextFormField(
                              controller: _nameController,
                              enabled: !isLoading,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Họ và tên',
                                prefixIcon: Icon(Icons.person_outline_rounded),
                              ),
                              validator: _validateName,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            TextFormField(
                              controller: _emailController,
                              enabled: !isLoading,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                hintText: 'ten@example.com',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                              validator: _validateEmail,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            TextFormField(
                              controller: _phoneController,
                              enabled: !isLoading,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Số điện thoại',
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                              validator: _validatePhone,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            _PasswordField(
                              controller: _passwordController,
                              label: 'Mật khẩu',
                              helperText:
                                  'Tối thiểu 8 ký tự: chữ hoa, thường, số và ký tự đặc biệt',
                              icon: Icons.lock_outline_rounded,
                              textInputAction: TextInputAction.next,
                              obscured: _obscurePassword,
                              isLoading: isLoading,
                              onToggleObscured: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              validator: _validatePassword,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            _PasswordField(
                              controller: _confirmPasswordController,
                              label: 'Xác nhận mật khẩu',
                              icon: Icons.lock_reset_outlined,
                              textInputAction: TextInputAction.done,
                              obscured: _obscureConfirmPassword,
                              isLoading: isLoading,
                              onToggleObscured: () => setState(
                                () => _obscureConfirmPassword =
                                    !_obscureConfirmPassword,
                              ),
                              validator: _validateConfirmPassword,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            _BirthDayFormField(
                              birthDay: _birthDay,
                              isLoading: isLoading,
                              onPicked: (selected) =>
                                  setState(() => _birthDay = selected),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            _GenderDropdown(
                              gender: _gender,
                              isLoading: isLoading,
                              onChanged: (value) =>
                                  setState(() => _gender = value),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            _RegisterActions(
                              isLoading: isLoading,
                              onRegister: _register,
                              onGoToLogin: _goToLogin,
                            ),
                          ],
                        ),
                      ),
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

class _RegisterHeading extends StatelessWidget {
  const _RegisterHeading();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Bắt đầu hành trình cùng Stayly',
          textAlign: TextAlign.center,
          style: AppTypography.heading2,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Điền thông tin cơ bản để tạo tài khoản đặt phòng',
          textAlign: TextAlign.center,
          style: AppTypography.body.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    this.helperText,
    required this.icon,
    required this.textInputAction,
    required this.obscured,
    required this.isLoading,
    required this.onToggleObscured,
    required this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String? helperText;
  final IconData icon;
  final TextInputAction textInputAction;
  final bool obscured;
  final bool isLoading;
  final VoidCallback onToggleObscured;
  final FormFieldValidator<String> validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: !isLoading,
      obscureText: obscured,
      textInputAction: textInputAction,
      decoration: InputDecoration(
        labelText: label,
        helperText: helperText,
        helperMaxLines: 2,
        prefixIcon: Icon(icon),
        suffixIcon: IconButton(
          tooltip: obscured ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
          onPressed: isLoading ? null : onToggleObscured,
          icon: Icon(
            obscured
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
        ),
      ),
      validator: validator,
    );
  }
}

class _BirthDayFormField extends StatelessWidget {
  const _BirthDayFormField({
    required this.birthDay,
    required this.isLoading,
    required this.onPicked,
  });

  final DateTime? birthDay;
  final bool isLoading;
  final ValueChanged<DateTime> onPicked;

  @override
  Widget build(BuildContext context) {
    return FormField<DateTime>(
      validator: (_) => birthDay == null ? 'Vui lòng chọn ngày sinh' : null,
      builder: (field) => InkWell(
        borderRadius: AppRadius.mdAll,
        onTap: isLoading
            ? null
            : () async {
                final now = DateTime.now();
                final selected = await showDatePicker(
                  context: context,
                  locale: const Locale('vi', 'VN'),
                  initialDate: birthDay ?? DateTime(now.year - 18),
                  firstDate: DateTime(1900),
                  lastDate: now,
                );
                if (selected == null || !context.mounted) {
                  return;
                }
                onPicked(selected);
                field.didChange(selected);
              },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Ngày sinh',
            prefixIcon: const Icon(Icons.cake_outlined),
            errorText: field.errorText,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                birthDay == null ? 'Chọn ngày sinh' : formatViDate(birthDay!),
                style: AppTypography.body.copyWith(
                  color: birthDay == null
                      ? AppColors.textSecondary
                      : AppColors.textPrimary,
                ),
              ),
              const Icon(
                Icons.calendar_month_outlined,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GenderDropdown extends StatelessWidget {
  const _GenderDropdown({
    required this.gender,
    required this.isLoading,
    required this.onChanged,
  });

  /// `true` = Nam, `false` = Nữ.
  final bool gender;
  final bool isLoading;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<bool>(
      initialValue: gender,
      decoration: const InputDecoration(
        labelText: 'Giới tính',
        prefixIcon: Icon(Icons.wc_outlined),
      ),
      items: const [
        DropdownMenuItem(value: true, child: Text('Nam')),
        DropdownMenuItem(value: false, child: Text('Nữ')),
      ],
      onChanged: isLoading ? null : (value) => onChanged(value!),
    );
  }
}

class _RegisterActions extends StatelessWidget {
  const _RegisterActions({
    required this.isLoading,
    required this.onRegister,
    required this.onGoToLogin,
  });

  final bool isLoading;
  final VoidCallback onRegister;
  final VoidCallback onGoToLogin;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: isLoading ? null : onRegister,
          child: isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.surface,
                  ),
                )
              : const Text('Đăng ký'),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          onPressed: isLoading ? null : onGoToLogin,
          child: const Text('Đã có tài khoản? Đăng nhập'),
        ),
      ],
    );
  }
}
