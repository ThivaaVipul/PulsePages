import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:intl/intl.dart' show DateFormat;
import 'package:pulsepages/components/calendar_bar.dart';
import 'package:pulsepages/components/comic_button.dart';
import 'package:pulsepages/components/desk_note.dart';
import 'package:pulsepages/components/event_print.dart';
import 'package:pulsepages/components/journal_text.dart';
import 'package:pulsepages/components/landing.dart';
import 'package:pulsepages/components/notebook.dart';
import 'package:pulsepages/components/print_card.dart';
import 'package:pulsepages/components/screen_header.dart';
import 'package:pulsepages/components/sticker_text.dart';
import 'package:pulsepages/components/writing_scene.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/screens/photo_page.dart';
import 'package:pulsepages/theme.dart';
import 'package:pulsepages/utils/journal_utils.dart';

/// What the Journal screen knows about the selected day.
class JournalDay {
  /// The journal as a Quill delta, or null if there is none.
  final String? content;
  final List<DayEvent> events;

  const JournalDay({this.content, this.events = const []});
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
  final bool Function(DateTime day) hasJournal;
  final VoidCallback onReload;
  final VoidCallback onWrite;
  final VoidCallback onWriteAgain;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onShare;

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
    required this.hasJournal,
    required this.onReload,
    required this.onWrite,
    required this.onWriteAgain,
    required this.onEdit,
    required this.onDelete,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final content = isWriting || hasError ? null : journal?.content;

    return Column(
      children: [
        ScreenHeader(
          title: DateFormat('EEEE').format(day),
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
          hasJournal: hasJournal,
        ),
        Expanded(
          child:
              content == null
                  ? _buildWithoutJournal()
                  : Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    child: Landing(
                      // Starts at the top again when another day is opened.
                      key: ValueKey(day),
                      lift: 0.12,
                      delay: const Duration(milliseconds: 120),
                      child: _JournalPage(
                        content: content,
                        events: journal!.events,
                        footer: _buildActions(),
                      ),
                    ),
                  ),
        ),
      ],
    );
  }

  Widget _buildActions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 11),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            // The comic is made of the events.
            if (journal!.events.isNotEmpty)
              ComicButton.main('Share', onPressed: onShare),
            ComicButton('Edit', onPressed: onEdit),
            PopupMenuButton<VoidCallback>(
              tooltip: 'More',
              onSelected: (action) => action(),
              itemBuilder:
                  (context) => [
                    PopupMenuItem(
                      value: onWriteAgain,
                      child: const Text('Write again'),
                    ),
                    PopupMenuItem(
                      value: onDelete,
                      child: const Text(
                        'Delete',
                        style: TextStyle(color: AppColors.danger),
                      ),
                    ),
                  ],
              child: const _MenuBox(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Icon(Icons.more_horiz, size: 24),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWithoutJournal() {
    final journal = this.journal;
    if (isWriting) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: Landing(
          lift: 0.12,
          delay: const Duration(milliseconds: 120),
          child: WritingScene(events: journal?.events ?? const []),
        ),
      );
    }
    if (hasError) {
      return DeskNote(
        picture: 'sad',
        background: 2,
        sound: 'Oops!',
        title: "Couldn't load this day",
        action: ComicButton.main('Try again', onPressed: onReload),
      );
    }
    if (journal == null) {
      return const SlowLoading(
        child: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }
    if (journal.events.isNotEmpty) {
      final count = journal.events.length;
      return DeskNote(
        picture: 'book',
        sound: 'Ta-da!',
        title: count == 1 ? '1 event saved' : '$count events saved',
        action: ComicButton.main('Write journal', onPressed: onWrite),
      );
    }
    return DeskNote(
      picture: 'sleep',
      background: 3,
      sound: 'Zzz!',
      title: 'Nothing saved',
      text:
          DateUtils.isSameDay(day, today)
              ? 'Add something on Today first.'
              : null,
    );
  }
}

/// The journal in a notebook, with the pictures of the day taped in.
class _JournalPage extends StatefulWidget {
  final String content;
  final List<DayEvent> events;
  final Widget footer;

  const _JournalPage({
    required this.content,
    required this.events,
    required this.footer,
  });

  @override
  State<_JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<_JournalPage> {
  late String? _title;
  late List<JournalPart> _parts;

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void didUpdateWidget(_JournalPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.content != widget.content) _open();
  }

  void _open() {
    final (:title, :text) = splitJournal(widget.content);
    _title = title;
    _parts = journalParts(text);
  }

