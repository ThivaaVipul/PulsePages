import 'package:flutter/material.dart';

/// Shows a short message at the bottom of the screen, in place of the last one.
void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..removeCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
