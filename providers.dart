import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/entry_repository.dart';
import '../domain/entry.dart';
import '../domain/sample_data.dart';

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
