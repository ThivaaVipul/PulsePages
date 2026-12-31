import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/components/sky.dart';
import 'package:pulsepages/theme.dart';

void main() {
  test('follows the time of the day', () {
    SkyTime at(int hour) => SkyTime.at(DateTime(2026, 12, 31, hour));
    expect(at(0), SkyTime.night);
    expect(at(7), SkyTime.morning);
    expect(at(12), SkyTime.day);
    expect(at(18), SkyTime.evening);
    expect(at(23), SkyTime.night);
  });

  test('all text can be read on every sky', () {
    double contrast(Color a, Color b) {
      final light = a.computeLuminance() + 0.05;
      final dark = b.computeLuminance() + 0.05;
      return light > dark ? light / dark : dark / light;
    }

    for (final time in SkyTime.values) {
      for (var i = 0; i < 2; i++) {
        for (var part = 0.0; part <= 1; part += 0.1) {
          final sky = Color.lerp(time.colors[i], time.colors[i + 1], part)!;
          for (final text in [
            Colors.white,
            AppColors.star,
            AppColors.soft,
            AppColors.muted,
          ]) {
            expect(contrast(text, sky), greaterThanOrEqualTo(4.5));
          }
          final field = Color.alphaBlend(AppColors.glass, sky);
          expect(contrast(Colors.white, field), greaterThanOrEqualTo(4.5));
        }
      }
    }
    for (final text in [
      AppColors.ink,
      AppColors.paperText,
      AppColors.paperMuted,
      AppColors.dangerOnPaper,
    ]) {
      expect(contrast(text, AppColors.paperField), greaterThanOrEqualTo(4.5));
    }
  });
}
