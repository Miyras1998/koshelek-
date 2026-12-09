import 'package:bir_million_hamiyan/domain/entry.dart';
import 'package:bir_million_hamiyan/domain/sample_data.dart';
import 'package:bir_million_hamiyan/domain/stats.dart';
import 'package:flutter_test/flutter_test.dart';

Entry e(EntryType t, int amount, DateTime d) => Entry(
    type: t, amount: amount, title: 'x', date: d, createdAt: d);

void main() {
  test('қалдық ҳәм айлық суммалар', () {
    final list = [
      e(EntryType.income, 1000, DateTime(2026, 10, 31)),
      e(EntryType.income, 500, DateTime(2026, 11, 1)),
      e(EntryType.expense, 300, DateTime(2026, 11, 2)),
    ];
    expect(totalsOf(list).balance, 1200);
    final nov = totalsForMonth(list, 2026, 11);
    expect(nov.income, 500);
    expect(nov.expense, 300);
    final daily = dailyTotals(list, 2026, 11);
    expect(daily[2]!.expense, 300);
    expect(daily.containsKey(31), false);
  });

  test('үлги дерек макетке сәйкес', () {
    final s = novemberSampleEntries();
    final t = totalsForMonth(s, 2026, 11);
    expect(t.income, 4200000);
    expect(t.expense, 2710000);
    expect(t.balance, 1490000);
    final d = dailyTotals(s, 2026, 11);
    expect(d[5]!.income, 3000000);
    expect(d[5]!.expense, 95000);
    expect(d[27]!.income, 550000);
    expect(d[27]!.expense, 150000);
    expect(d.containsKey(10), false);
  });

  test('прогресс жолағы', () {
    expect(progressFraction(0), 0);
    expect(progressFraction(-5), 0);
    expect(progressFraction(1000000000), 1);
    expect(progressFraction(2000000000), 1);
    expect(progressFillWidth(300, 0), 0);
    expect(progressFillWidth(300, -100), 0);
    expect(progressFillWidth(300, 1490000), 6); // кеминде 6 px
    expect(progressFillWidth(300, 500000000), 150);
    expect(progressFillWidth(300, 1000000000), 300);
  });
}
