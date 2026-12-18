import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/widgets/comment/review_rating_bar.dart';
import 'package:flutter/material.dart';

class CommentForm extends StatefulWidget {
  const CommentForm({
    super.key,
    required this.isSubmitting,
    required this.onSubmit,
    this.initialContent = '',
    this.initialRating = 5,
    this.submitLabel = 'Gửi đánh giá',
    this.onCancel,
  });

  final bool isSubmitting;
  final Future<bool> Function(String content, int rating) onSubmit;
  final String initialContent;
  final int initialRating;
  final String submitLabel;
  final VoidCallback? onCancel;

  @override
  State<CommentForm> createState() => _CommentFormState();
}

class _CommentFormState extends State<CommentForm> {
  late final TextEditingController _controller;
  late int _selectedRating;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialContent);
    _selectedRating = widget.initialRating.clamp(1, 5);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() {
        _validationError = 'Vui lòng nhập nội dung đánh giá.';
      });
      return;
    }

    setState(() {
      _validationError = null;
    });

    final success = await widget.onSubmit(text, _selectedRating);
    if (success && mounted && widget.onCancel == null) {
      _controller.clear();
      setState(() {
        _selectedRating = 5;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ReviewRatingSelector(
            rating: _selectedRating,
            enabled: !widget.isSubmitting,
            starSize: 28,
            compact: true,
            onRatingChanged: (starValue) {
              setState(() {
                _selectedRating = starValue;
              });
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            enabled: !widget.isSubmitting,
            maxLines: 4,
            minLines: 2,
            maxLength: 1000,
            onChanged: (_) {
              if (_validationError != null) {
                setState(() {
                  _validationError = null;
                });
              }
            },
            decoration: InputDecoration(
              hintText: 'Chia sẻ cảm nhận của bạn...',
              hintStyle: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13.5,
              ),
              errorText: _validationError,
              filled: true,
              fillColor: AppColors.background,
              contentPadding: const EdgeInsets.all(12),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.error),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.error,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (widget.onCancel != null) ...[
                TextButton(
                  onPressed: widget.isSubmitting ? null : widget.onCancel,
                  child: const Text('Hủy'),
                ),
                const SizedBox(width: 8),
              ],
              FilledButton.icon(
                onPressed: widget.isSubmitting ? null : _handleSubmit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                ),
                icon: widget.isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 16),
                label: Text(
                  widget.submitLabel,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
