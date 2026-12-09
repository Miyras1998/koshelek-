import 'entry.dart';

/// Debug режими ушын: Ноябрь 2026 макетиндеги үлги дерек.
List<Entry> novemberSampleEntries() {
  const expensesK = <int, int>{
    1: 85, 2: 40, 3: 120, 4: 60, 5: 95, 6: 30, 7: 210, 8: 45, 9: 70, 10: 0,
    11: 155, 12: 50, 13: 80, 14: 35, 15: 260, 16: 90, 17: 45, 18: 65,
    19: 120, 20: 40, 21: 75, 22: 310, 23: 55, 24: 85, 25: 100, 26: 40,
    27: 150, 28: 60, 29: 95, 30: 45,
  };
  const titles = ['Азық-аўқат', 'Қатнас', 'Кийим', 'Үй шығыны'];
  final out = <Entry>[];

  Entry make(EntryType t, int day, int amount, String title, int h, int m) =>
      Entry(
        type: t,
        amount: amount,
        title: title,
        date: DateTime(2026, 11, day),
        createdAt: DateTime(2026, 11, day, h, m),
      );

  for (var d = 1; d <= 30; d++) {
    if (d == 5 || d == 27) continue; // төменде бөлек
    final a = expensesK[d]! * 1000;
    if (a > 0) out.add(make(EntryType.expense, d, a, titles[d % 4], 13, 30));
  }
  out.addAll([
    make(EntryType.income, 5, 3000000, 'Жалақы', 9, 10),
    make(EntryType.expense, 5, 60000, 'Азық-аўқат', 13, 30),
    make(EntryType.expense, 5, 35000, 'Қатнас', 18, 45),
    make(EntryType.income, 12, 400000, 'Қосымша кирим', 10, 0),
    make(EntryType.income, 20, 250000, 'Қосымша кирим', 10, 0),
    make(EntryType.income, 27, 550000, 'Қосымша кирим', 11, 20),
    make(EntryType.expense, 27, 100000, 'Кийим', 16, 5),
    make(EntryType.expense, 27, 50000, 'Азық-аўқат', 19, 40),
  ]);
  return out;
}
