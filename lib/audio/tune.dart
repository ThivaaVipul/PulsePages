import 'dart:math';
import 'dart:typed_data';

import 'package:pulsepages/audio/synth.dart';

/// The app's own music for the videos. Each one is a few bars that repeat.
enum Tune {
  happy('Happy', tempo: 116),
  chill('Chill', tempo: 80),
  arcade('Arcade', tempo: 140),
  beat('Beat', tempo: 128);

  final String label;

  /// Beats per minute.
  final double tempo;

  const Tune(this.label, {required this.tempo});

  Float64List make() => switch (this) {
    happy => _happy(),
    chill => _chill(),
    arcade => _arcade(),
    beat => _beat(),
  };
}

/// The bars of a tune, with the notes at their beats.
class _Bars {
  final double beat;
  final Float64List mix;

  _Bars(Tune tune, {required int bars})
    : beat = 60 / tune.tempo,
      mix = Float64List((bars * 4 * 60 / tune.tempo * sampleRate).round());

  void add(double at, Float64List sound, [double gain = 1]) =>
      addSound(mix, sound, at * beat, gain: gain, wraps: true);
}

/// Four chords on a ukulele, with a small melody and claps.
Float64List _happy() {
  final song = _Bars(Tune.happy, bars: 8);
  const chords = [
    [60, 64, 67, 72],
    [55, 62, 67, 71],
    [57, 60, 64, 69],
    [53, 60, 65, 69],
  ];
  const melody = [
    [(0, 76), (1, 79), (1.5, 76), (2.5, 74), (3, 72)],
    [(0, 74), (1, 79), (2, 74), (3, 71)],
    [(0, 72), (1, 76), (1.5, 72), (2.5, 69), (3, 72)],
    [(0, 77), (1, 76), (2, 72), (3, 74)],
  ];
  for (var bar = 0; bar < 8; bar++) {
    final chord = chords[bar % 4];
    // Down, down, up, up, down, up.
    for (final (strum, isUp) in const [
      (0.0, false),
      (1.0, false),
      (1.5, true),
      (2.5, true),
      (3.0, false),
      (3.5, true),
    ]) {
      final notes = isUp ? chord.reversed : chord;
      for (final (i, note) in notes.indexed) {
        song.add(
          bar * 4 + strum + i * 0.025,
          pluck(pitchOf(note), 0.7),
          isUp ? 0.13 : 0.19,
        );
      }
    }
    song
      ..add(bar * 4.0, _bass(chord.first - 24, 0.5), 0.4)
      ..add(bar * 4 + 2.0, _bass(chord.first - 24, 0.4), 0.34)
      ..add(bar * 4.0, _kick, 0.5)
      ..add(bar * 4 + 2.0, _kick, 0.42)
      ..add(bar * 4 + 1.0, _clap, 0.5)
      ..add(bar * 4 + 3.0, _clap, 0.5);
    if (bar >= 4) {
      for (final (at, note) in melody[bar % 4]) {
        song.add(bar * 4.0 + at, _bell(note, 0.6), 0.22);
      }
    }
  }
  return song.mix;
}

/// Slow, soft chords.
Float64List _chill() {
  final song = _Bars(Tune.chill, bars: 4);
  const chords = [
    [53, 57, 60, 64],
    [52, 55, 59, 62],
    [50, 53, 57, 60],
    [48, 52, 55, 59],
  ];
  const melody = [
    [(0.5, 72), (1.5, 76), (2.5, 79)],
    [(0.5, 76), (1.5, 74), (3, 71)],
    [(0.5, 72), (1.5, 69), (2.5, 77)],
    [(0.5, 76), (2, 74), (3, 72)],
  ];
  for (var bar = 0; bar < 4; bar++) {
    for (final (at, gain) in const [(0.0, 0.13), (2.5, 0.09)]) {
      for (final (i, note) in chords[bar].indexed) {
        song.add(bar * 4 + at + i * 0.03, _keys(note + 12, 1.8), gain);
      }
    }
    for (final (at, note) in melody[bar]) {
      song.add(bar * 4.0 + at, _keys(note, 1.2), 0.16);
    }
    song
      ..add(bar * 4.0, _bass(chords[bar].first - 12, 1.1), 0.3)
      ..add(bar * 4 + 2.5, _bass(chords[bar].first - 12, 0.7), 0.32)
      ..add(bar * 4.0, _kick, 0.5)
      ..add(bar * 4 + 2.5, _kick, 0.4)
      ..add(bar * 4 + 1.0, _rim, 0.3)
      ..add(bar * 4 + 3.0, _rim, 0.3);
  }
  return song.mix;
}

/// Like an old video game.
Float64List _arcade() {
  final song = _Bars(Tune.arcade, bars: 8);
  const chords = [
    [57, 60, 64],
    [53, 57, 60],
    [48, 52, 55],
    [55, 59, 62],
  ];
  const melody = [
    [(0, 81), (0.5, 84), (1.5, 81), (2, 79), (3, 76)],
    [(0, 77), (0.5, 81), (1.5, 77), (2, 76), (3, 72)],
    [(0, 76), (0.5, 79), (1.5, 76), (2, 72), (3, 74)],
    [(0, 74), (0.5, 79), (1.5, 83), (2.5, 81), (3, 79)],
  ];
  for (var bar = 0; bar < 8; bar++) {
    final chord = chords[bar % 4];
    for (var i = 0; i < 8; i++) {
      final note = chord[const [0, 1, 2, 1][i % 4]] + (i >= 4 ? 12 : 0);
      song.add(bar * 4 + i / 2, _chip(note + 12, 0.16), 0.13);
      if (i.isEven) {
        song.add(bar * 4 + i / 2, _bass(chord.first - 12, 0.18), 0.28);
      }
    }
    song
      ..add(bar * 4.0, _kick, 0.5)
      ..add(bar * 4 + 2.0, _kick, 0.5)
      ..add(bar * 4 + 1.0, _rim, 0.36)
      ..add(bar * 4 + 3.0, _rim, 0.36);
    if (bar >= 4) {
      for (final (at, note) in melody[bar % 4]) {
        song.add(bar * 4.0 + at, _chip(note, 0.26), 0.16);
      }
    }
  }
  return song.mix;
}

