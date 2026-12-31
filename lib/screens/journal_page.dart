import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:pulsepages/components/confirm.dart';
import 'package:pulsepages/components/journal_text.dart';
import 'package:pulsepages/components/show_message.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/screens/edit_journal_page.dart';
import 'package:pulsepages/screens/journal_view.dart';
import 'package:pulsepages/screens/share_page.dart';
import 'package:pulsepages/services/day_store.dart';
import 'package:pulsepages/services/journal_days.dart';
import 'package:pulsepages/services/journal_writer.dart';
import 'package:pulsepages/services/share_service.dart';
import 'package:pulsepages/utils/journal_utils.dart';

/// Loads and saves the journals. JournalView shows them.
class JournalPage extends StatefulWidget {
  /// Writes today's journal right away, unless there already is one.
  final bool writeToday;

  const JournalPage({super.key, this.writeToday = false});

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  late DateTime _day;

  /// The month picked in the menu, or null to show the days up to today.
  DateTime? _month;
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _journal;
  late Stream<QuerySnapshot<Map<String, dynamic>>> _events;

  @override
  void initState() {
    super.initState();
    _showDay(DateTime.now());
    if (widget.writeToday) _write();
  }

  void _showDay(DateTime day) {
    _day = day;
    _journal = DayStore.journal(day).snapshots();
    _events = DayStore.events(day).orderBy('timestamp').snapshots();
    final now = DateTime.now();
    JournalDays.load(calendarDays(lastCalendarDay(_month ?? now, now)));
  }

  Future<void> _write({bool replace = false}) async {
    final problem = await JournalWriter.write(_day, replace: replace);
    if (problem != null && mounted) showMessage(context, problem);
  }

  Future<void> _writeAgain() async {
    final isSure = await confirm(
      context,
      title: 'Write it again?',
      message: 'This replaces the journal and your changes.',
      action: 'Write again',
    );
    if (isSure && mounted) await _write(replace: true);
  }

  Future<void> _delete() async {
    final day = _day;
    if (!await confirmDelete(context, 'Delete this journal?')) return;

    try {
      await DayStore.journal(day).delete();
      JournalDays.set(day, hasJournal: false);
      if (mounted) showMessage(context, 'Journal deleted');
    } catch (e) {
      debugPrint('Deleting the journal failed: $e');
      if (mounted) {
        showMessage(context, "Couldn't delete. Try again.");
      }
    }
  }

  void _edit(String content) {
    final journal = DayStore.journal(_day);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => EditJournalPage(
              contentJson: content,
              onSave: (newContent) async {
                try {
                  await journal
                      .update({
                        'content': newContent,
                        'updatedAt': Timestamp.now(),
                      })
                      .timeout(const Duration(seconds: 10));
                  return true;
                } on TimeoutException {
                  // Firestore keeps the change and syncs it later.
                  return false;
                }
              },
            ),
      ),
    );
  }

  void _share(String content, List<DayEvent> events) {
    final day = _day;
    final name = 'pulse-pages-${DayStore.keyOf(day)}';
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => SharePage(
              day: day,
              title: splitJournal(content).title,
              events: events,
              onShare: (pages) => ShareService.share(pages, name),
              onSave: (pages) => ShareService.save(pages, name),
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    return StreamBuilder(
      stream: _journal,
      builder:
          (context, journal) => StreamBuilder(
            stream: _events,
            builder: (context, events) {
              final isLoading =
                  journal.connectionState == ConnectionState.waiting ||
                  events.connectionState == ConnectionState.waiting;
              final hasError = journal.hasError || events.hasError;
              final content = journal.data?.data()?['content'] as String?;

              final dayEvents = [
                if (!isLoading && !hasError)
                  for (final event in events.data!.docs)
                    DayEvent.fromMap(event.id, event.data()),
              ];

              return ListenableBuilder(
                listenable: Listenable.merge([
                  JournalWriter.writing,
                  JournalDays.written,
                ]),
                builder:
                    (context, _) => JournalView(
                      today: now,
                      day: _day,
                      lastDay: lastCalendarDay(_month ?? now, now),
                      journal:
                          isLoading || hasError
                              ? null
                              : JournalDay(content: content, events: dayEvents),
                      hasError: hasError && !isLoading,
                      isWriting: JournalWriter.writing.value.contains(
                        DayStore.keyOf(_day),
                      ),
                      onSelectDay: (day) => setState(() => _showDay(day)),
                      onSelectMonth: (month) {
                        final day = dateForMonth(_day, month, now);
                        setState(() {
                          _month = day;
                          _showDay(day);
                        });
                      },
                      hasJournal: JournalDays.has,
                      onReload: () => setState(() => _showDay(_day)),
                      onWrite: _write,
                      onWriteAgain: _writeAgain,
                      onEdit: () => _edit(content!),
                      onDelete: _delete,
                      onShare: () => _share(content!, dayEvents),
                    ),
              );
            },
          ),
    );
  }
}
