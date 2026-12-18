import 'package:app_stayly/models/location/location_model.dart';

const String _vietnameseCharMapFrom =
    'àáạảãâầấậẩẫăằắặẳẵ'
    'èéẹẻẽêềếệểễ'
    'ìíịỉĩ'
    'òóọỏõôồốộổỗơờớợởỡ'
    'ùúụủũưừứựửữ'
    'ỳýỵỷỹ'
    'đ';

const String _vietnameseCharMapTo =
    'aaaaaaaaaaaaaaaaa'
    'eeeeeeeeeee'
    'iiiii'
    'ooooooooooooooooo'
    'uuuuuuuuuuu'
    'yyyyy'
    'd';

final RegExp _combiningMarksRegex = RegExp(r'[\u0300-\u036f]');
final RegExp _punctuationRegex = RegExp(
  r'''[,.\-_/\\()\[\]{}|:;'"!?@#%^&*+=~`]+''',
);
final RegExp _whitespaceRegex = RegExp(r'\s+');

/// Chuẩn hóa chuỗi tiếng Việt về chữ thường không dấu (`đ/Đ → d`), bỏ dấu câu và gom khoảng trắng.
String normalizeVietnameseSearchText(String? input) {
  if (input == null) return '';
  final lower = input.trim().toLowerCase();
  if (lower.isEmpty) return '';

  final buffer = StringBuffer();
  for (var i = 0; i < lower.length; i++) {
    final ch = lower[i];
    final idx = _vietnameseCharMapFrom.indexOf(ch);
    buffer.write(idx >= 0 ? _vietnameseCharMapTo[idx] : ch);
  }

  return buffer
      .toString()
      .replaceAll(_combiningMarksRegex, '')
      .replaceAll(_punctuationRegex, ' ')
      .replaceAll(_whitespaceRegex, ' ')
      .trim();
}

List<String> tokenizeVietnameseSearch(String? input) {
  final normalized = normalizeVietnameseSearchText(input);
  if (normalized.isEmpty) return const [];
  final seen = <String>{};
  final tokens = <String>[];
  for (final part in normalized.split(' ')) {
    if (part.isNotEmpty && seen.add(part)) {
      tokens.add(part);
    }
  }
  return List<String>.unmodifiable(tokens);
}

bool matchesAllVietnameseTokens(String? query, Iterable<String?> fields) {
  final tokens = tokenizeVietnameseSearch(query);
  if (tokens.isEmpty) return true;
  final haystack = fields
      .map(normalizeVietnameseSearchText)
      .where((item) => item.isNotEmpty)
      .join(' ');
  if (haystack.isEmpty) return false;
  return tokens.every(haystack.contains);
}

int scoreLocationSearchMatch(LocationModel location, String query) {
  final normalizedQuery = normalizeVietnameseSearchText(query);
  if (normalizedQuery.isEmpty) return 1;

  final name = normalizeVietnameseSearchText(location.tenViTri);
  final province = normalizeVietnameseSearchText(location.tinhThanh);
  final country = normalizeVietnameseSearchText(location.quocGia);
  final display = normalizeVietnameseSearchText(location.tenHienThi);

  if (!matchesAllVietnameseTokens(normalizedQuery, [name, province, country])) {
    return 0;
  }

  if (name == normalizedQuery || display == normalizedQuery) return 100;
  if (province == normalizedQuery) return 95;
  if (name.startsWith(normalizedQuery)) return 90;
  if (display.startsWith(normalizedQuery)) return 85;
  if (province.startsWith(normalizedQuery)) return 80;
  if (name.contains(normalizedQuery)) return 70;
  if (province.contains(normalizedQuery)) return 60;
  if (country == normalizedQuery || country.startsWith(normalizedQuery)) {
    return 50;
  }
  final combined = [
    name,
    province,
    country,
  ].where((e) => e.isNotEmpty).join(' ');
  if (combined.contains(normalizedQuery)) return 45;
  return 35;
}
