import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/calendar_utils.dart';
import '../../core/colors.dart';
import '../../core/format.dart';
import '../../domain/stats.dart';
import '../providers.dart';
import '../widgets/common.dart';
import 'day_detail_screen.dart';

class MonthScreen extends ConsumerStatefulWidget {
  const MonthScreen({super.key});
  @override
  ConsumerState<MonthScreen> createState() => _MonthScreenState();
}

class _MonthScreenState extends ConsumerState<MonthScreen> {
  late DateTime _month;
  DateTime? _selected;

  @override
  void initState() {
    super.initState();
    final t = today();
    _month = DateTime(t.year, t.month);
  }

  void _shift(int delta) =>
      setState(() => _month = DateTime(_month.year, _month.month + delta));

  void _openDay(DateTime date) {
    setState(() => _selected = date);
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DayDetailScreen(date: date)),
    );
  }

  Widget _cell(int day, Map<int, Totals> daily) {
    final date = DateTime(_month.year, _month.month, day);
    final t = daily[day];
    final isToday = sameDay(date, today());
    final isSel = _selected != null && sameDay(date, _selected!);
    final borderColor = isSel
        ? AppColors.green
        : isToday
            ? AppColors.gold
            : AppColors.border;
    final inc = (t == null || t.income == 0)
        ? '—'
        : '+${inThousands(t.income)}';
    final exp = (t == null || t.expense == 0)
        ? '—'
        : '$minusSign${inThousands(t.expense)}';

    Widget line(String text, Color color) => FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(text,
              style: TextStyle(
                  fontSize: 10, fontWeight: FontWeight.w600, color: color)),
        );

    return Padding(
      padding: const EdgeInsets.all(2),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _openDay(date),
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          decoration: BoxDecoration(
            color: isToday ? AppColors.goldSoft : AppColors.card,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: borderColor, width: (isSel || isToday) ? 2 : 1),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Text('$day',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w800)),
              line(inc, t != null && t.income > 0
                  ? AppColors.greenDark
                  : AppColors.muted),
              line(exp, t != null && t.expense > 0
                  ? AppColors.redDark
                  : AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(entriesProvider);
    final y = _month.year;
    final m = _month.month;
    final totals = totalsForMonth(entries, y, m);
    final daily = dailyTotals(entries, y, m);
    final first = firstColumn(y, m);
    final days = daysInMonth(y, m);

    final cells = <Widget>[
      for (var i = 0; i < first; i++) const SizedBox(height: 64),
      for (var d = 1; d <= days; d++) _cell(d, daily),
    ];
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox(height: 64));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Ай есабы',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _shift(-1)),
            Text('${monthNames[m - 1]} $y',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _shift(1)),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
                child: StatCard(
                    label: 'Кирим',
                    value: groupDigits(totals.income),
                    color: AppColors.greenDark)),
            const SizedBox(width: 8),
            Expanded(
                child: StatCard(
                    label: 'Шығын',
                    value: groupDigits(totals.expense),
                    color: AppColors.redDark)),
            const SizedBox(width: 8),
            Expanded(
                child: StatCard(
                    label: 'Қалдық',
                    value: money(totals.balance),
                    color: AppColors.text)),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            for (var i = 1; i <= 7; i++)
              Expanded(
                child: Center(
                  child: Text('$i-күн',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (var r = 0; r < cells.length; r += 7)
          Row(
            children: [
              for (var c = 0; c < 7; c++) Expanded(child: cells[r + c]),
            ],
          ),
        const SizedBox(height: 12),
        const Center(
          child: Text('Ҳәр күнде: жоқарыда кирим, төменде шығын',
              style: TextStyle(fontSize: 12, color: AppColors.muted)),
        ),
        const SizedBox(height: 2),
        const Center(
          child: Text('Суммалар мың сумда · күнди басың',
              style: TextStyle(fontSize: 12, color: AppColors.muted)),
        ),
      ],
    );
  }
}
