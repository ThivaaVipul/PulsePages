import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pulsepages/theme.dart';
import 'package:pulsepages/utils/journal_utils.dart';

/// The row of days above the journal, with the newest on the right.
class CalendarBar extends StatefulWidget {
  final DateTime selectedDate;
  final DateTime lastDay;
  final ValueChanged<DateTime> onSelected;

  /// Days with a journal get a piece of tape.
  final bool Function(DateTime day) hasJournal;

  const CalendarBar({
    super.key,
    required this.selectedDate,
    required this.lastDay,
    required this.onSelected,
    required this.hasJournal,
  });

  @override
  State<CalendarBar> createState() => _CalendarBarState();
}

class _CalendarBarState extends State<CalendarBar> {
  final GlobalKey _selectedKey = GlobalKey();

  @override
  void didUpdateWidget(CalendarBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // After picking another month, the selected day can be off screen.
    if (!DateUtils.isSameDay(oldWidget.selectedDate, widget.selectedDate)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final day = _selectedKey.currentContext;
        if (day != null) {
          Scrollable.ensureVisible(
            day,
            alignment: 0.5,
            duration: const Duration(milliseconds: 300),
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      // Opens at the newest day, at the right.
      reverse: true,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          for (final date in calendarDays(widget.lastDay).reversed)
            _buildDay(date),
        ],
      ),
    );
  }

  Widget _buildDay(DateTime date) {
    final isSelected = DateUtils.isSameDay(date, widget.selectedDate);
    final hasJournal = widget.hasJournal(date);
    final style = TextStyle(
      fontSize: 14,
      height: 1.2,
      fontWeight: FontWeight.w700,
      color: isSelected ? AppColors.ink : Colors.white,
    );

    return Semantics(
      key: isSelected ? _selectedKey : null,
      button: true,
      selected: isSelected,
      label:
          DateFormat('EEEE, d MMMM').format(date) +
          (hasJournal ? ', has a journal' : ''),
      excludeSemantics: true,
      onTap: () => widget.onSelected(date),
      child: InkWell(
        onTap: () => widget.onSelected(date),
        child: Container(
          constraints: const BoxConstraints(minWidth: 48),
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          // Keeps its place when it's not selected.
          foregroundDecoration: BoxDecoration(
            border: Border.fromBorderSide(
              isSelected
                  ? inkSide
                  : inkSide.copyWith(color: Colors.transparent),
            ),
          ),
          color: isSelected ? AppColors.yellow : null,
          child: Column(
            children: [
              Text(DateFormat('EEE').format(date), style: style),
              Text('${date.day}', style: style.copyWith(fontSize: 20)),
              Transform.rotate(
                angle: -0.08,
                child: Container(
                  width: 22,
                  height: 5,
                  // Days without one keep the same height.
                  color:
                      hasJournal
                          ? (isSelected ? AppColors.ink : AppColors.yellow)
                          : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
