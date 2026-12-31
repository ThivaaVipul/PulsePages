import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pulsepages/components/event_composer.dart';
import 'package:pulsepages/components/screen_header.dart';
import 'package:pulsepages/components/trail_event.dart';
import 'package:pulsepages/components/trail_view.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/theme.dart';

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
                  ? FilledButton(
                    onPressed: onWriteJournal,
                    child: const Text('Write my journal'),
                  )
                  : null,
        ),
        Expanded(child: _buildDay(events)),
        EventComposer(
          onAdd: onAdd,
          isHighlighted: events != null && events.isEmpty,
        ),
      ],
    );
  }

  Widget _buildDay(List<DayEvent>? events) {
    if (hasError) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            "Couldn't load your day. Check your connection and open the app again.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: AppColors.softCream),
          ),
        ),
      );
    }
    if (events == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return TrailView(
      isEmpty: events.isEmpty,
      children: [
        if (events.isEmpty)
          const TrailMessage(
            title: 'Nothing saved yet today',
            text:
                "Type one thing that happened. It becomes the first star on today's trail.",
          ),
        for (final event in events)
          TrailEvent(
            key: ValueKey(event.id),
            event: event,
            isNewest: event == events.last,
            isWritingCaption: writingCaptions.contains(event.id),
            onOpen: () => onOpen(event),
            onRetryCaption: () => onRetryCaption(event),
          ),
      ],
    );
  }
}
