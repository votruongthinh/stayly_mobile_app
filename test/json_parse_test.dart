import 'package:app_stayly/core/utils/json_parse.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseJsonInt đọc số, chuỗi số và trả null khi không đọc được', () {
    expect(parseJsonInt(5), 5);
    expect(parseJsonInt(5.9), 5);
    expect(parseJsonInt('12'), 12);
    expect(parseJsonInt(' 12 '), 12);
    expect(parseJsonInt(null), isNull);
    expect(parseJsonInt(''), isNull);
    expect(parseJsonInt('abc'), isNull);
  });

  test('parseJsonDouble đọc số, chuỗi số và trả null khi không đọc được', () {
    expect(parseJsonDouble(5), 5.0);
    expect(parseJsonDouble('1250000.5'), 1250000.5);
    expect(parseJsonDouble(null), isNull);
    expect(parseJsonDouble('abc'), isNull);
  });
}
