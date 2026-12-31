import 'package:flutter/foundation.dart';
import 'package:pulsepages/services/day_store.dart';

/// Which days have a journal, for the marks in the calendar.
///
/// Every day is its own collection, and Firestore can't list those. So each day
/// is looked up once, and remembered until the app is closed.
class JournalDays {
  /// The paths of the journals, which are different for every user.
  static final ValueNotifier<Set<String>> written = ValueNotifier(const {});

  static final _known = <String>{};
  static final _loading = <String>{};

  static bool has(DateTime day) =>
      written.value.contains(DayStore.journal(day).path);

  /// Call this after writing or deleting a journal.
  static void set(DateTime day, {required bool hasJournal}) {
    final path = DayStore.journal(day).path;
    _known.add(path);
    written.value =
        hasJournal
            ? {...written.value, path}
            : ({...written.value}..remove(path));
  }

  static Future<void> load(List<DateTime> days) async {
    final journals = [
      for (final day in days)
        if (DayStore.journal(day) case final journal
            when !_known.contains(journal.path) && _loading.add(journal.path))
          journal,
    ];
    final found = <String>{};
    await Future.wait([
      for (final journal in journals)
        () async {
          try {
            final exists = (await journal.get()).exists;
            // It can have been written or deleted in the meantime.
            if (_known.add(journal.path) && exists) found.add(journal.path);
          } catch (e) {
            // Without a connection, the day is looked up again next time.
            debugPrint('Looking for a journal failed: $e');
          } finally {
            _loading.remove(journal.path);
          }
        }(),
    ]);
    if (found.isNotEmpty) written.value = {...written.value, ...found};
  }
}
