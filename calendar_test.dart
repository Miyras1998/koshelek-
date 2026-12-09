import 'package:bir_million_hamiyan/core/calendar_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Ноябрь 2026: 30 күн, 1-ноябрь жексенби (7-колонка)', () {
    expect(daysInMonth(2026, 11), 30);
    expect(firstColumn(2026, 11), 6);
  });

  test('Февраль 2028 (кәбисе): 29 күн, 1-февраль сейсенби', () {
    expect(daysInMonth(2028, 2), 29);
    expect(firstColumn(2028, 2), 1);
  });

  test('кәбисе емес жыл ҳәм 31 күнли ай', () {
    expect(daysInMonth(2027, 2), 28);
    expect(daysInMonth(2026, 12), 31);
  });
}
