import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:pulsepages/audio/sound_effect.dart';
import 'package:pulsepages/audio/soundtrack.dart';
import 'package:pulsepages/components/comic_page.dart';
import 'package:pulsepages/components/comic_panel.dart';
import 'package:pulsepages/components/comic_picture.dart';
import 'package:pulsepages/components/desk.dart';
import 'package:pulsepages/components/print_card.dart';
import 'package:pulsepages/components/scene_change.dart';
import 'package:pulsepages/components/sticker_text.dart';
import 'package:pulsepages/models/comic_moment.dart';
import 'package:pulsepages/theme.dart';

/// The plan of a video: the title, every moment on the whole screen, and the
/// finished pages at the end. All times are in seconds.
class ComicMovie {
  /// A WhatsApp status can't be much longer.
  static const maxDuration = 58.0;
  static const _titleDuration = 1.9;

  final DateTime day;
  final String? title;
  final List<ComicMoment> moments;
  final bool showPlaces;
  final int layout;

  /// The tempo of the music, in beats per minute. New scenes start on a beat.
  final double? tempo;

  final _starts = <double>[];
  final _pageStarts = <double>[];
  late final List<List<ComicMoment>> pages = comicPages(moments);

  /// Long days are played faster.
  late final double _speed;
  late final double duration;

  ComicMovie({
    required this.day,
    required this.title,
    required this.moments,
    this.showPlaces = true,
    this.layout = 0,
    this.tempo,
  }) {
    var time = _nextBeat(_titleDuration);
    for (final moment in moments) {
      _starts.add(time);
      // Long words need more time to read.
      time = _nextBeat(time + 2.3 + max(0, moment.words.length - 25) * 0.025);
    }
    for (final page in pages) {
      _pageStarts.add(time);
      time = _nextBeat(time + 0.5 + page.length * _landingGap + 1.9);
    }
    _speed = max(1, time / maxDuration);
    duration = time / _speed;
  }

  static const _landingGap = 0.16;

  double _nextBeat(double time) {
    final tempo = this.tempo;
    if (tempo == null) return time;
    // Not a beat later because of a rounding error.
    return (time * tempo / 60 - 0.001).ceil() * 60 / tempo;
  }

  /// The scenes after the title take turns with these.
  SceneChange changeTo(int scene) =>
      SceneChange.values[(scene - 1 + layout) % SceneChange.values.length];

  List<Cue> get cues => [
    const Cue(0.15, SoundEffect.boom),
    for (final (i, start) in _starts.indexed) ...[
      Cue(start / _speed, changeTo(i + 1).sound),
      if (moments[i].sound.trim().isNotEmpty)
        Cue((start + 0.62) / _speed, SoundEffect.of(moments[i].sound)),
      if (moments[i].words.isNotEmpty)
        Cue((start + 0.85) / _speed, SoundEffect.pop),
    ],
    for (final (i, start) in _pageStarts.indexed) ...[
      Cue(start / _speed, changeTo(moments.length + i + 1).sound),
      for (var panel = 0; panel < pages[i].length; panel++)
        Cue((start + 0.55 + panel * _landingGap) / _speed, SoundEffect.pop),
    ],
  ];
}

/// One picture of [movie], at [time].
class ComicMovieFrame extends StatelessWidget {
  static const size = Size(450, 800);

  final ComicMovie movie;
  final double time;

  const ComicMovieFrame({super.key, required this.movie, required this.time});

  @override
  Widget build(BuildContext context) {
    final time = this.time * movie._speed;
    final starts = [0.0, ...movie._starts, ...movie._pageStarts];
    var scene = starts.lastIndexWhere((start) => start <= time);
    if (scene < 0) scene = 0;
    final now = time - starts[scene];

    final next = _buildScene(scene, now);
    final change = scene == 0 ? null : movie.changeTo(scene);

    return MediaQuery.withNoTextScaling(
      child: SizedBox.fromSize(
        size: size,
        child: ClipRect(
          child: ColoredBox(
            color: AppColors.paper,
            child:
                change == null || now >= change.length
                    ? next
                    : ChangingScenes(
                      change: change,
                      progress: now / change.length,
                      last: _buildScene(scene - 1, time - starts[scene - 1]),
                      next: ColoredBox(color: AppColors.paper, child: next),
                    ),
          ),
        ),
      ),
    );
  }