/// Cowbells over a deep bass, like in many short videos.
Float64List _beat() {
  final song = _Bars(Tune.beat, bars: 4);
  const bass = [33, 33, 29, 31];
  const bells = [
    [(0, 69), (0.75, 69), (1.5, 72), (2, 69), (2.75, 67), (3.5, 64)],
    [(0, 69), (0.75, 69), (1.5, 72), (2, 74), (2.75, 72), (3.5, 69)],
    [(0, 65), (0.75, 65), (1.5, 69), (2, 72), (2.75, 69), (3.5, 65)],
    [(0, 67), (0.75, 67), (1.5, 71), (2, 74), (2.75, 71), (3.5, 67)],
  ];
  for (var bar = 0; bar < 4; bar++) {
    for (final (at, note) in bells[bar]) {
      song.add(bar * 4.0 + at, _cowbell(note, 0.3), 0.3);
    }
    for (final at in const [0.0, 1.5, 2.75]) {
      song
        ..add(bar * 4 + at, _deepBass(bass[bar], 0.55), 0.36)
        ..add(bar * 4 + at, _kick, 0.5);
    }
    song
      ..add(bar * 4 + 1.0, _clap, 0.55)
      ..add(bar * 4 + 3.0, _clap, 0.55);
    for (var i = 0; i < 8; i++) {
      song.add(bar * 4 + i / 2, _hat, i.isOdd ? 0.12 : 0.07);
    }
  }
  return song.mix;
}

Float64List _bell(num note, double seconds) {
  final tone = Tone();
  final second = Tone();
  final pitch = pitchOf(note);
  return makeSound(
    seconds,
    (time) =>
        (tone.sine(pitch) + second.sine(pitch * 4) * exp(-time * 30) * 0.35) *
        exp(-time * 6),
  );
}

/// An electric piano.
Float64List _keys(num note, double seconds) {
  final tone = Tone();
  final second = Tone();
  final wobble = Tone();
  final pitch = pitchOf(note);
  return makeSound(
    seconds,
    (time) =>
        (tone.sine(pitch) + second.sine(pitch * 2) * exp(-time * 5) * 0.3) *
        exp(-time * 1.9) *
        (0.88 + 0.12 * wobble.sine(4.6)) *
        min(1, time / 0.012),
  );
}

Float64List _chip(num note, double seconds) {
  final tone = Tone();
  final pitch = pitchOf(note);
  return makeSound(
    seconds,
    // Not a hard square, which is too sharp for small speakers.
    (time) => (tone.sine(pitch) * 4).clamp(-1, 1) * exp(-time * 9),
  );
}

Float64List _bass(num note, double seconds) {
  final tone = Tone();
  final second = Tone();
  final pitch = pitchOf(note);
  return makeSound(
    seconds,
    // The second tone can be heard on a phone, which has no deep tones.
    (time) =>
        (tone.sine(pitch) * 0.45 + second.triangle(pitch * 2) * 0.4) *
        exp(-time * 2.6),
  );
}

Float64List _deepBass(num note, double seconds) {
  final tone = Tone();
  final pitch = pitchOf(note);
  return makeSound(seconds, (time) {
    final sound = tone.sine(pitch * (1 + 0.6 * exp(-time * 50))) * 2.4;
    return sound / (1 + sound.abs()) * exp(-time * 2.4) * 0.75;
  });
}

Float64List _cowbell(num note, double seconds) {
  final tone = Tone();
  final second = Tone();
  final pitch = pitchOf(note);
  return makeSound(
    seconds,
    (time) =>
        ((tone.sine(pitch) * 3).clamp(-1, 1) +
            (second.sine(pitch * 1.48) * 3).clamp(-1, 1)) *
        0.5 *
        exp(-time * 11),
  );
}

final _kick = () {
  final tone = Tone();
  return makeSound(
    0.22,
    (time) => tone.sine(58 + 150 * exp(-time * 30)) * exp(-time * 17) * 0.65,
  );
}();

final _rim = () {
  final tone = Tone();
  final second = Tone();
  return makeSound(
    0.07,
    (time) => (tone.triangle(820) + second.sine(480)) * 0.5 * exp(-time * 62),
  );
}();

/// Several hands that aren't exactly at the same time.
final _clap = () {
  final random = Random(8);
  final filter = BandFilter();
  return makeSound(0.16, (time) {
    final noise = random.nextDouble() * 2 - 1;
    var shape = exp(-max(0, time - 0.022) * 34);
    if (time < 0.022) shape = exp(-(time % 0.011) * 190);
    return filter.next(noise, 1350, width: 0.7) * shape * 1.5;
  });
}();

final _hat = () {
  final random = Random(9);
  final filter = BandFilter();
  return makeSound(
    0.045,
    (time) =>
        filter.next(random.nextDouble() * 2 - 1, 7600, width: 0.8) *
        exp(-time * 95),
  );
}();
