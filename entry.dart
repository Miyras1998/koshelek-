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
