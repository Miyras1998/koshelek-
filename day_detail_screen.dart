import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/calendar_utils.dart';
import '../../core/colors.dart';
import '../../core/format.dart';
import '../../domain/entry.dart';
import '../../domain/stats.dart';
import '../providers.dart';
import '../widgets/common.dart';
import 'new_entry_screen.dart';

class DayDetailScreen extends ConsumerWidget {
  const DayDetailScreen({super.key, required this.date});
  final DateTime date;

  void _open(BuildContext context, {Entry? editing}) {
    Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => NewEntryScreen(
        editing: editing,
        initialDate: editing == null ? date : null,
      ),
    ));
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Entry e) async {
    final notifier = ref.read(entriesProvider.notifier);
    if (e.id != null && await confirmDelete(context)) {
      await notifier.delete(e.id!);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref
        .watch(entriesProvider)
        .where((e) => sameDay(e.date, date))
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final t = totalsOf(entries);

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 130,
        leading: Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.chevron_left, color: AppColors.greenDark),
            label: Text(monthNames[date.month - 1],
                style: const TextStyle(
                    color: AppColors.greenDark, fontWeight: FontWeight.w700)),
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text(dayLabel(date),
                style:
                    const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(weekdayName(date),
                style: const TextStyle(fontSize: 15, color: AppColors.muted)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    label: 'Кирим',
                    value: t.income == 0 ? '—' : incomeText(t.income),
                    color: AppColors.greenDark,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    label: 'Шығын',
                    value: t.expense == 0 ? '—' : expenseText(t.expense),
                    color: AppColors.redDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text('Жазыўлар',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            if (entries.isEmpty)
              const AppCard(
                padding: EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                child: Center(
                  child: Text('Бул күни жазыў жоқ',
                      style: TextStyle(fontSize: 15, color: AppColors.muted)),
                ),
              )
            else
              AppCard(
                padding: EdgeInsets.zero,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Column(
                    children: [
                      for (var i = 0; i < entries.length; i++) ...[
                        if (i > 0)
                          const Divider(height: 1, color: AppColors.border),
                        Dismissible(
                          key: ValueKey('entry_${entries[i].id}'),
                          direction: DismissDirection.endToStart,
                          confirmDismiss: (_) async {
                            await _delete(context, ref, entries[i]);
                            return false; // тизим өзи жаңаланады
                          },
                          background: Container(
                            color: AppColors.red,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            child: const Icon(Icons.delete_outline,
                                color: Colors.white),
                          ),
                          child: Container(
                            color: AppColors.card,
                            child: EntryTile(
                              entry: entries[i],
                              subtitle: timeText(entries[i].createdAt),
                              onTap: () => _open(context, editing: entries[i]),
                              onLongPress: () =>
                                  _delete(context, ref, entries[i]),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              child: OutlinedButton(
                onPressed: () => _open(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.greenDark,
                  side: const BorderSide(color: AppColors.green, width: 2),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text('+  Усы күнге жазыў қосыў',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 10),
            const Text('Жазыўды басып өзгертиў ямаса өширип болады',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.muted)),
          ],
        ),
      ),
    );
  }
}
