import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/theme.dart';

double contrast(Color a, Color b) {
  final light = [a.computeLuminance() + 0.05, b.computeLuminance() + 0.05]
    ..sort();
  return light[1] / light[0];
}

void main() {
  test('text can be read on every color it is used on', () {
    for (final (text, background) in [
      (AppColors.ink, AppColors.paper),
      (AppColors.ink, AppColors.yellow),
      (AppColors.ink, AppColors.blue),
      (AppColors.ink, AppColors.pink),
      (AppColors.muted, AppColors.paper),
      (AppColors.danger, AppColors.paper),
      (Colors.white, AppColors.desk),
    ]) {
      expect(contrast(text, background), greaterThan(4.5));
    }
  });
}
