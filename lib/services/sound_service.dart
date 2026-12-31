import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pulsepages/audio/soundtrack.dart';
import 'package:pulsepages/audio/synth.dart';

/// A song the user picked on the phone.
class SongFile {
  final String uri;
  final String name;

  /// In seconds.
  final double duration;

  const SongFile({
    required this.uri,
    required this.name,
    required this.duration,
  });
}

/// Reads songs and plays sounds with Android, see SoundChannel.kt.
class SoundService {
  static const _channel = MethodChannel('pulsepages/sound');

  const SoundService();

  /// Returns null if the user goes back without a song.
  Future<SongFile?> pickSong() async {
    final song = await _channel.invokeMapMethod<String, Object?>('pickSong');
    if (song == null) return null;
    return SongFile(
      uri: song['uri']! as String,
      name: song['name']! as String,
      duration: song['duration']! as double,
    );
  }

  /// Reads [length] seconds of [file], from [start].
  Future<Song> readSong(
    SongFile file, {
    required double start,
    required double length,
  }) async {
    final part = await _channel.invokeMapMethod<String, Object?>('readSong', {
      'uri': file.uri,
      'start': start,
      'length': length,
    });
    final bytes = part!['samples']! as Uint8List;
    return Song.resample(
      // The copy starts at an even address, which 16-bit numbers need.
      Uint8List.fromList(bytes).buffer.asInt16List(),
      part['rate']! as int,
    );
  }

  /// Mixes [soundtrack] in the background, so the app doesn't stop meanwhile.
  Future<Int16List> mix(Soundtrack soundtrack) =>
      compute((track) => track.mix(), soundtrack);

  /// Plays [samples] from [start], in seconds. Only one sound is played.
  Future<void> play(Int16List samples, {double start = 0}) async {
    final file = File('${Directory.systemTemp.path}/comic_sound.wav');
    await file.writeAsBytes(wavFile(samples));
    await _channel.invokeMethod('play', {'path': file.path, 'start': start});
  }

  Future<void> stop() => _channel.invokeMethod('stop');
}

/// A sound file with one channel.
Uint8List wavFile(Int16List samples) {
  const headerSize = 44;
  final size = samples.length * 2;
  final file = Uint8List(headerSize + size);
  final header = ByteData.sublistView(file);
  void text(int at, String letters) => file.setAll(at, letters.codeUnits);

  text(0, 'RIFF');
  header.setUint32(4, headerSize - 8 + size, Endian.little);
  text(8, 'WAVEfmt ');
  header
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, sampleRate, Endian.little)
    ..setUint32(28, sampleRate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  text(36, 'data');
  header.setUint32(40, size, Endian.little);
  file.setAll(headerSize, Uint8List.sublistView(samples));
  return file;
}
