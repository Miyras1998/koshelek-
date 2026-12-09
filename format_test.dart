import 'package:bir_million_hamiyan/core/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('мың топарлары', () {
    expect(groupDigits(1490000), '1 490 000');
    expect(groupDigits(45000), '45 000');
    expect(groupDigits(0), '0');
    expect(groupDigits(1000000000), '1 000 000 000');
  });

  test('терис қалдық', () {
    expect(money(-120000), '\u2212120 000');
    expect(expenseText(45000), '\u221245 000');
    expect(incomeText(550000), '+550 000');
  });

  test('мың сумда', () {
    expect(inThousands(95000), '95');
    expect(inThousands(3000000), '3000');
    expect(inThousands(500), '0,5');
    expect(inThousands(1500), '1,5');
  });

  test('күн жазылыўы', () {
    expect(dayLabel(DateTime(2026, 11, 5)), '5-ноябрь');
    expect(weekdayName(DateTime(2026, 11, 5)), 'Бейсенбі');
    expect(weekdayName(DateTime(2026, 11, 27)), 'Жума');
    expect(timeText(DateTime(2026, 11, 5, 9, 10)), '09:10');
  });
}
