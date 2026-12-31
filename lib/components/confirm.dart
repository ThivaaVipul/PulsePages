import 'package:flutter/material.dart';

/// Asks before something can't be undone. Returns true only when the user taps
/// [action].
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder:
        (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              child: Text(action),
            ),
          ],
        ),
  );
  return confirmed ?? false;
}

Future<bool> confirmDelete(BuildContext context, String title) => confirm(
  context,
  title: title,
  message: "This can't be undone.",
  action: 'Delete',
);
