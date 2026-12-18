import 'dart:convert';

import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/payment/payment_model.dart';
import 'package:app_stayly/providers/payment/payment_provider.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/payment/payment_status_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

/// Chuẩn hóa URL VietQR QuickLink: tự chuyển đuôi `.png`/`.jpg` sang `.svg`
/// vì `img.vietqr.io` trả redirect 301 (thiếu CORS trên Web) về định dạng SVG.
String normalizeVietQrImageUrl(String rawUrl) {
  final trimmed = rawUrl.trim();
  final uri = Uri.tryParse(trimmed);
  if (uri == null) return trimmed;
  if (uri.host.toLowerCase() == 'img.vietqr.io' &&
      uri.path.startsWith('/image/')) {
    final lowerPath = uri.path.toLowerCase();
    if (lowerPath.endsWith('.png') || lowerPath.endsWith('.jpg')) {
      final newPath = '${uri.path.substring(0, uri.path.length - 4)}.svg';
      return uri.replace(path: newPath).toString();
    }
    if (lowerPath.endsWith('.jpeg')) {
      final newPath = '${uri.path.substring(0, uri.path.length - 5)}.svg';
      return uri.replace(path: newPath).toString();
    }
  }
  return trimmed;
}

class _MethodMeta {
  const _MethodMeta({
    required this.code,
    required this.label,
    required this.icon,
  });

  final String code;
  final String label;
  final IconData icon;
}

const List<_MethodMeta> _selectableMockMethods = [
  _MethodMeta(
    code: 'MOCK_WALLET',
    label: 'Ví điện tử',
    icon: Icons.account_balance_wallet_outlined,
  ),
  _MethodMeta(
    code: 'MOCK_BANK',
    label: 'Chuyển khoản ngân hàng',
    icon: Icons.account_balance_outlined,
  ),
];

_MethodMeta? _methodMetaOf(String code) {
  for (final item in _selectableMockMethods) {
    if (item.code == code) return item;
  }
  return null;
}

Future<String?> showChangePaymentMethodSheet(
  BuildContext context, {
  required String currentMethod,
}) async {
  final picked = await showModalBottomSheet<String>(
    context: context,
    // 4 lựa chọn kèm dòng phụ cao hơn giới hạn 9/16 mặc định: cho sheet cao theo nội dung, cuộn khi màn thấp.
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Chọn cách thanh toán', style: AppTypography.heading3),
            const SizedBox(height: 4),
            Text(
              'Phiên hiện tại sẽ được thay bằng phiên mới. Thời gian giữ chỗ không thay đổi.',
              style: AppTypography.caption,
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final item in _selectableMockMethods)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  item.icon,
                  color: item.code == currentMethod
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
                title: Text(item.label, style: AppTypography.body),
                subtitle: Text(
                  'Demo – không trừ tiền thật',
                  style: AppTypography.caption,
                ),
                trailing: item.code == currentMethod
                    ? Text(
                        'Đang dùng',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(sheetContext).pop(item.code),
              ),
          ],
        ),
      ),
    ),
  );
  return picked == null || picked == currentMethod ? null : picked;
}

class MockPaymentCard extends StatelessWidget {
  const MockPaymentCard({
    super.key,
    required this.payment,
    required this.amount,
    required this.isBusy,
    required this.onFailPayment,
    required this.onChangeMethod,
    this.isExpired = false,
    this.activeAction,
  });

  final PaymentModel payment;
  final double amount;
  final bool isBusy;
  final VoidCallback onFailPayment;

  final VoidCallback onChangeMethod;
  final bool isExpired;
  final String? activeAction;

