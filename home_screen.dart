import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/calendar_utils.dart';
import '../../core/colors.dart';
import '../../core/format.dart';
import '../../domain/stats.dart';
import '../providers.dart';
import '../widgets/common.dart';
import 'new_entry_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _dayText(DateTime d) {
    final t = today();
    if (sameDay(d, t)) return 'Бүгин';
    if (sameDay(d, t.subtract(const Duration(days: 1)))) return 'Кеше';
    return dayLabel(d);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(entriesProvider);
    final name = ref.watch(nameProvider) ?? '';
    final all = totalsOf(entries);
    final now = today();
    final month = totalsForMonth(entries, now.year, now.month);
    final recent = entries.take(4).toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Сәлем, $name',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('Бүгинги жазыўларды умытпа',
            style: TextStyle(fontSize: 14, color: AppColors.muted)),
        const SizedBox(height: 20),
        _BalanceCard(balance: all.balance),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StatCard(
                label: 'Усы ай кирими',
                value: incomeText(month.income),
                color: AppColors.greenDark,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                label: 'Усы ай шығыны',
                value: expenseText(month.expense),
                color: AppColors.redDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Text('Соңғы жазыўлар',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        if (recent.isEmpty)
          const AppCard(
            padding: EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            child: Center(
              child: Text('Биринши жазыўды қосың',
                  style: TextStyle(fontSize: 15, color: AppColors.muted)),
            ),
          )
        else
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < recent.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: AppColors.border),
                  EntryTile(
                    entry: recent[i],
                    subtitle: _dayText(recent[i].date),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        fullscreenDialog: true,
                        builder: (_) => NewEntryScreen(editing: recent[i]),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        if (kDebugMode) ...[
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => ref.read(entriesProvider.notifier).addSample(),
            child: const Text('Үлги дерек қосыў (debug)'),
          ),
        ],
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance});
  final int balance;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.green,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('1 миллиардқа жол',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.goldSoft)),
          const SizedBox(height: 16),
          const Text('Қалдығыңыз',
              style: TextStyle(fontSize: 13, color: Colors.white)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(money(balance),
                    style: const TextStyle(
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        color: Colors.white)),
                const SizedBox(width: 8),
                const Text('сум',
                    style: TextStyle(fontSize: 18, color: Colors.white)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, c) {
              final fill = progressFillWidth(c.maxWidth, balance);
              return ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 10,
                  width: c.maxWidth,
                  child: Stack(
                    children: [
                      Container(color: AppColors.trackOnGreen),
                      Container(width: fill, color: Colors.white),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('0', style: TextStyle(fontSize: 12, color: Colors.white)),
              Text('1 миллиард',
                  style: TextStyle(fontSize: 12, color: Colors.white)),
            ],
          ),
        ],
      ),
    );
  }
}
