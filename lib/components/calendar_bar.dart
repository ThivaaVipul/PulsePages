import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pulsepages/utils/journal_utils.dart';

/// The row of days above the journal, newest first.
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
      child: Row(
        children: [
          for (final date in calendarDays(widget.lastDay)) _buildDay(date),
        ],
      ),
    );
  }

  Widget _buildDay(DateTime date) {
    final isSelected = DateUtils.isSameDay(date, widget.selectedDate);

    return GestureDetector(
      key: isSelected ? _selectedKey : null,
      onTap: () => widget.onSelected(date),
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 8),
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color:
              isSelected ? Theme.of(context).primaryColor : Colors.grey[200],
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              DateFormat('dd').format(date),
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              DateFormat('EEE').format(date),
              style: TextStyle(color: isSelected ? Colors.white : Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
