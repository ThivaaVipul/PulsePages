import 'dart:math';
import 'dart:typed_data';

enum MovieSound {
  /// Something heavy lands.
  boom,

  /// The next page.
  flip,

  /// Words show up.
  pop,
}

/// When a sound is played, in seconds.
class MovieCue {
  final double time;
  final MovieSound sound;

  const MovieCue(this.time, this.sound);
}

/// Samples per second.
const movieSampleRate = 48000;

/// Makes the sound of a video. The sounds are calculated, so the app doesn't
/// need sound files.
Int16List mixMovieSound(List<MovieCue> cues, double duration) {
  final mix = Float64List((duration * movieSampleRate).ceil());
  final sounds = {
    MovieSound.boom: _boom(),
    MovieSound.flip: _flip(),
    MovieSound.pop: _pop(),
  };
  for (final cue in cues) {
    final start = (cue.time * movieSampleRate).round();
    final sound = sounds[cue.sound]!;
    for (var i = 0; i < sound.length && start + i < mix.length; i++) {
      mix[start + i] += sound[i];
    }
  }
  return Int16List.fromList([
    for (final sample in mix) (sample.clamp(-1, 1) * 32000).round(),
  ]);
}

Float64List _make(double seconds, double Function(double time) wave) {
  final sound = Float64List((seconds * movieSampleRate).round());
  for (var i = 0; i < sound.length; i++) {
    final time = i / movieSampleRate;
    // Without a soft start and end, it clicks.
    final fade = min(1.0, min(time / 0.002, (seconds - time) / 0.01));
    sound[i] = wave(time) * fade;
  }
  return sound;
}

/// A low tone that falls, with a bit of noise at the start.
Float64List _boom() {
  final random = Random(1);
  var phase = 0.0;
  return _make(0.42, (time) {
    phase += 2 * pi * (55 + 150 * exp(-time * 22)) / movieSampleRate;
    final noise = (random.nextDouble() * 2 - 1) * exp(-time * 70) * 0.3;
    return sin(phase) * exp(-time * 9) * 0.62 + noise;
  });
}

/// Soft noise that gets louder and quieter, like paper.
Float64List _flip() {
  final random = Random(2);
  var last = 0.0;
  return _make(0.3, (time) {
    final shape = sin(pi * time / 0.3);
    last += (random.nextDouble() * 2 - 1 - last) * (0.12 + 0.35 * shape);
    return last * shape * shape * 0.42;
  });
}

/// A short tone that rises.
Float64List _pop() {
  var phase = 0.0;
  return _make(0.09, (time) {
    phase += 2 * pi * (380 + 5200 * time) / movieSampleRate;
    return sin(phase) * exp(-time * 38) * 0.34;
  });
}
