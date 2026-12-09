DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime today() => dateOnly(DateTime.now());

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Айдағы күнлер саны (кәбисе жыл да дурыс).
int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

/// Айдың 1-күни қайсы колонкада: 0 = дүйсенби ... 6 = жексенби.
int firstColumn(int year, int month) => DateTime(year, month, 1).weekday - 1;
