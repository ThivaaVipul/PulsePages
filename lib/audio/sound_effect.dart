import 'dart:math';
import 'dart:typed_data';

import 'package:pulsepages/audio/synth.dart';

/// The sounds of a video. They're calculated, so the app doesn't need files.
enum SoundEffect {
  boom('boom bang bam pow thud thump thwack whack smash crash slam kaboom'),
  whoosh('whoosh swoosh swish whirr whir zoom fwoosh splash wave breeze'),
  click('click tap tick clack type clatter tock snap beep blip'),
  horn('honk toot'),
  engine('vroom brum rumble chug growl roar'),
  drip('plop drip drop slurp glug gulp sip bubble splosh pour'),
  chime('ding ting ring yay tada bling jingle twinkle chime sparkle wow cheer'),
  sigh('sigh zzz yawn snore phew aww hmm sniff ugh snooze'),
  squeak('squeak chirp tweet meow eek peep woof yip'),
  crunch('crunch munch chomp crackle nom yum sizzle rustle flip scribble'),
  buzz('buzz bzzt bzz zap hum whizz zing'),
  laugh('haha hehe lol giggle chuckle hihi'),

  /// Words show up.
  pop(''),

  /// The changes between two scenes.
  swoopUp(''),
  swoopDown(''),
  slice(''),
  sparkle(''),
  bounce('');

  /// The sound words this is for.
  final String _words;

  const SoundEffect(this._words);

  /// The effect for a sound word like "Whoosh" or "Bzzzt".
  static SoundEffect of(String word) {
    final letters = _short(word);
    if (letters.isEmpty) return pop;
    for (final effect in values) {
      if (effect._words.split(' ').map(_short).contains(letters)) {
        return effect;
      }
    }
    // "Clickety" starts like "click", and "Kerplop" ends like "plop".
    for (final effect in values) {
      for (final known in effect._words.split(' ').map(_short)) {
        if (known.length > 2 &&
            (letters.startsWith(known) || letters.endsWith(known))) {
          return effect;
        }
      }
    }
    return boom;
  }

  /// Without repeated letters, so "Bzzzzt" and "Bzzt" are the same.
  static String _short(String word) => word
      .toLowerCase()
      .replaceAll(RegExp('[^a-z]'), '')
      .replaceAllMapped(RegExp(r'(.)\1+'), (match) => match[1]!);

  Float64List make() => switch (this) {
    boom => _boom(),
    whoosh => _wind(0.6, 300, 1500),
    click => _clicks(),
    horn => _horn(),
    engine => _engine(),
    drip => _drops(),
    chime => _notes([76, 79, 84, 88], 0.08),
    sigh => _sigh(),
    squeak => _squeak(),
    crunch => _crunch(),
    buzz => _buzz(),
    laugh => _laugh(),
    pop => _pop(),
    swoopUp => _swoop(240, 760),
    swoopDown => _swoop(820, 260),
    slice => _slice(),
    sparkle => _notes([84, 86, 88, 91, 93, 96], 0.045, gain: 0.16),
    bounce => _bounce(),
  };
}

/// A low tone that falls.
Float64List _boom() {
  final tone = Tone();
  final hit = Tone();
  return makeSound(0.55, (time) {
    final low = tone.sine(48 + 150 * exp(-time * 20)) * exp(-time * 6.5);
    return low * 0.7 + hit.triangle(330) * exp(-time * 32) * 0.3;
  });
}

/// A gust that comes and goes.
Float64List _wind(double seconds, double low, double high) {
  final random = Random(3);
  final filter = BandFilter();
  final second = BandFilter();
  return makeSound(seconds, (time) {
    final shape = sin(pi * pow(time / seconds, 0.7));
    final pitch = low + (high - low) * shape;
    final noise = random.nextDouble() * 2 - 1;
    // Filtered twice, so nothing of the hiss is left.
    final wind = second.next(filter.next(noise, pitch, width: 0.16), pitch);
    return wind * 3.6 * shape * shape;
  });
}

Float64List _clicks() {
  final mix = Float64List((0.24 * sampleRate).round());
  for (final (time, pitch) in const [(0.0, 1900.0), (0.11, 1500.0)]) {
    final tone = Tone();
    addSound(
      mix,
      makeSound(
        0.05,
        (time) => tone.sine(pitch * (1 - time * 4)) * exp(-time * 130) * 0.7,
      ),
      time,
    );
  }
  return mix;
}

Float64List _horn() {
  final low = Tone();
  final high = Tone();
  return makeSound(0.5, (time) {
    // Two short honks.
    final isOn = time < 0.16 || time > 0.22;
    final edge = min(1.0, (time < 0.2 ? time : time - 0.22).abs() * 80);
    final sound = low.triangle(370) + high.triangle(466);
    return isOn ? _soft(sound * 1.6) * edge * 0.34 : 0;
  });
}

