/// Đọc số nguyên từ JSON: nhận số hoặc chuỗi số (MySQL Decimal/BigInt hay về dạng chuỗi).
int? parseJsonInt(dynamic value) {
  if (value is num) return value.toInt();
  if (value == null) return null;
  return int.tryParse(value.toString().trim());
}

/// Đọc số thực từ JSON: nhận số hoặc chuỗi số.
double? parseJsonDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value == null) return null;
  return double.tryParse(value.toString().trim());
}
