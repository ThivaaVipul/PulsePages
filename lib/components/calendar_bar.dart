import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pulsepages/components/star.dart';
import 'package:pulsepages/theme.dart';
import 'package:pulsepages/utils/journal_utils.dart';

/// The row of days above the journal, with the newest on the right.
class CalendarBar extends StatefulWidget {
  final DateTime selectedDate;
  final DateTime lastDay;
  final ValueChanged<DateTime> onSelected;

  const CalendarBar({
    super.key,
    required this.selectedDate,
    required this.lastDay,
    required this.onSelected,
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

    return Semantics(
      key: isSelected ? _selectedKey : null,
      button: true,
      selected: isSelected,
      label: DateFormat('EEEE, d MMMM').format(date),
      excludeSemantics: true,
      onTap: () => widget.onSelected(date),
      child: InkWell(
        onTap: () => widget.onSelected(date),
        borderRadius: BorderRadius.circular(6),
        child: Container(
          constraints: const BoxConstraints(minWidth: 50),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Column(
            children: [
              Text(
                DateFormat('EEE').format(date),
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
              const SizedBox(height: 2),
              Text(
                '${date.day}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppColors.cream : AppColors.muted,
                ),
              ),
              const SizedBox(height: 4),
              if (isSelected)
                const StarMark(size: 14)
              else
                const SizedBox(height: 14),
            ],
          ),
        ),
      ),
    );
  }
}
