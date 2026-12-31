import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pulsepages/components/calendar_bar.dart';
import 'package:pulsepages/components/journal_text.dart';
import 'package:pulsepages/components/photo_strip.dart';
import 'package:pulsepages/components/screen_header.dart';
import 'package:pulsepages/components/trail_view.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/theme.dart';
import 'package:pulsepages/utils/journal_utils.dart';

/// What the Journal screen knows about the selected day.
class JournalDay {
  /// The journal as a Quill delta, or null if there is none.
  final String? content;
  final List<DayEvent> events;

  const JournalDay({this.content, this.events = const []});

  List<String> get photos => [
    ...events.map((event) => event.imageUrl).nonNulls,
  ];
}

/// How the Journal screen looks. JournalPage loads and saves the journals.
class JournalView extends StatelessWidget {
  final DateTime today;
  final DateTime day;

  /// The last day in the row of days.
  final DateTime lastDay;

  /// Null while it loads.
  final JournalDay? journal;
  final bool hasError;
  final bool isWriting;
  final ValueChanged<DateTime> onSelectDay;

  /// Gets the number of the month, from 1 to 12.
  final ValueChanged<int> onSelectMonth;
  final VoidCallback onReload;
  final VoidCallback onWrite;
  final VoidCallback onWriteAgain;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const JournalView({
    super.key,
    required this.today,
    required this.day,
    required this.lastDay,
    required this.journal,
    this.hasError = false,
    this.isWriting = false,
    required this.onSelectDay,
    required this.onSelectMonth,
    required this.onReload,
    required this.onWrite,
    required this.onWriteAgain,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final content = isWriting || hasError ? null : journal?.content;

    return Column(
      children: [
        ScreenHeader(
          title: DateFormat('EEEE').format(day),
          subtitle: DateFormat('d MMMM').format(day),
          action: _MonthButton(
            today: today,
            day: day,
            onSelected: onSelectMonth,
          ),
        ),
        CalendarBar(
          selectedDate: day,
          lastDay: lastDay,
          onSelected: onSelectDay,
        ),
        Expanded(
          child:
              content == null
                  ? _buildWithoutJournal()
                  : _buildPage(content, journal!.photos),
        ),
      ],
    );
  }

  Widget _buildPage(String content, List<String> photos) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      child: Theme(
        data: paperTheme,
        child: Material(
          color: AppColors.paper,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Expanded(child: _buildJournal(content, photos)),
              _buildActions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJournal(String content, List<String> photos) {
    return SingleChildScrollView(
      // Starts at the top again when another day is opened.
      key: ValueKey(day),
      padding: const EdgeInsets.only(top: 12, bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: JournalText(content: content),
          ),
          if (photos.isNotEmpty) ...[
            const SizedBox(height: 24),
            PhotoStrip(urls: photos),
          ],
        ],
      ),
    );
  }

  Widget _buildActions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 12, 8),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            FilledButton(onPressed: onEdit, child: const Text('Edit')),
            TextButton(
              onPressed: onWriteAgain,
              child: const Text('Write again'),
            ),
            TextButton(
              onPressed: onDelete,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.dangerOnPaper,
              ),
              child: const Text('Delete'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWithoutJournal() {
    final journal = this.journal;
    final TrailMessage message;
    if (isWriting) {
      message = const TrailMessage(
        title: 'Writing your journal…',
        text: 'You can keep using the app.',
        action: SizedBox.square(
          dimension: 24,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      );
    } else if (hasError) {
      message = TrailMessage(
        title: "Couldn't load this day",
        text: 'Are you online?',
        action: FilledButton(
          onPressed: onReload,
          child: const Text('Try again'),
        ),
      );
    } else if (journal == null) {
      return const Center(child: CircularProgressIndicator());
    } else if (journal.events.isNotEmpty) {
      final count = journal.events.length;
      message = TrailMessage(
        title: 'No journal yet',
        text: count == 1 ? '1 event saved.' : '$count events saved.',
        action: FilledButton(
          onPressed: onWrite,
          child: const Text('Write my journal'),
        ),
      );
    } else if (DateUtils.isSameDay(day, today)) {
      message = const TrailMessage(
        title: 'Nothing saved yet today',
        text: 'Add something on Today first.',
      );
    } else {
      message = const TrailMessage(
        title: 'Nothing saved',
        text: 'No events on this day.',
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TrailView(isEmpty: true, children: [message]),
    );
  }
}

/// Shows the month and lets the user pick one of the last twelve.
class _MonthButton extends StatelessWidget {
  final DateTime today;
  final DateTime day;
  final ValueChanged<int> onSelected;

  const _MonthButton({
    required this.today,
    required this.day,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      tooltip: 'Choose a month',
      initialValue: day.month,
      onSelected: onSelected,
      itemBuilder:
          (context) => [
            for (final month in lastTwelveMonths(today))
              PopupMenuItem(
                value: month.month,
                child: Text(DateFormat('MMMM yyyy').format(month)),
              ),
          ],
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.glass,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateFormat('MMM yyyy').format(day),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Icon(Icons.expand_more, size: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
