import 'dart:math';
import 'dart:typed_data';

import 'package:pulsepages/audio/sound_effect.dart';
import 'package:pulsepages/audio/synth.dart';
import 'package:pulsepages/audio/tune.dart';

/// When a sound is played, in seconds.
class Cue {
  final double time;
  final SoundEffect effect;

  const Cue(this.time, this.effect);
}

/// A part of a song from the phone, with one channel and [sampleRate].
class Song {
  final Int16List samples;

  const Song(this.samples);

  /// Makes a song that was recorded with another [rate] fit.
  factory Song.resample(Int16List samples, int rate) {
    if (rate == sampleRate || samples.isEmpty) return Song(samples);
    final result = Int16List(samples.length * sampleRate ~/ rate);
    for (var i = 0; i < result.length; i++) {
      final at = i * rate / sampleRate;
      final before = min(at.floor(), samples.length - 1);
      final after = min(before + 1, samples.length - 1);
      final part = at - before;
      result[i] =
          (samples[before] * (1 - part) + samples[after] * part).round();
    }
    return Song(result);
  }
}

/// Everything that can be heard in a video.
class Soundtrack {
  final List<Cue> cues;
  final double duration;
  final Tune? tune;

  /// Is played instead of [tune].
  final Song? song;

  const Soundtrack({
    required this.cues,
    required this.duration,
    this.tune,
    this.song,
  });

  /// Mixes it to one channel with [sampleRate]. This takes a while.
  Int16List mix() {
    final mix = Float64List((duration * sampleRate).ceil());
    final music = _makeMusic();
    if (music != null) _addMusic(mix, music);

    final effects = <SoundEffect, Float64List>{};
    for (final cue in cues) {
      addSound(
        mix,
        effects[cue.effect] ??= cue.effect.make(),
        cue.time,
        gain: 0.85,
      );
    }

    final result = Int16List(mix.length);
    for (var i = 0; i < mix.length; i++) {
      // Quiet parts stay the same, and the loud ones are rounded.
      final sample = mix[i];
      final loud = sample.abs();
      final limited =
          loud < 0.6 ? loud : 0.6 + 0.38 * (1 - exp(-(loud - 0.6) / 0.38));
      result[i] = (limited * sample.sign * 32000).round();
    }
    return result;
  }

  Float64List? _makeMusic() {
    if (song case Song(:final samples) when samples.isNotEmpty) {
      return Float64List.fromList([for (final s in samples) s / 32768]);
    }
    return tune?.make();
  }

  /// The music repeats until the end. It's quieter while an effect is played.
  void _addMusic(Float64List mix, Float64List music) {
    // Songs are much louder than others, so all get the same loudness.
    var power = 0.0;
    for (final sample in music) {
      power += sample * sample;
    }
    final loudness = sqrt(power / music.length);
    if (loudness < 0.0001) return;
    final gain = min(0.12 / loudness, 8.0);

    final sorted = [...cues]..sort((a, b) => a.time.compareTo(b.time));
    var next = 0;
    var duck = 0.0;
    for (var i = 0; i < mix.length; i++) {
      final time = i / sampleRate;
      while (next < sorted.length && sorted[next].time <= time) {
        if (sorted[next].effect != SoundEffect.pop) duck = 1;
        next++;
      }
      duck *= 0.99994;
      final fade = min(1.0, min(time / 0.05, (duration - time) / 1.4));
      mix[i] += music[i % music.length] * gain * (1 - duck * 0.5) * fade;
    }
  }
}
