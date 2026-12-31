import 'dart:convert';

import 'package:flutter/painting.dart';
import 'package:pulsepages/theme.dart';

/// Extracts the Quill delta from the AI response.
///
/// Throws a [FormatException] if the response has no usable journal, so the
/// caller can keep the existing entry instead of overwriting it.
List<Map<String, dynamic>> parseJournalDelta(String? response) {
  final text = response ?? '';
  final start = text.indexOf('[');
  final end = text.lastIndexOf(']');
  if (start == -1 || end <= start) {
    throw const FormatException('No JSON array in the response');
  }

  final decoded = jsonDecode(text.substring(start, end + 1));
  if (decoded is! List || decoded.isEmpty) {
    throw const FormatException('Expected a non-empty JSON array');
  }

  final delta = <Map<String, dynamic>>[];
  for (final item in decoded) {
    if (item is! Map<String, dynamic> || item['insert'] is! String) {
      throw const FormatException('Every item needs an "insert" text');
    }
    // The app has its own colors.
    if (item['attributes'] case final Map attributes) {
      item['insert'] = _withoutBullet(item['insert'], attributes);
      attributes
        ..remove('color')
        ..remove('background');
      if (attributes.isEmpty) item.remove('attributes');
    }
    delta.add(item);
  }

  if (delta.every((item) => (item['insert'] as String).trim().isEmpty)) {
    throw const FormatException('The journal is empty');
  }

  // Quill requires the document to end with a newline.
  final lastText = delta.last['insert'] as String;
  if (!lastText.endsWith('\n')) {
    delta.last['insert'] = '$lastText\n';
  }
  return delta;
}

/// The mark on a paragraph with the ids of its events, so the page can show
/// their pictures there. The editor keeps it when the text is changed.
const eventMark = 'event';

/// Marks the paragraphs of a new journal. [ids] has the events of each one.
List<Map<String, dynamic>> markEvents(
  List<Map<String, dynamic>> delta,
  List<List<String>> ids,
) {
  var paragraph = 0;
  return [
    for (final item in delta)
      if (item case {'insert': final String text}
          when !item.containsKey('attributes') &&
              text.endsWith('\n') &&
              text.trim().isNotEmpty &&
              paragraph < ids.length &&
              ids[paragraph++].isNotEmpty) ...[
        {'insert': text.substring(0, text.length - 1)},
        {
          'insert': '\n',
          'attributes': {eventMark: ids[paragraph - 1].join(',')},
        },
      ] else
        item,
  ];
}

/// Prepares a saved journal for the page. In older ones, the AI picked colors
/// that can be too light to read.
List<dynamic> readableOnPaper(List<dynamic> delta) => [
  for (final item in delta)
    if (item case {'attributes': final Map attributes})
      {
        ...item,
        'insert': _withoutBullet(item['insert'], attributes),
        'attributes': {
          for (final MapEntry(:key, :value) in attributes.entries)
            if (key != 'color' && key != 'background')
              key: value
            else if (key == 'color')
              if (_darkEnough('$value') case final color?) key: color,
        },
      }
    else
      item,
];

/// The AI also types a bullet in lists, which already have one.
Object? _withoutBullet(Object? text, Map attributes) =>
    text is String && attributes['list'] == 'bullet'
        ? text.replaceFirst(RegExp(r'^•\s*'), '')
        : text;

/// Makes a color like #28a745 darker until it's readable. Returns null for
/// black, greys and anything else, to use the normal text color.
String? _darkEnough(String value) {
  final match = RegExp(
    r'^#(?:[0-9a-fA-F]{2})?([0-9a-fA-F]{6})$',
  ).firstMatch(value);
  if (match == null) return null;

  var color = HSLColor.fromColor(
    Color(0xFF000000 | int.parse(match[1]!, radix: 16)),
  );
  if (color.saturation < 0.1) return null;
  final paper = AppColors.paper.computeLuminance() + 0.05;
  while (paper / (color.toColor().computeLuminance() + 0.05) < 4.5) {
    color = color.withLightness((color.lightness - 0.05).clamp(0, 1));
  }
  final rgb = color.toColor().toARGB32() & 0xFFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0')}';
}

/// The first day of the last twelve months, newest first.
List<DateTime> lastTwelveMonths(DateTime today) => [
  for (var i = 0; i < 12; i++) DateTime(today.year, today.month - i),
];

/// The date to show when [month] is picked while [selected] is open.
///
/// Uses the most recent [month] that isn't in the future, and keeps the day
/// within that month (31 Jan -> 28 Feb, not 3 Mar).
DateTime dateForMonth(DateTime selected, int month, DateTime now) {
  final year = month > now.month ? now.year - 1 : now.year;
  final isCurrentMonth = year == now.year && month == now.month;
  final lastDay = isCurrentMonth ? now.day : DateTime(year, month + 1, 0).day;
  return DateTime(year, month, selected.day > lastDay ? lastDay : selected.day);
}

/// The last day the calendar shows when the month of [date] is picked: today
/// for the current month, otherwise the end of that month.
DateTime lastCalendarDay(DateTime date, DateTime now) {
  if (date.year == now.year && date.month == now.month) {
    return DateTime(now.year, now.month, now.day);
  }
  return DateTime(date.year, date.month + 1, 0);
}

/// The 31 days up to [lastDay], newest first, so a whole month always fits.
List<DateTime> calendarDays(DateTime lastDay) => [
  for (var i = 0; i < 31; i++)
    DateTime(lastDay.year, lastDay.month, lastDay.day - i),
];
