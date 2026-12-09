import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/calendar_utils.dart';
import '../../core/colors.dart';
import '../../core/format.dart';
import '../../domain/entry.dart';
import '../providers.dart';
import '../widgets/common.dart';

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
