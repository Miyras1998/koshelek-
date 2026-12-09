import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

// ---- lib/core/colors.dart ----
class AppColors {
  static const bg = Color(0xFFF8FAFC);
  static const card = Color(0xFFFFFFFF);
  static const border = Color(0xFFE2E8F0);
  static const text = Color(0xFF0F172A);
  static const muted = Color(0xFF64748B);
  static const green = Color(0xFF22C55E);
  static const greenDark = Color(0xFF16A34A);
  static const greenSoft = Color(0xFFDCFCE7);
  static const red = Color(0xFFEF4444);
  static const redDark = Color(0xFFDC2626);
  static const redSoft = Color(0xFFFEE2E2);
  static const gold = Color(0xFFF59E0B);
  static const goldSoft = Color(0xFFFEF3C7);
  static const trackOnGreen = Color(0x55FFFFFF);
}

// ---- lib/core/format.dart ----
const String minusSign = '\u2212';

const List<String> monthNames = [
  'Январь', 'Февраль', 'Март', 'Апрель', 'Май', 'Июнь',
  'Июль', 'Август', 'Сентябрь', 'Октябрь', 'Ноябрь', 'Декабрь',
];

const List<String> weekdayNames = [
  'Дүйсенбі', 'Сейсенбі', 'Сәрсенбі', 'Бейсенбі', 'Жума', 'Шенбі', 'Жексенбі',
];

/// 1490000 -> "1 490 000" (белгисиз).
String groupDigits(int n) {
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
    b.write(s[i]);
  }
  return b.toString();
}

/// Терис болса "−" менен: -120000 -> "−120 000".
String money(int n) => n < 0 ? '$minusSign${groupDigits(n)}' : groupDigits(n);

String incomeText(int n) => '+${groupDigits(n)}';
String expenseText(int n) => '$minusSign${groupDigits(n)}';

/// Календарь ячейкасы ушын мың сумда: 3000000 -> "3000", 500 -> "0,5".
String inThousands(int n) {
  if (n == 0) return '0';
  var tenths = (n / 100).round();
  if (tenths == 0) tenths = 1; // 0,1 ден киши болмасын
  final whole = tenths ~/ 10;
  final frac = tenths % 10;
  return frac == 0 ? '$whole' : '$whole,$frac';
}

String monthLower(int month) => monthNames[month - 1].toLowerCase();

/// "5-ноябрь"
String dayLabel(DateTime d) => '${d.day}-${monthLower(d.month)}';

String weekdayName(DateTime d) => weekdayNames[d.weekday - 1];

