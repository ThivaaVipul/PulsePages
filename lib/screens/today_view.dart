import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pulsepages/components/comic_button.dart';
import 'package:pulsepages/components/desk_note.dart';
import 'package:pulsepages/components/event_composer.dart';
import 'package:pulsepages/components/event_print.dart';
import 'package:pulsepages/components/landing.dart';
import 'package:pulsepages/components/opening_scene.dart';
import 'package:pulsepages/components/question_note.dart';
import 'package:pulsepages/components/screen_header.dart';
import 'package:pulsepages/models/day_event.dart';

/// How the Today screen looks. TodayPage loads and saves the events.
class TodayView extends StatelessWidget {
  final DateTime day;

  /// From the start of the day to now, or null while they load.
  final List<DayEvent>? events;
  final bool hasError;

  /// The ids of the events whose caption is being written.
  final Set<String> writingCaptions;
  final Future<bool> Function(NewEvent event) onAdd;
  final ValueChanged<DayEvent> onOpen;
  final ValueChanged<DayEvent> onRetryCaption;

  /// Gets an empty text when the question was skipped.
  final void Function(DayEvent event, String answer) onAnswer;
  final VoidCallback onWriteJournal;

  const TodayView({
    super.key,
    required this.day,
    required this.events,
    this.hasError = false,
    this.writingCaptions = const {},
    required this.onAdd,
    required this.onOpen,
    required this.onRetryCaption,
    required this.onAnswer,
    required this.onWriteJournal,
  });

  @override
  Widget build(BuildContext context) {
    final events = this.events;

    return Column(
      children: [
        ScreenHeader(
          title: DateFormat('EEEE').format(day),
          subtitle: DateFormat('d MMMM').format(day),
          // There's nothing to write about on an empty day.
          action:
              events != null && events.isNotEmpty
                  ? Landing(
                    child: ComicButton.main(
                      'Write journal',
                      onPressed: onWriteJournal,
                    ),
                  )
                  : null,
        ),
        Expanded(child: _buildDay(events)),
        EventComposer(onAdd: onAdd, isFirst: events != null && events.isEmpty),
      ],
    );
  }

  Widget _buildDay(List<DayEvent>? events) {
    if (hasError) {
      return const DeskNote(
        picture: 'sad',
        background: 2,
        sound: 'Oops!',
        title: "Couldn't load your day",
        text: 'Open the app again.',
      );
    }
    if (events == null) {
      return const SlowLoading(child: OpeningScene(text: 'Opening your day…'));
    }
    if (events.isEmpty) {
      return const DeskNote(
        picture: 'stars',
        sound: 'Psst!',
        title: 'Nothing here yet',
        text: 'Add one thing that happened.',
      );
    }
    // Only about the newest event, so there's never more than one. The others
    // can still be answered on their own page.
    final newest = events.last;
    return _DayPile(
      question:
          newest.hasOpenQuestion && !writingCaptions.contains(newest.id)
              ? QuestionNote(
                key: ValueKey('question ${newest.id}'),
                question: newest.question!,
                answers: newest.answers,
                onAnswer: (answer) => onAnswer(newest, answer),
              )
              : null,
      prints: [
        for (final (index, event) in events.indexed)
          EventPrint(
            event: event,
            index: index,
            isLarge: index == events.length - 1,
            isWriting: writingCaptions.contains(event.id),
            onOpen: () => onOpen(event),
            onRetry: () => onRetryCaption(event),
          ),
      ],
    );
  }
}

/// The prints of the day in two columns, with the newest one below them.
class _DayPile extends StatefulWidget {
  final List<EventPrint> prints;
  final Widget? question;

  const _DayPile({required this.prints, this.question});

  @override
  State<_DayPile> createState() => _DayPileState();
}

class _DayPileState extends State<_DayPile> {
  /// The ids of the events that are already on the table. They don't land again
  /// when they get another place.
  final _landed = <String>{};

  List<Widget> _landPrints() {
    final prints = widget.prints;
    final isFirstTime = _landed.isEmpty;
    // More don't fit on the screen, so the others don't take extra time.
    final firstVisible = max(0, prints.length - 6);
    return [
      for (final (index, print) in prints.indexed)
        Landing(
          key: ValueKey(print.event.id),
          isNew: _landed.add(print.event.id),
          delay: Duration(
            milliseconds:
                isFirstTime ? 140 + max(0, index - firstVisible) * 70 : 0,
          ),
          child: print,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final children = _landPrints();
    final earlier = children.sublist(0, children.length - 1);
    // Two columns are too narrow for very large text.
    final isNarrow = MediaQuery.textScalerOf(context).scale(16) > 24;

    return LayoutBuilder(
      builder:
          (context, constraints) => SingleChildScrollView(
            // Opens at the newest event, at the bottom.
            reverse: true,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: max(0, constraints.maxHeight - 36),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isNarrow)
                    for (final print in earlier) _spaced(print)
                  else if (earlier.isNotEmpty)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final first in [0, 1])
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                left: first * 8,
                                right: (1 - first) * 8,
                                // Not in straight rows, like on a real table.
                                top: first * 44,
                              ),
                              child: Column(
                                children: [
                                  for (
                                    var i = first;
                                    i < earlier.length;
                                    i += 2
                                  )
                                    _spaced(earlier[i]),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  Padding(
                    padding: const EdgeInsets.only(right: 24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 340),
                      child: children.last,
                    ),
                  ),
                  if (widget.question case final question?)
                    Padding(
                      padding: const EdgeInsets.only(top: 30),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 340),
                        child: Landing(key: question.key, child: question),
                      ),
                    ),
                ],
              ),
            ),
          ),
    );
  }

  static Widget _spaced(Widget child) =>
      Padding(padding: const EdgeInsets.only(bottom: 22), child: child);
}
