import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pulsepages/components/day_trail.dart';
import 'package:pulsepages/components/event_composer.dart';
import 'package:pulsepages/components/trail_event.dart';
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

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Theme(
        data: nightTheme,
        child: Material(
          color: AppColors.charcoal,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _buildHeader(events != null && events.isNotEmpty),
                Expanded(child: _buildDay(events)),
                EventComposer(
                  onAdd: onAdd,
                  isHighlighted: events != null && events.isEmpty,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool canWriteJournal) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 20, 12),
      child: SizedBox(
        width: double.infinity,
        // With large text, the button goes below the date.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('EEEE').format(day),
                  style: const TextStyle(
                    fontSize: 30,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  DateFormat('d MMMM').format(day),
                  style: const TextStyle(
                    fontSize: 15,
                    height: 22 / 15,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
            // There's nothing to write about on an empty day.
            if (canWriteJournal)
              FilledButton(
                onPressed: onWriteJournal,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  textStyle: const TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('Write my journal'),
              ),
          ],
        ),
      ),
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

    return LayoutBuilder(
      builder:
          (context, constraints) => SingleChildScrollView(
            // Opens at the newest event, at the bottom.
            reverse: true,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: DayTrail(
                isEmpty: events.isEmpty,
                children: [
                  if (events.isEmpty) const _EmptyDay(),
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
              ),
            ),
          ),
    );
  }
}

class _EmptyDay extends StatelessWidget {
  const _EmptyDay();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Nothing saved yet today',
          style: TextStyle(
            fontSize: 22,
            height: 30 / 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 6),
        Text(
          "Type one thing that happened. It becomes the first star on today's trail.",
          style: TextStyle(
            fontSize: 16,
            height: 1.5,
            color: AppColors.softCream,
          ),
        ),
      ],
    );
  }
}
