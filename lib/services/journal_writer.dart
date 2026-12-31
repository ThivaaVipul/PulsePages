import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:pulsepages/services/backend_service.dart';
import 'package:pulsepages/services/day_store.dart';
import 'package:pulsepages/services/journal_days.dart';
import 'package:pulsepages/utils/journal_utils.dart';

/// Asks the AI to write the journal of a day and saves it.
///
/// This isn't part of the Journal screen, because writing goes on when the user
/// opens another day or tab.
class JournalWriter {
  /// The days whose journal is being written, see [DayStore.keyOf].
  static final ValueNotifier<Set<String>> writing = ValueNotifier(const {});

  /// Returns a message for the user if it failed. Then nothing was changed.
  ///
  /// A journal that already exists is only replaced if [replace] is true.
  static Future<String?> write(DateTime day, {bool replace = false}) async {
    final key = DayStore.keyOf(day);
    if (writing.value.contains(key)) return null;
    writing.value = {...writing.value, key};

    try {
      final journal = DayStore.journal(day);
      // This fails without a connection, so an existing journal is never missed.
      if (!replace && (await journal.get()).exists) return null;

      final saved = await DayStore.events(day).orderBy('timestamp').get();
      final events = [for (final event in saved.docs) event.data()];
      if (events.isEmpty) return 'No events on this day.';

      final reply = await BackendService.generateJournal(events);
      final List<Map<String, dynamic>> content;
      try {
        content = markEvents(parseJournalDelta(reply.journal), [
          for (final numbers in reply.paragraphs)
            [
              for (final number in numbers)
                if (number >= 1 && number <= saved.docs.length)
                  saved.docs[number - 1].id,
            ],
        ]);
      } on FormatException catch (e) {
        debugPrint('Could not read the journal: $e');
        return "Couldn't write it. Try again.";
      }
      await journal.set({
        'content': jsonEncode(content),
        'createdAt': Timestamp.now(),
      });
      JournalDays.set(day, hasJournal: true);
      return null;
    } on BackendException catch (e) {
      return '${e.message}.';
    } catch (e) {
      debugPrint('Writing the journal failed: $e');
      return "Couldn't write it. Are you online?";
    } finally {
      writing.value = {...writing.value}..remove(key);
    }
  }
}