  Widget _buildScene(int scene, double now) {
    // The first picture is the preview in WhatsApp, so the title is there.
    if (scene == 0) return _TitleScene(movie, now == 0 ? 1 : now);
    final moment = scene - 1;
    if (moment < movie.moments.length) {
      return _MomentScene(movie, moment, now);
    }
    return _PageScene(movie, moment - movie.moments.length, now);
  }
}

/// From 0 to 1 in [length] seconds.
double _part(double now, double start, double length) =>
    ((now - start) / length).clamp(0, 1).toDouble();

/// Gets a little too large before it has its size.
double _pop(double now, double start, [double length = 0.3]) =>
    Curves.easeOutBack.transform(_part(now, start, length));

/// Falls on the picture.
double _slam(double now, double start) =>
    Curves.easeInQuad.transform(_part(now, start, 0.16));

/// How the picture shakes after something heavy fell on it.
Offset _shake(double now, double start) {
  final since = now - start;
  if (since < 0 || since > 0.5) return Offset.zero;
  final strength = 9 * exp(-since * 9);
  return Offset(sin(since * 75) * strength, cos(since * 61) * strength * 0.7);
}

class _TitleScene extends StatelessWidget {
  final ComicMovie movie;
  final double now;

  const _TitleScene(this.movie, this.now);

  @override
  Widget build(BuildContext context) {
    final title = movie.title ?? DateFormat('EEEE').format(movie.day);
    final slam = _slam(now, 0);
    final tag = _pop(now, 0.4);
    return CustomPaint(
      painter: ComicBackground(1, turn: now * 0.25),
      child: Transform.translate(
        offset: _shake(now, 0.16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Transform.scale(
              scale: 1 + (1 - slam) * 1.5,
              child: Transform.rotate(
                angle: -0.06,
                child: SizedBox(
                  width: ComicMovieFrame.size.width - 26,
                  height: 540,
                  child: FittedBox(
                    child: Column(
                      children: [
                        for (final line in _lines(title))
                          Align(
                            heightFactor: 0.8,
                            widthFactor: 1,
                            child: StickerText(line, size: 90),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Transform.scale(
              scale: tag,
              child: ComicTag(
                DateFormat('EEEE, d MMMM').format(movie.day),
                size: 26,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Short lines, because the video is high.
  static List<String> _lines(String title) {
    final lines = <String>[];
    for (final word in title.split(' ')) {
      if (lines.isNotEmpty && lines.last.length + word.length < 11) {
        lines.last = '${lines.last} $word';
      } else {
        lines.add(word);
      }
    }
    return lines;
  }
}

class _MomentScene extends StatelessWidget {
  final ComicMovie movie;
  final int index;
  final double now;

  const _MomentScene(this.movie, this.index, this.now);

  @override
  Widget build(BuildContext context) {
    const size = ComicMovieFrame.size;
    const edge = 14.0;
    final lean = index.isEven ? 16.0 : -16.0;
    final shape = PanelShape(
      Offset(edge, edge + max(0, lean)),
      Offset(size.width - edge, edge + max(0, -lean)),
      Offset(size.width - edge, size.height - edge - max(0, lean)),
      Offset(edge, size.height - edge - max(0, -lean)),
      kind: PanelKind.full,
    );
    return Transform.translate(
      offset: _shake(now, 0.62),
      child: ComicPanel(
        shape: shape,
        moment: movie.moments[index],
        showPlace: movie.showPlaces,
        pose: PanelPose(
          picture: _pop(now, 0.2, 0.36) * (1 + sin(now * 5) * 0.012),
          sound: _slam(now, 0.46),
          words: _pop(now, 0.8),
          turn: now * 0.22,
          time: now,
          zoom: 1.02 + now * 0.035,
        ),
      ),
    );
  }
}

class _PageScene extends StatelessWidget {
  final ComicMovie movie;
  final int index;
  final double now;

  const _PageScene(this.movie, this.index, this.now);

  @override
  Widget build(BuildContext context) {
    return Desk(
      child: Center(
        child: Transform.rotate(
          angle: -0.025,
          child: Transform.scale(
            scale: 0.9,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: Color(0x73000000),
                    offset: Offset(0, 9),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: ComicPage(
                day: movie.day,
                title: movie.title,
                moments: movie.pages[index],
                number: index + 1,
                showPlaces: movie.showPlaces,
                layout: movie.layout,
                landing:
                    (panel) => Curves.easeInQuad.transform(
                      _part(now, 0.35 + panel * ComicMovie._landingGap, 0.2),
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