/// 9:10 -> "09:10"
String timeText(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

// ---- lib/core/calendar_utils.dart ----
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime today() => dateOnly(DateTime.now());

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Айдағы күнлер саны (кәбисе жыл да дурыс).
int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

/// Айдың 1-күни қайсы колонкада: 0 = дүйсенби ... 6 = жексенби.
int firstColumn(int year, int month) => DateTime(year, month, 1).weekday - 1;

// ---- lib/domain/entry.dart ----
enum EntryType { income, expense }

class Entry {
  const Entry({
    this.id,
    required this.type,
    required this.amount,
    required this.title,
    required this.date,
    required this.createdAt,
  });

  final int? id;
  final EntryType type;
  final int amount; // сум, 0 ден үлкен
  final String title; // пайдаланыўшы жазған ат
  final DateTime date; // тек сана
  final DateTime createdAt; // жазыў ўақты

  bool get isIncome => type == EntryType.income;
}

// ---- lib/domain/stats.dart ----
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

// ---- lib/domain/sample_data.dart ----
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

// ---- lib/data/entry_repository.dart ----
/// Дерекке қатнаўдың жалғыз орны. Кейин Firebase/Supabase нусқасын
/// қосыў ушын тек усы интерфейсти иске асырыў жеткиликли.
abstract class EntryRepository {
  Future<List<Entry>> getAll();
  Future<void> add(Entry entry);
  Future<void> addAll(List<Entry> entries);
  Future<void> update(Entry entry);
  Future<void> delete(int id);
}

// ---- lib/data/sqlite_entry_repository.dart ----
class SqliteEntryRepository implements EntryRepository {
  SqliteEntryRepository._(this._db);
  final Database _db;

  static Future<SqliteEntryRepository> open() async {
    final path = p.join(await getDatabasesPath(), 'hamiyan.db');
    final db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE entries(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            type TEXT NOT NULL,
            amount INTEGER NOT NULL,
            title TEXT NOT NULL,
            date TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )''');
        await db.execute('CREATE INDEX idx_entries_date ON entries(date)');
      },
    );
    return SqliteEntryRepository._(db);
  }

  static String _dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static Map<String, Object?> _toMap(Entry e) => {
        if (e.id != null) 'id': e.id,
        'type': e.isIncome ? 'income' : 'expense',
        'amount': e.amount,
        'title': e.title,
        'date': _dateKey(e.date),
        'created_at': e.createdAt.millisecondsSinceEpoch,
      };

  static Entry _fromMap(Map<String, Object?> m) {
    final parts = (m['date'] as String).split('-');
    return Entry(
      id: m['id'] as int,
      type: m['type'] == 'income' ? EntryType.income : EntryType.expense,
      amount: m['amount'] as int,
      title: m['title'] as String,
      date: DateTime(
          int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2])),
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
    );
  }

  @override
  Future<List<Entry>> getAll() async {
    final rows =
        await _db.query('entries', orderBy: 'date DESC, created_at DESC');
    return rows.map(_fromMap).toList();
  }

  @override
  Future<void> add(Entry entry) async {
    await _db.insert('entries', _toMap(entry)..remove('id'));
  }

  @override
  Future<void> addAll(List<Entry> entries) async {
    final batch = _db.batch();
    for (final e in entries) {
      batch.insert('entries', _toMap(e)..remove('id'));
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<void> update(Entry entry) async {
    await _db.update('entries', _toMap(entry),
        where: 'id = ?', whereArgs: [entry.id]);
  }

  @override
  Future<void> delete(int id) async {
    await _db.delete('entries', where: 'id = ?', whereArgs: [id]);
  }
}

// ---- lib/ui/providers.dart ----
final repositoryProvider = Provider<EntryRepository>(
  (ref) => throw UnimplementedError('main.dart ишинде override етиледи'),
);

final initialEntriesProvider = Provider<List<Entry>>((ref) => const []);

final nameProvider = StateProvider<String?>((ref) => null);

final entriesProvider =
    StateNotifierProvider<EntriesNotifier, List<Entry>>((ref) {
  return EntriesNotifier(
    ref.watch(repositoryProvider),
    ref.watch(initialEntriesProvider),
  );
});

class EntriesNotifier extends StateNotifier<List<Entry>> {
  EntriesNotifier(this._repo, List<Entry> initial) : super(_sorted(initial));

  final EntryRepository _repo;

  static List<Entry> _sorted(List<Entry> list) {
    final copy = [...list];
    copy.sort((a, b) {
      final c = b.date.compareTo(a.date);
      return c != 0 ? c : b.createdAt.compareTo(a.createdAt);
    });
    return copy;
  }

  Future<void> _reload() async {
    state = _sorted(await _repo.getAll());
  }

  Future<void> add(Entry e) async {
    await _repo.add(e);
    await _reload();
  }

  Future<void> update(Entry e) async {
    await _repo.update(e);
    await _reload();
  }

  Future<void> delete(int id) async {
    await _repo.delete(id);
    await _reload();
  }

  /// Тек debug режиминде шақырылады.
  Future<void> addSample() async {
    await _repo.addAll(novemberSampleEntries());
    await _reload();
  }
}

// ---- lib/ui/widgets/common.dart ----
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard(
      {super.key,
      required this.label,
      required this.value,
      required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700, color: color)),
          ),
        ],
      ),
    );
  }
}

class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.entry,
    required this.subtitle,
    this.onTap,
    this.onLongPress,
  });
  final Entry entry;
  final String subtitle;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final inc = entry.isIncome;
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: inc ? AppColors.greenSoft : AppColors.redSoft,
              ),
              child: Text(
                inc ? '+' : minusSign,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: inc ? AppColors.greenDark : AppColors.redDark),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.muted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              inc ? incomeText(entry.amount) : expenseText(entry.amount),
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: inc ? AppColors.greenDark : AppColors.redDark),
            ),
          ],
        ),
      ),
    );
  }
}

/// Жазған сайын мың топарларына бөледи: 45000 -> "45 000".
class ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');
    if (digits.length > 12) digits = digits.substring(0, 12);
    final text = groupDigits(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

Future<bool> confirmDelete(BuildContext context) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Бул жазыўды өширемисиз?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Жоқ'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Ийе, өшир',
              style: TextStyle(color: AppColors.redDark)),
        ),
      ],
    ),
  );
  return res ?? false;
}

// ---- lib/ui/screens/onboarding_screen.dart ----
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Атыңызды жазың');
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', name);
    ref.read(nameProvider.notifier).state = name;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Атыңыз кім?',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 24),
              TextField(
                controller: _controller,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                maxLength: 30,
                onSubmitted: (_) => _start(),
                decoration: InputDecoration(
                  counterText: '',
                  errorText: _error,
                  filled: true,
                  fillColor: AppColors.card,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          const BorderSide(color: AppColors.green, width: 2)),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: _start,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text('Баслаў',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---- lib/ui/screens/new_entry_screen.dart ----
class NewEntryScreen extends ConsumerStatefulWidget {
  const NewEntryScreen({super.key, this.editing, this.initialDate});
  final Entry? editing;
  final DateTime? initialDate;

  @override
  ConsumerState<NewEntryScreen> createState() => _NewEntryScreenState();
}

class _NewEntryScreenState extends ConsumerState<NewEntryScreen> {
  late EntryType _type;
  late DateTime _date;
  final _amount = TextEditingController();
  final _title = TextEditingController();
  String? _amountError;
  String? _titleError;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _type = e?.type ?? EntryType.expense;
    _date = e?.date ?? widget.initialDate ?? today();
    if (e != null) {
      _amount.text = groupDigits(e.amount);
      _title.text = e.title;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _title.dispose();
    super.dispose();
  }

  String get _dateText {
    final base = dayLabel(_date);
    final t = today();
    if (sameDay(_date, t)) return 'Бүгин, $base';
    return _date.year == t.year ? base : '$base ${_date.year}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Күнди таңлаң',
      cancelText: 'Бийкарлаў',
      confirmText: 'Таңлаў',
    );
    if (picked != null) setState(() => _date = dateOnly(picked));
  }

  Future<void> _save() async {
    final amount =
        int.tryParse(_amount.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    final title = _title.text.trim();
    setState(() {
      _amountError = amount <= 0 ? 'Суммасын жазың' : null;
      _titleError = title.isEmpty ? 'Не ушын екенин жазың' : null;
    });
    if (amount <= 0 || title.isEmpty) return;

    final old = widget.editing;
    final entry = Entry(
      id: old?.id,
      type: _type,
      amount: amount,
      title: title,
      date: dateOnly(_date),
      createdAt: old?.createdAt ?? DateTime.now(),
    );
    final notifier = ref.read(entriesProvider.notifier);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (old == null) {
      await notifier.add(entry);
    } else {
      await notifier.update(entry);
    }
    nav.pop();
    messenger.showSnackBar(const SnackBar(
      content: Text('Сақланды'),
      duration: Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = _type == EntryType.income;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        title: Text(
          widget.editing == null ? 'Жаңа жазыў' : 'Жазыўды өзгертиў',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Segment(
                isIncome: isIncome,
                onChanged: (t) => setState(() => _type = t),
              ),
              const SizedBox(height: 16),
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  children: [
                    const Text('Қанша сум?',
                        style:
                            TextStyle(fontSize: 14, color: AppColors.muted)),
                    TextField(
                      controller: _amount,
                      autofocus: widget.editing == null,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      inputFormatters: [ThousandsFormatter()],
                      style: const TextStyle(
                          fontSize: 40, fontWeight: FontWeight.w800),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: '0',
                        hintStyle: TextStyle(color: AppColors.border),
                      ),
                    ),
                    const Text('сум',
                        style:
                            TextStyle(fontSize: 16, color: AppColors.muted)),
                  ],
                ),
              ),
              if (_amountError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 4),
                  child: Text(_amountError!,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.redDark)),
                ),
              const SizedBox(height: 20),
              const Text('Не ушын? (өзиңиз жазың)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              TextField(
                controller: _title,
                maxLength: 60,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  counterText: '',
                  errorText: _titleError,
                  filled: true,
                  fillColor: AppColors.card,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          const BorderSide(color: AppColors.green, width: 2)),
                ),
              ),
              const SizedBox(height: 6),
              const Text('Мысалы: азық-аўқат, қатнас, кийим',
                  style: TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 20),
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Қайсы күни?',
                              style: TextStyle(
                                  fontSize: 13, color: AppColors.muted)),
                          const SizedBox(height: 4),
                          Text(_dateText,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: _pickDate,
                      child: const Text('өзгертиў',
                          style: TextStyle(
                              color: AppColors.greenDark,
                              fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text('Сақлаў',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 10),
              const Text('Тек сумма ҳәм атын жазың, басқа ештеңе керек емес',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.isIncome, required this.onChanged});
  final bool isIncome;
  final ValueChanged<EntryType> onChanged;

  Widget _side(String label, bool selected, Color color, EntryType type) {
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(type),
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.muted)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _side('Кирим', isIncome, AppColors.green, EntryType.income),
          _side('Шығын', !isIncome, AppColors.red, EntryType.expense),
        ],
      ),
    );
  }
}

// ---- lib/ui/screens/day_detail_screen.dart ----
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

// ---- lib/ui/screens/month_screen.dart ----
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

// ---- lib/ui/screens/home_screen.dart ----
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

// ---- lib/ui/screens/main_shell.dart ----
class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _openNew() {
    Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const NewEntryScreen(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: const [HomeScreen(), MonthScreen()],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.card,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 68,
            child: Row(
              children: [
                Expanded(
                  child: _NavItem(
                    label: 'Басты',
                    icon: Icons.home_rounded,
                    active: _index == 0,
                    onTap: () => setState(() => _index = 0),
                  ),
                ),
                GestureDetector(
                  onTap: _openNew,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                        color: AppColors.green, shape: BoxShape.circle),
                    child:
                        const Icon(Icons.add, color: Colors.white, size: 32),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    label: 'Ай есабы',
                    icon: Icons.calendar_month_rounded,
                    active: _index == 1,
                    onTap: () => setState(() => _index = 1),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem(
      {required this.label,
      required this.icon,
      required this.active,
      required this.onTap});
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.greenDark : AppColors.muted;
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 2),
          Text(label,
              style: TextStyle(
                  fontSize: 12,
                  color: color,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500)),
        ],
      ),
    );
  }
}

// ---- lib/main.dart ----
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = await SqliteEntryRepository.open();
  final entries = await repo.getAll();
  final prefs = await SharedPreferences.getInstance();
  final name = prefs.getString('user_name');

  runApp(ProviderScope(
    overrides: [
      repositoryProvider.overrideWithValue(repo),
      initialEntriesProvider.overrideWithValue(entries),
      nameProvider.overrideWith((ref) => name),
    ],
    child: const HamiyanApp(),
  ));
}

class HamiyanApp extends ConsumerWidget {
  const HamiyanApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(nameProvider);
    return MaterialApp(
      title: 'Бир миллион ҳәмиян',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.green,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: AppColors.bg,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.bg,
          foregroundColor: AppColors.text,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        fontFamily: 'Roboto',
      ),
      home: name == null ? const OnboardingScreen() : const MainShell(),
    );
  }
}
