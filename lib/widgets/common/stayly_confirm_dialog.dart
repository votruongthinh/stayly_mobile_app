import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class StaylyConfirmResult {
  const StaylyConfirmResult({required this.confirmed, this.reason = ''});

  final bool confirmed;
  final String reason;
}

class StaylyConfirmDialog {
  static Future<StaylyConfirmResult?> show(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Xác nhận',
    String cancelLabel = 'Đóng',
    bool isDestructive = false,
    Color? confirmColor,
    bool showReasonField = false,
    bool requireReason = false,
    String reasonLabel = 'Lý do',
    String reasonHint = 'Nhập lý do chi tiết...',
  }) {
    return showDialog<StaylyConfirmResult>(
      context: context,
      builder: (_) => _StaylyConfirmAlertDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        confirmColor:
            confirmColor ??
            (isDestructive ? AppColors.error : AppColors.primary),
        showReasonField: showReasonField,
        requireReason: requireReason,
        reasonLabel: reasonLabel,
        reasonHint: reasonHint,
      ),
    );
  }
}

class _StaylyConfirmAlertDialog extends StatefulWidget {
  const _StaylyConfirmAlertDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.confirmColor,
    required this.showReasonField,
    required this.requireReason,
    required this.reasonLabel,
    required this.reasonHint,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final Color confirmColor;
  final bool showReasonField;
  final bool requireReason;
  final String reasonLabel;
  final String reasonHint;

  @override
  State<_StaylyConfirmAlertDialog> createState() =>
      _StaylyConfirmAlertDialogState();
}

class _StaylyConfirmAlertDialogState extends State<_StaylyConfirmAlertDialog> {
  final TextEditingController _controller = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AlertDialog(
      title: Text(widget.title, style: textTheme.titleLarge),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.message,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (widget.showReasonField) ...[
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _controller,
                  maxLines: 3,
                  minLines: 2,
                  decoration: InputDecoration(
                    labelText: widget.reasonLabel,
                    hintText: widget.reasonHint,
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if (widget.requireReason && (value ?? '').trim().isEmpty) {
                      return 'Vui lòng nhập ${widget.reasonLabel}';
                    }
                    return null;
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(
            context,
          ).pop(const StaylyConfirmResult(confirmed: false)),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: () {
            if (widget.showReasonField &&
                !(_formKey.currentState?.validate() ?? false)) {
              return;
            }
            Navigator.of(context).pop(
              StaylyConfirmResult(
                confirmed: true,
                reason: _controller.text.trim(),
              ),
            );
          },
          style: FilledButton.styleFrom(
            backgroundColor: widget.confirmColor,
            minimumSize: const Size(0, AppSizes.compactButtonHeight),
          ),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