  @override
  Widget build(BuildContext context) {
    final title = _title;
    final events = widget.events;
    // Every picture is on the page once, at the first text about it.
    final left = {for (final (index, event) in events.indexed) event.id: index};
    // Journals from before the marks have a picture next to the title instead.
    final hasMarks = _parts.any((part) => part.events.isNotEmpty);
    final first =
        !hasMarks && title != null && events.isNotEmpty
            ? left.remove(events.first.id)
            : null;
    var isRight = true;
    final parts = <Widget>[];
    for (final part in _parts) {
      final pictures = [...part.events.map(left.remove).nonNulls];
      final drawings = [
        for (final index in pictures)
          if (events[index].imageUrl == null) index,
      ];
      parts.addAll([
        for (final index in pictures)
          if (events[index].imageUrl != null) _buildPhoto(index),
        _buildText(part.text, drawings, isRight: isRight),
      ]);
      if (drawings.isNotEmpty) isRight = !isRight;
    }

    return Notebook(
      footer: widget.footer,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Transform.rotate(
                      angle: -0.045,
                      child: StickerText(title, size: 44, isCutOut: false),
                    ),
                  ),
                ),
                if (first != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 6, top: 10),
                    child: _buildPrint(first, width: 96),
                  ),
              ],
            ),
          ),
        ...parts,
        // What the text isn't about, and all of them in older journals.
        if (left.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 16),
            child: Wrap(
              alignment: WrapAlignment.spaceEvenly,
              spacing: 16,
              runSpacing: 26,
              children: [
                for (final index in left.values) _buildPrint(index, width: 136),
              ],
            ),
          ),
      ],
    );
  }

  /// A photo above the text about it, as wide as the page.
  Widget _buildPhoto(int index) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 14),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: _buildPrint(index, aspectRatio: 1.6, hasTime: true),
        ),
      ),
    );
  }

  /// Some text, with the drawings about it on one side.
  Widget _buildText(
    quill.Document text,
    List<int> drawings, {
    required bool isRight,
  }) {
    final child = JournalText(document: text);
    const padding = EdgeInsets.symmetric(horizontal: 20);
    if (drawings.isEmpty) return Padding(padding: padding, child: child);

    final line = Notebook.lineOf(context);
    final prints = Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 14),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 24,
        runSpacing: 26,
        children: [
          for (final index in drawings) _buildPrint(index, width: 126),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, page) {
        // Large text needs the whole page, and a pile of drawings would be much
        // higher than the text.
        if (drawings.length > 1 || page.maxWidth < line * 9.5) {
          return Padding(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [Center(child: prints), child],
            ),
          );
        }
        return Padding(
          padding: padding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            textDirection: isRight ? TextDirection.ltr : TextDirection.rtl,
            children: [
              Expanded(
                child: Padding(
                  // Stays on the lines.
                  padding: EdgeInsets.only(top: line),
                  child: Directionality(
                    textDirection: Directionality.of(context),
                    child: child,
                  ),
                ),
              ),
              const SizedBox(width: 18),
              SizedBox(width: 126, child: prints),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPrint(
    int index, {
    double? width,
    double aspectRatio = 1.05,
    bool hasTime = false,
  }) {
    final event = widget.events[index];
    final photos = [...widget.events.map((e) => e.imageUrl).nonNulls];
    final url = event.imageUrl;
    final tilt = width == null ? 1.6 : 4.5;

    return SizedBox(
      width: width,
      child: Landing(
        key: ValueKey(event.id),
        // After the page.
        delay: Duration(milliseconds: 370 + min(index, 5) * 90),
        lift: width == null ? 0.25 : 0.45,
        child: PrintCard(
          tilt: index.isEven ? tilt : -tilt,
          hasTape: true,
          padding: const EdgeInsets.all(6),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Semantics(
                image: true,
                button: url != null,
                label: event.description,
                child: GestureDetector(
                  onTap: url == null ? null : () => _openPhoto(photos, url),
                  child: AspectRatio(
                    aspectRatio: aspectRatio,
                    child: EventPicture(event: event, index: index),
                  ),
                ),
              ),
              if (hasTime)
                Positioned(
                  right: -12,
                  bottom: -12,
                  child: IgnorePointer(child: ComicTag(eventTime(event.time))),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openPhoto(List<String> photos, String url) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => PhotoPage(urls: photos, first: photos.indexOf(url)),
    ),
  );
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
      child: _MenuBox(
        padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                DateFormat('MMM yyyy').format(day),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(Icons.expand_more, size: 24),
          ],
        ),
      ),
    );
  }
}

/// Looks like a button, and opens a menu.
class _MenuBox extends StatelessWidget {
  final EdgeInsets padding;
  final Widget child;

  const _MenuBox({required this.padding, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      decoration: const BoxDecoration(
        color: AppColors.paper,
        border: Border.fromBorderSide(inkSide),
        boxShadow: [BoxShadow(color: AppColors.ink, offset: Offset(3, 3))],
      ),
      padding: padding,
      child: child,
    );
  }
}
