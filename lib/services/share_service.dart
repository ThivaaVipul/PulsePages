import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_quick_video_encoder/flutter_quick_video_encoder.dart';
import 'package:gal/gal.dart';
import 'package:pulsepages/models/movie_sound.dart';
import 'package:share_plus/share_plus.dart';

/// Takes the comic of a day out of the app, as pictures or as a video.
class ShareService {
  static const videoWidth = 720;
  static const videoHeight = 1280;
  static const framesPerSecond = 24;

  /// For the names of the files.
  final String name;

  const ShareService(this.name);

  /// Opens Android's menu with the apps that can take [pages], which are PNG
  /// files.
  Future<void> sharePages(List<Uint8List> pages) => SharePlus.instance.share(
    ShareParams(
      files: [
        for (final page in pages) XFile.fromData(page, mimeType: 'image/png'),
      ],
      fileNameOverrides: [
        for (var i = 1; i <= pages.length; i++) '$name-$i.png',
      ],
    ),
  );

  /// Saves [pages] in the gallery.
  Future<void> savePages(List<Uint8List> pages) async {
    for (final (i, page) in pages.indexed) {
      await Gal.putImageBytes(page, name: '$name-${i + 1}');
    }
  }

  /// Makes a video on the phone and returns the path of the MP4 file.
  /// [drawFrame] gives the colors of every pixel, as RGBA.
  Future<String> makeVideo({
    required int frameCount,
    required Future<Uint8List> Function(int frame) drawFrame,
    required Int16List sound,
  }) async {
    // The app's cache, which Android can empty.
    final path = '${Directory.systemTemp.path}/comic_video/$name.mp4';
    await FlutterQuickVideoEncoder.setLogLevel(LogLevel.none);
    await FlutterQuickVideoEncoder.setup(
      width: videoWidth,
      height: videoHeight,
      fps: framesPerSecond,
      videoBitrate: 4000000,
      profileLevel: ProfileLevel.any,
      audioChannels: 1,
      audioBitrate: 96000,
      sampleRate: movieSampleRate,
      filepath: path,
    );
    try {
      const samples = movieSampleRate ~/ framesPerSecond;
      for (var i = 0; i < frameCount; i++) {
        await FlutterQuickVideoEncoder.appendVideoFrame(await drawFrame(i));
        final part = Int16List(samples);
        final start = i * samples;
        final end = (start + samples).clamp(start, sound.length);
        if (start < sound.length) part.setRange(0, end - start, sound, start);
        await FlutterQuickVideoEncoder.appendAudioFrame(
          part.buffer.asUint8List(),
        );
      }
    } finally {
      // Also when it was stopped, because the phone has only a few encoders.
      await FlutterQuickVideoEncoder.finish();
    }
    return path;
  }

  Future<void> shareVideo(String path) => SharePlus.instance.share(
    ShareParams(files: [XFile(path, mimeType: 'video/mp4')]),
  );

  /// Saves the video in the gallery.
  Future<void> saveVideo(String path) => Gal.putVideo(path);
}