  String _buildExpiryCountdownText(DateTime? expiredAt) {
    if (expiredAt == null) return 'Phiên đang mở';
    final remaining = expiredAt.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      return 'Đã hết hạn giữ chỗ';
    }
    final mins = remaining.inMinutes.toString().padLeft(2, '0');
    final secs = (remaining.inSeconds % 60).toString().padLeft(2, '0');
    return 'Còn $mins:$secs · hết lúc ${formatViTime(expiredAt)}';
  }

  Future<void> _copyToClipboard(
    BuildContext context,
    String value, {
    required String feedbackMessage,
  }) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showStaylySnackBar(feedbackMessage, duration: const Duration(seconds: 2));
  }

  @override
  Widget build(BuildContext context) {
    final expiryText = _buildExpiryCountdownText(payment.expiredAt);
    final isMockBank = payment.normalizedMethod == 'MOCK_BANK';
    final transferContent =
        payment.noiDungChuyenKhoan ??
        (payment.datPhongId > 0
            ? 'STAYLY DP${payment.datPhongId}'
            : (payment.orderId ?? ''));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.25),
          width: 1.2,
        ),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStatusRow(expiryText),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: Column(
              children: [
                Text(
                  'Số tiền thanh toán',
                  style: AppTypography.caption.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formatVnd(amount),
                    style: AppTypography.heading1.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 28),
          if (isMockBank) ...[
            _VietQrBankTransferSection(
              qrCodeUrl: payment.qrCodeUrl,
              amount: amount,
              transferContent: transferContent,
              onCopyContent: transferContent.isNotEmpty
                  ? () => _copyToClipboard(
                      context,
                      transferContent,
                      feedbackMessage: 'Đã sao chép nội dung chuyển khoản',
                    )
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          _buildMethodRow(),
          const SizedBox(height: 4),
          Text(
            'Chế độ demo: giao dịch mô phỏng, không trừ tiền thật.',
            style: AppTypography.caption,
          ),
          const SizedBox(height: AppSpacing.md),
          _buildActions(),
        ],
      ),
    );
  }

  Widget _buildStatusRow(String expiryText) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs + 2,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: AppRadius.smAll,
            ),
            child: Text(
              'Đang chờ thanh toán',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            expiryText,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMethodRow() {
    return Row(
      children: [
        Icon(
          _methodMetaOf(payment.normalizedMethod)?.icon ??
              Icons.payments_outlined,
          size: 18,
          color: AppColors.primary,
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text.rich(
            TextSpan(
              text: 'Cách thanh toán: ',
              children: [
                TextSpan(
                  text: payment.methodLabel,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            style: AppTypography.body.copyWith(fontSize: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildActions() {
    final isLocked = isBusy || isExpired || payment.isExpiredClient;
    final isFailing =
        isBusy && (activeAction == null || activeAction == 'fail');
    final isChangingMethod =
        isBusy && (activeAction == null || activeAction == 'retry');

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        OutlinedButton.icon(
          onPressed: isLocked ? null : onFailPayment,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.error,
            side: BorderSide(color: AppColors.error.withValues(alpha: 0.45)),
          ),
          icon: isFailing
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.error,
                  ),
                )
              : const Icon(Icons.report_problem_outlined, size: 17),
          label: Text(isFailing ? 'Đang gửi...' : 'Báo lỗi giao dịch'),
        ),
        TextButton.icon(
          onPressed: isLocked ? null : onChangeMethod,
          style: TextButton.styleFrom(foregroundColor: AppColors.primary),
          icon: isChangingMethod
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.swap_horiz_rounded, size: 17),
          label: Text(isChangingMethod ? 'Đang đổi...' : 'Đổi cách thanh toán'),
        ),
      ],
    );
  }
}

class MockPaymentRetryCard extends StatelessWidget {
  const MockPaymentRetryCard({
    super.key,
    required this.payment,
    required this.selectedMethod,
    required this.statusLabel,
    required this.errorMessage,
    required this.isBusy,
    required this.onSelectMethod,
    required this.onRetryPayment,
  });

  final PaymentModel? payment;
  final String selectedMethod;
  final String statusLabel;
  final String? errorMessage;
  final bool isBusy;
  final ValueChanged<String> onSelectMethod;
  final VoidCallback onRetryPayment;

  @override
  Widget build(BuildContext context) {
    final isFailed = payment?.isFailed == true;
    final hasPayment = payment != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isFailed ? AppColors.errorTint : AppColors.warningTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isFailed ? Icons.error_outline_rounded : Icons.replay_rounded,
                  color: isFailed ? AppColors.error : AppColors.warning,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      !hasPayment
                          ? 'Chưa có phiên thanh toán đang mở'
                          : isFailed
                          ? 'Thanh toán không thành công'
                          : 'Phiên thanh toán đã hủy / hết hạn',
                      style: AppTypography.bodyLarge.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (statusLabel.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        statusLabel,
                        style: AppTypography.caption.copyWith(fontSize: 12.5),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (payment?.hasGhiChu == true || errorMessage != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              errorMessage ?? payment!.ghiChu!,
              style: AppTypography.body.copyWith(
                fontSize: 13.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            'Chọn hình thức thanh toán mới',
            style: AppTypography.body.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          _MockMethodSelector(
            selectedMethod: selectedMethod,
            isBusy: isBusy,
            onSelect: onSelectMethod,
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: isBusy ? null : onRetryPayment,
              icon: isBusy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.refresh_rounded, size: 19),
              label: Text(
                isBusy
                    ? 'Đang tạo phiên...'
                    : (hasPayment
                          ? 'Thử thanh toán lại'
                          : 'Tạo phiên thanh toán mới'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VietQrBankTransferSection extends StatelessWidget {
  const _VietQrBankTransferSection({
    required this.qrCodeUrl,
    required this.amount,
    required this.transferContent,
    required this.onCopyContent,
  });

  final String? qrCodeUrl;
  final double amount;
  final String transferContent;
  final VoidCallback? onCopyContent;

  @override
  Widget build(BuildContext context) {
    final trimmedUrl = qrCodeUrl?.trim();
    final hasQrUrl = trimmedUrl != null && trimmedUrl.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.qr_code_2_rounded,
                size: 20,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Chuyển khoản VietQR',
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: Container(
              width: 240,
              height: 284,
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: AppColors.border),
              ),
              child: hasQrUrl
                  ? ClipRRect(
                      borderRadius: AppRadius.smAll,
                      child: _VietQrImage(imageUrl: trimmedUrl),
                    )
                  : const _VietQrPlaceholder(
                      isLoading: false,
                      message:
                          'Chưa cấu hình ảnh QR trên máy chủ.\nVui lòng dùng nội dung chuyển khoản bên dưới.',
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          PaymentInfoRow(
            label: 'Số tiền chuyển khoản',
            value: formatVnd(amount),
          ),
          const SizedBox(height: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs + 2,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.smAll,
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nội dung chuyển khoản',
                        style: AppTypography.caption.copyWith(fontSize: 12),
                      ),
                      const SizedBox(height: 2),
                      SelectableText(
                        transferContent,
                        style: AppTypography.body.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                OutlinedButton.icon(
                  onPressed: onCopyContent,
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Copy'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ParsedVietQrSvg {
  const _ParsedVietQrSvg({
    required this.vectorSvg,
    this.backgroundFrameBytes,
    this.aspectRatio = 540 / 640,
  });

  final String vectorSvg;
  final Uint8List? backgroundFrameBytes;
  final double aspectRatio;
}

/// Tách khung ảnh nền base64 PNG (nếu có) khỏi SVG của VietQR và giữ phần vector
/// QR `<path>` + `<text>` thuần để hiển thị ổn định trên Android, iOS và Web.
_ParsedVietQrSvg _parseVietQrSvg(String rawSvg) {
  double aspectRatio = 540 / 640;
  final viewBoxMatch = RegExp(
    r'''viewBox\s*=\s*["']\s*[\d.-]+\s+[\d.-]+\s+([\d.]+)\s+([\d.]+)\s*["']''',
    caseSensitive: false,
  ).firstMatch(rawSvg);
  if (viewBoxMatch != null) {
    final w = double.tryParse(viewBoxMatch.group(1) ?? '');
    final h = double.tryParse(viewBoxMatch.group(2) ?? '');
    if (w != null && h != null && w > 0 && h > 0) {
      aspectRatio = w / h;
    }
  }

  Uint8List? frameBytes;
  final bgImageRegex = RegExp(
    r'''<image\b[^>]*\bx\s*=\s*["']0["'][^>]*\by\s*=\s*["']0["'][^>]*\b(?:xlink:)?href\s*=\s*["']data:image\/[^;]+;base64,([A-Za-z0-9+/=\s]+)["'][^>]*\/?>''',
    caseSensitive: false,
  );
  final bgMatch = bgImageRegex.firstMatch(rawSvg);
  if (bgMatch != null) {
    final b64 = (bgMatch.group(1) ?? '').replaceAll(RegExp(r'\s+'), '');
    if (b64.isNotEmpty) {
      try {
        frameBytes = base64Decode(b64);
      } catch (_) {
        frameBytes = null;
      }
    }
  }

  var cleaned = rawSvg;
  cleaned = cleaned.replaceAll(
    RegExp(
      r'''<rect\b[^>]*\/?>\s*<image\b[^>]*\bid\s*=\s*["']vietqr-logo["'][^>]*\/?>''',
      caseSensitive: false,
    ),
    '',
  );
  cleaned = cleaned.replaceAll(
    RegExp(r'''<image\b[^>]*\/?>''', caseSensitive: false),
    '',
  );
  if (frameBytes != null) {
    cleaned = cleaned.replaceFirst(
      RegExp(
        r'''<rect\b(?![^>]*\bx=)[^>]*width\s*=\s*["']540["'][^>]*height\s*=\s*["']640["'][^>]*\/?>''',
        caseSensitive: false,
      ),
      '',
    );
  }

  return _ParsedVietQrSvg(
    vectorSvg: cleaned,
    backgroundFrameBytes: frameBytes,
    aspectRatio: aspectRatio,
  );
}

class _VietQrImage extends StatefulWidget {
  const _VietQrImage({required this.imageUrl});

  final String imageUrl;

  @override
  State<_VietQrImage> createState() => _VietQrImageState();
}

class _VietQrImageState extends State<_VietQrImage> {
  bool _isLoading = true;
  bool _hasError = false;
  _ParsedVietQrSvg? _parsedSvg;
  Uint8List? _rasterBytes;
  int _requestToken = 0;

  @override
  void initState() {
    super.initState();
    _loadQrImage();
  }

  @override
  void didUpdateWidget(covariant _VietQrImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _loadQrImage();
    }
  }

  Future<void> _loadQrImage() async {
    final token = ++_requestToken;
    final normalizedUrl = normalizeVietQrImageUrl(widget.imageUrl);
    // Tải ảnh qua Provider → Service (widget không gọi HTTP trực tiếp).
    final paymentProvider = context.read<PaymentProvider>();

    if (mounted) {
      setState(() {
        _isLoading = true;
        _hasError = false;
      });
    }

    try {
      final result = await paymentProvider.fetchVietQrImage(normalizedUrl);
      if (!mounted || token != _requestToken) return;

      if (result == null) {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _parsedSvg = null;
          _rasterBytes = null;
        });
        return;
      }

      if (result.isSvg) {
        final svgText = utf8.decode(result.bytes, allowMalformed: true);
        if (!svgText.contains('<svg')) {
          setState(() {
            _isLoading = false;
            _hasError = true;
            _parsedSvg = null;
            _rasterBytes = null;
          });
          return;
        }
        final parsed = _parseVietQrSvg(svgText);
        setState(() {
          _isLoading = false;
          _hasError = false;
          _parsedSvg = parsed;
          _rasterBytes = null;
        });
        return;
      }

      setState(() {
        _isLoading = false;
        _hasError = false;
        _parsedSvg = null;
        _rasterBytes = result.bytes;
      });
    } catch (_) {
      if (!mounted || token != _requestToken) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
        _parsedSvg = null;
        _rasterBytes = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const _VietQrPlaceholder(
        isLoading: true,
        message: 'Đang tải mã QR VietQR...',
      );
    }

    if (_hasError) {
      return _VietQrPlaceholder(
        isLoading: false,
        message:
            'Không thể tải ảnh QR.\nVui lòng dùng nội dung chuyển khoản bên dưới.',
        onRetry: _loadQrImage,
      );
    }

    if (_parsedSvg != null) {
      final parsed = _parsedSvg!;
      final svgWidget = SvgPicture.string(
        parsed.vectorSvg,
        fit: BoxFit.contain,
        width: double.infinity,
        height: double.infinity,
        placeholderBuilder: (_) => const SizedBox.shrink(),
      );
      if (parsed.backgroundFrameBytes != null) {
        return Center(
          child: AspectRatio(
            aspectRatio: parsed.aspectRatio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.memory(
                  parsed.backgroundFrameBytes!,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
                svgWidget,
              ],
            ),
          ),
        );
      }
      return svgWidget;
    }

    if (_rasterBytes != null) {
      return Image.memory(
        _rasterBytes!,
        fit: BoxFit.contain,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) => _VietQrPlaceholder(
          isLoading: false,
          message:
              'Không thể tải ảnh QR.\nVui lòng dùng nội dung chuyển khoản bên dưới.',
          onRetry: _loadQrImage,
        ),
      );
    }

    return _VietQrPlaceholder(
      isLoading: false,
      message:
          'Không thể tải ảnh QR.\nVui lòng dùng nội dung chuyển khoản bên dưới.',
      onRetry: _loadQrImage,
    );
  }
}

class _VietQrPlaceholder extends StatelessWidget {
  const _VietQrPlaceholder({
    required this.isLoading,
    required this.message,
    this.onRetry,
  });

  final bool isLoading;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading)
              const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              )
            else
              const Icon(
                Icons.qr_code_scanner_outlined,
                size: 36,
                color: AppColors.textSecondary,
              ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(fontSize: 12, height: 1.35),
            ),
            if (!isLoading && onRetry != null) ...[
              const SizedBox(height: AppSpacing.xs),
              TextButton.icon(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: AppColors.primary,
                ),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Thử tải lại'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MockMethodSelector extends StatelessWidget {
  const _MockMethodSelector({
    required this.selectedMethod,
    required this.isBusy,
    required this.onSelect,
  });

  final String selectedMethod;
  final bool isBusy;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final normalizedSelected = normalizeMockPaymentMethod(selectedMethod);
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: _selectableMockMethods
          .map((item) {
            final isSelected = normalizedSelected == item.code;
            return ChoiceChip(
              selected: isSelected,
              onSelected: isBusy ? null : (_) => onSelect(item.code),
              avatar: Icon(
                item.icon,
                size: 16,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
              ),
              label: Text(item.label),
              labelStyle: AppTypography.caption.copyWith(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppColors.primary : AppColors.textPrimary,
              ),
              selectedColor: AppColors.primaryTint,
              backgroundColor: AppColors.background,
              side: BorderSide(
                color: isSelected ? AppColors.primary : AppColors.border,
              ),
              showCheckmark: false,
            );
          })
          .toList(growable: false),
    );
  }
}

class PaymentBookingSummaryCard extends StatelessWidget {
  const PaymentBookingSummaryCard({
    super.key,
    required this.booking,
    this.draft,
  });

  final PaymentBookingSummary booking;
  final BookingDraft? draft;

  @override
  Widget build(BuildContext context) {
    final address = draft?.roomAddress?.trim();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StaylyNetworkImage(
                imageUrl: draft?.roomImageUrl,
                width: 72,
                height: 72,
                borderRadius: AppRadius.mdAll,
                backgroundColor: AppColors.primaryTint,
                fallbackIcon: Icons.bed_rounded,
                fallbackIconSize: 30,
                semanticLabel: booking.tenPhong,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.tenPhong,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyLarge.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (address != null && address.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        address,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(fontSize: 12.5),
                      ),
                    ],
                    if (draft != null || booking.soLuongKhach != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        '${draft?.guestSummaryText ?? booking.guestSummaryText} · ${booking.soDem} đêm',
                        style: AppTypography.caption.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          if ((booking.roomTypeSummaryText ?? draft?.roomTypeSummaryText) !=
              null) ...[
            PaymentInfoRow(
              label: 'Hạng phòng',
              value: booking.roomTypeSummaryText ?? draft!.roomTypeSummaryText!,
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          PaymentInfoRow(
            label: 'Nhận phòng',
            value: formatViDateTime(booking.ngayDen),
          ),
          const SizedBox(height: AppSpacing.xs),
          PaymentInfoRow(
            label: 'Trả phòng',
            value: formatViDateTime(booking.ngayDi),
          ),
          const SizedBox(height: AppSpacing.xs),
          PaymentInfoRow(
            label: 'Số đêm lưu trú',
            value: '${booking.soDem} đêm',
          ),
          if ((booking.giaDonVi ?? draft?.nightlyPrice ?? 0) > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            PaymentInfoRow(
              label: 'Đơn giá / đêm',
              value: formatVnd(
                (booking.giaDonVi != null && booking.giaDonVi! > 0)
                    ? booking.giaDonVi!
                    : draft!.nightlyPrice,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
