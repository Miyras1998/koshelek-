import '../domain/entry.dart';

/// Дерекке қатнаўдың жалғыз орны. Кейин Firebase/Supabase нусқасын
/// қосыў ушын тек усы интерфейсти иске асырыў жеткиликли.
abstract class EntryRepository {
  Future<List<Entry>> getAll();
  Future<void> add(Entry entry);
  Future<void> addAll(List<Entry> entries);
  Future<void> update(Entry entry);
  Future<void> delete(int id);
}