Float64List _engine() {
  final tone = Tone();
  final second = Tone();
  return makeSound(0.7, (time) {
    final pitch = 105 + 130 * sin(pi * time / 0.7);
    final sound = tone.triangle(pitch) + second.square(pitch / 2) * 0.35;
    return _soft(sound * 1.8) * sin(pi * time / 0.7) * 0.5;
  });
}

/// Three drops, each a tone that rises quickly.
Float64List _drops() {
  final mix = Float64List((0.5 * sampleRate).round());
  for (final (time, pitch) in const [
    (0.0, 420.0),
    (0.13, 620.0),
    (0.24, 500.0),
  ]) {
    final tone = Tone();
    addSound(
      mix,
      makeSound(
        0.12,
        (time) => tone.sine(pitch * (1 + time * 9)) * exp(-time * 26) * 0.55,
      ),
      time,
    );
  }
  return mix;
}

/// Bells, one after the other.
Float64List _notes(List<int> notes, double gap, {double gain = 0.26}) {
  final mix = Float64List(((notes.length * gap + 0.7) * sampleRate).round());
  for (final (i, note) in notes.indexed) {
    final tone = Tone();
    final second = Tone();
    final pitch = pitchOf(note);
    addSound(
      mix,
      makeSound(
        0.65,
        (time) =>
            (tone.sine(pitch) +
                second.sine(pitch * 2.76) * exp(-time * 22) * 0.4) *
            exp(-time * 7) *
            gain,
      ),
      i * gap,
    );
  }
  return mix;
}

/// A soft tone that sinks, like someone breathing out.
Float64List _sigh() {
  final tone = Tone();
  final wobble = Tone();
  return makeSound(0.75, (time) {
    final pitch = 520 - 330 * time / 0.75 + wobble.sine(6) * 9;
    return tone.sine(pitch) * sin(pi * pow(time / 0.75, 0.6)) * 0.42;
  });
}

Float64List _squeak() {
  final mix = Float64List((0.36 * sampleRate).round());
  for (final start in const [0.0, 0.17]) {
    final tone = Tone();
    addSound(
      mix,
      makeSound(0.14, (time) {
        final way = sin(pi * time / 0.14);
        return tone.sine(1150 + 750 * way) * way * 0.36;
      }),
      start,
    );
  }
  return mix;
}

/// Many tiny knocks.
Float64List _crunch() {
  final random = Random(5);
  final mix = Float64List((0.42 * sampleRate).round());
  for (var i = 0; i < 14; i++) {
    final tone = Tone();
    final pitch = 260 + random.nextDouble() * 900;
    addSound(
      mix,
      makeSound(0.03, (time) => tone.triangle(pitch) * exp(-time * 150) * 0.5),
      i * 0.026 + random.nextDouble() * 0.012,
    );
  }
  return mix;
}

Float64List _buzz() {
  final tone = Tone();
  final shake = Tone();
  return makeSound(0.4, (time) {
    final sound = _soft(tone.square(210) * 1.2) * (0.6 + 0.4 * shake.sine(38));
    return sound * sin(pi * pow(time / 0.4, 0.5)) * 0.6;
  });
}

/// Four short notes that get lower.
Float64List _laugh() {
  final mix = Float64List((0.6 * sampleRate).round());
  for (final (i, note) in const [79, 77, 74, 71].indexed) {
    final tone = Tone();
    addSound(
      mix,
      makeSound(
        0.11,
        (time) =>
            tone.triangle(pitchOf(note) * (1 + 0.12 * exp(-time * 40))) *
            exp(-time * 20) *
            0.48,
      ),
      i * 0.125,
    );
  }
  return mix;
}

/// A short tone that rises.
Float64List _pop() {
  final tone = Tone();
  return makeSound(
    0.09,
    (time) => tone.sine(380 + 5200 * time) * exp(-time * 38) * 0.32,
  );
}

/// A slide whistle.
Float64List _swoop(double from, double to) {
  final tone = Tone();
  final second = Tone();
  return makeSound(0.3, (time) {
    final way = time / 0.3;
    final pitch = from * pow(to / from, way);
    final sound = tone.sine(pitch) + second.sine(pitch * 2) * 0.18;
    return sound * sin(pi * way) * 0.27;
  });
}

/// Something sharp goes through the paper.
Float64List _slice() {
  final tone = Tone();
  final wind = _wind(0.26, 900, 2600);
  final sound = makeSound(
    0.26,
    (time) => tone.sine(2300 - 5200 * time) * exp(-time * 22) * 0.16,
  );
  addSound(sound, wind, 0, gain: 0.55);
  return sound;
}

/// A spring.
Float64List _bounce() {
  final tone = Tone();
  final wobble = Tone();
  return makeSound(0.42, (time) {
    final pitch = 190 + 160 * time + wobble.sine(17) * 70 * exp(-time * 6);
    return tone.triangle(pitch) * exp(-time * 7) * 0.5;
  });
}

/// Rounds the peaks instead of cutting them off.
double _soft(double sample) => sample / (1 + sample.abs());
