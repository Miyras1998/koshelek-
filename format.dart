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
