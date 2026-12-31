import 'dart:math';
import 'dart:typed_data';

/// Samples per second.
const sampleRate = 48000;

/// Calculates a sound of [seconds] from a function that gets the time.
Float64List makeSound(double seconds, double Function(double time) wave) {
  final sound = Float64List((seconds * sampleRate).round());
  for (var i = 0; i < sound.length; i++) {
    final time = i / sampleRate;
    // Without a soft start and end, it clicks.
    final fade = min(1.0, min(time / 0.002, (seconds - time) / 0.012));
    sound[i] = wave(time) * fade;
  }
  return sound;
}

/// Adds [sound] to [mix] at [time], in seconds. What's after the end is left
/// out, or starts again from the beginning if it [wraps].
void addSound(
  Float64List mix,
  Float64List sound,
  double time, {
  double gain = 1,
  bool wraps = false,
}) {
  final start = (time * sampleRate).round();
  for (var i = 0; i < sound.length; i++) {
    var at = start + i;
    if (at >= mix.length) {
      if (!wraps) return;
      at %= mix.length;
    }
    mix[at] += sound[i] * gain;
  }
}

/// A tone that can change its pitch while it's played.
class Tone {
  double _phase = 0;

  /// The next sample, from -1 to 1.
  double sine(double pitch) => sin(_next(pitch));

  double square(double pitch) => sin(_next(pitch)) >= 0 ? 1 : -1;

  double triangle(double pitch) => asin(sin(_next(pitch))) * 2 / pi;

  double _next(double pitch) => _phase += 2 * pi * pitch / sampleRate;
}

/// Lets only the part of a sound around one pitch through. Noise turns into
/// wind that way.
class BandFilter {
  double _low = 0;
  double _band = 0;

  double next(double sample, double pitch, {double width = 0.25}) {
    final step = 2 * sin(pi * min(pitch, sampleRate / 6) / sampleRate);
    _low += step * _band;
    _band += step * (sample - _low - width * _band);
    return _band * width;
  }
}

/// The pitch of a note, where 69 is the A at 440 Hz.
double pitchOf(num note) => 440 * pow(2, (note - 69) / 12).toDouble();

/// A string that is plucked, like on a ukulele: a short noise that goes around
/// in a loop and gets softer every time.
Float64List pluck(double pitch, double seconds, {double brightness = 0.5}) {
  final random = Random(pitch.round());
  final string = Float64List((sampleRate / pitch).round());
  var last = 0.0;
  for (var i = 0; i < string.length; i++) {
    last += (random.nextDouble() * 2 - 1 - last) * brightness;
    string[i] = last;
  }
  var at = 0;
  return makeSound(seconds, (time) {
    final sample = string[at];
    final next = (at + 1) % string.length;
    string[at] = (sample + string[next]) * 0.4985;
    at = next;
    return sample;
  });
}
