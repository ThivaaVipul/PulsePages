import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/audio/sound_effect.dart';
import 'package:pulsepages/audio/soundtrack.dart';
import 'package:pulsepages/audio/synth.dart';
import 'package:pulsepages/audio/tune.dart';
import 'package:pulsepages/models/comic_moment.dart';
import 'package:pulsepages/services/sound_service.dart';

void main() {
  int loudest(Int16List sound, double from, double to) => sound
      .sublist((from * sampleRate).round(), (to * sampleRate).round())
      .map((sample) => sample.abs())
      .reduce(max);

  test('every sound word gets a fitting sound', () {
    for (final (word, effect) in const [
      ('Honk', SoundEffect.horn),
      ('CLICK!', SoundEffect.click),
      ('Bzzzzt', SoundEffect.buzz),
      ('Kerplop', SoundEffect.drip),
      ('Zzz', SoundEffect.sigh),
      ('Hahaha', SoundEffect.laugh),
      ('Drip drop', SoundEffect.drip),
      ('Whirr', SoundEffect.whoosh),
      // Not in the list.
      ('Qwop', SoundEffect.boom),
      ('👽', SoundEffect.pop),
    ]) {
      expect(SoundEffect.of(word), effect, reason: word);
    }
    for (final word in comicSounds.where(
      (word) => !['Boom', 'Pow'].contains(word),
    )) {
      expect(SoundEffect.of(word), isNot(SoundEffect.boom), reason: word);
    }
  });

  test('every sound can be heard, and none is too loud', () {
    for (final effect in SoundEffect.values) {
      final sound = effect.make();
      final peak = sound.map((sample) => sample.abs()).reduce(max);
      expect(peak, inInclusiveRange(0.15, 1), reason: effect.name);
      expect(sound.length / sampleRate, lessThan(1.3), reason: effect.name);
    }
  });

  test('plays the effects at their time', () {
    final sound =
        const Soundtrack(
          cues: [Cue(0.5, SoundEffect.boom), Cue(0.9, SoundEffect.pop)],
          duration: 1,
        ).mix();
    expect(sound, hasLength(sampleRate));
    expect(loudest(sound, 0, 0.5), 0);
    expect(loudest(sound, 0.5, 0.6), greaterThan(8000));
    expect(loudest(sound, 0.9, 1), greaterThan(3000));
  });

  test('repeats the music until it fades out at the end', () {
    for (final tune in Tune.values) {
      final sound = Soundtrack(cues: const [], duration: 20, tune: tune).mix();
      for (var second = 0; second < 18; second++) {
        expect(
          loudest(sound, second.toDouble(), second + 1),
          greaterThan(2000),
          reason: '${tune.name} at $second',
        );
      }
      expect(loudest(sound, 19.95, 20), lessThan(1500));
    }
  });

  test('a song from the phone is played instead, not too loud or quiet', () {
    Song song(double loudness) => Song(
      Int16List.fromList([
        for (var i = 0; i < sampleRate; i++)
          (sin(i * 2 * pi * 440 / sampleRate) * loudness * 32000).round(),
      ]),
    );
    int peak(double loudness) => loudest(
      Soundtrack(
        cues: const [],
        duration: 4,
        tune: Tune.beat,
        song: song(loudness),
      ).mix(),
      1,
      2,
    );
    expect(peak(1), inInclusiveRange(4000, 7000));
    expect(peak(0.1), closeTo(peak(1), 100));

    // Silence isn't made louder.
    expect(peak(0), 0);
  });

  test('songs with another rate keep their length', () {
    final song = Song.resample(Int16List(44100), 44100);
    expect(song.samples, hasLength(sampleRate));
    expect(Song.resample(Int16List(0), 44100).samples, isEmpty);
  });

  test('writes a sound file', () {
    final file = wavFile(Int16List.fromList([1, -2, 300]));
    expect(String.fromCharCodes(file.sublist(0, 4)), 'RIFF');
    expect(file, hasLength(50));
    expect(ByteData.sublistView(file).getUint32(40, Endian.little), 6);
    expect(ByteData.sublistView(file).getInt16(46, Endian.little), -2);
  });
}
