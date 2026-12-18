/// Định dạng tiền tệ VNĐ đầy đủ (`1.500.000 VNĐ`) không phụ thuộc khởi tạo locale.
String formatVnd(num amount, {bool includeSpaceBeforeSymbol = true}) {
  final rounded = amount.round();
  final isNegative = rounded < 0;
  final digits = rounded.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  final separator = includeSpaceBeforeSymbol ? ' ' : '';
  return '${isNegative ? '-' : ''}$buffer${separator}VNĐ';
}

String formatCompactVnd(num amount) {
  final abs = amount.abs();
  final prefix = amount < 0 ? '-' : '';
  if (abs >= 1000000000) {
    final val = (abs / 1000000000).toStringAsFixed(1).replaceAll('.', ',');
    return '$prefix${val.endsWith(',0') ? val.substring(0, val.length - 2) : val}B';
  }
  if (abs >= 1000000) {
    final val = (abs / 1000000).toStringAsFixed(1).replaceAll('.', ',');
    return '$prefix${val.endsWith(',0') ? val.substring(0, val.length - 2) : val}M';
  }
  if (abs >= 1000) {
    final val = (abs / 1000).round();
    return '$prefix${val}k';
  }
  return '${amount.round()} VNĐ';
}

String formatAccommodationTypeLabel({
  String? rawName,
  int? categoryId,
  String fallback = 'Stay',
}) {
  final trimmed = rawName?.trim() ?? '';
  if (trimmed.isNotEmpty) {
    switch (trimmed.toLowerCase()) {
      case 'hotel':
      case 'khách sạn':
        return 'Hotel';
      case 'apartment':
      case 'căn hộ':
        return 'Apartment';
      case 'house':
      case 'nhà riêng':
      case 'nhà nguyên căn':
        return 'House';
      case 'homestay':
      case 'nhà dân':
        return 'Homestay';
      case 'villa':
      case 'biệt thự':
        return 'Villa';
      case 'resort':
      case 'khu nghỉ dưỡng':
      case 'nghỉ dưỡng':
        return 'Resort';
      default:
        return trimmed;
    }
  }
  switch (categoryId) {
    case 1:
      return 'Apartment';
    case 2:
      return 'House';
    case 3:
      return 'Villa';
    case 4:
      return 'Hotel';
    case 5:
      return 'Homestay';
    case 6:
      return 'Resort';
    default:
      return fallback;
  }
}

/// Quy đổi mốc thời gian về múi giờ Việt Nam (UTC+7) đồng nhất với Backend (`Asia/Bangkok`).
DateTime toVietnamTime(DateTime value) {
  final utc = value.toUtc().add(const Duration(hours: 7));
  return DateTime.utc(
    utc.year,
    utc.month,
    utc.day,
    utc.hour,
    utc.minute,
    utc.second,
    utc.millisecond,
    utc.microsecond,
  );
}

String formatViDate(DateTime date) {
  final local = date.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  return '$day/$month/${local.year}';
}

String formatViTime(DateTime date) {
  final local = date.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String formatViDateTime(DateTime date) {
  final local = date.toLocal();
  return '${formatViDate(local)} ${formatViTime(local)}';
}

String formatViHeaderDate(DateTime date) {
  final local = date.toLocal();
  const weekdays = <int, String>{
    DateTime.monday: 'Thứ 2',
    DateTime.tuesday: 'Thứ 3',
    DateTime.wednesday: 'Thứ 4',
    DateTime.thursday: 'Thứ 5',
    DateTime.friday: 'Thứ 6',
    DateTime.saturday: 'Thứ 7',
    DateTime.sunday: 'Chủ nhật',
  };
  final dayLabel = weekdays[local.weekday] ?? '';
  return '$dayLabel, ${formatViDate(local)}';
}
