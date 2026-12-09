import 'entry.dart';

class Totals {
  const Totals(this.income, this.expense);
  final int income;
  final int expense;
  int get balance => income - expense;
}

Totals totalsOf(Iterable<Entry> entries) {
  var income = 0;
  var expense = 0;
  for (final e in entries) {
    if (e.isIncome) {
      income += e.amount;
    } else {
      expense += e.amount;
    }
  }
  return Totals(income, expense);
}

Totals totalsForMonth(Iterable<Entry> entries, int year, int month) => totalsOf(
      entries.where((e) => e.date.year == year && e.date.month == month),
    );

/// Айдағы ҳәр күн ушын (күн саны -> суммалар).
Map<int, Totals> dailyTotals(Iterable<Entry> entries, int year, int month) {
  final inc = <int, int>{};
  final exp = <int, int>{};
  for (final e in entries) {
    if (e.date.year != year || e.date.month != month) continue;
    final map = e.isIncome ? inc : exp;
    map[e.date.day] = (map[e.date.day] ?? 0) + e.amount;
  }
  final days = {...inc.keys, ...exp.keys};
  return {for (final d in days) d: Totals(inc[d] ?? 0, exp[d] ?? 0)};
}

const int goalAmount = 1000000000;

/// 0..1 аралығында.
double progressFraction(int balance) {
  if (balance <= 0) return 0;
  return (balance / goalAmount).clamp(0.0, 1.0).toDouble();
}

/// Толған бөлектиң узынлығы (px). Қалдық оң болса кеминде 6 px.
double progressFillWidth(double totalWidth, int balance) {
  if (balance <= 0) return 0;
  final w = totalWidth * progressFraction(balance);
  final minW = totalWidth < 6 ? totalWidth : 6.0;
  return w < minW ? minW : w;
}
