import 'dart:typed_data';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:pulsepages/components/comic_button.dart';
import 'package:pulsepages/components/comic_chip.dart';
import 'package:pulsepages/components/comic_movie.dart';
import 'package:pulsepages/components/comic_page.dart';
import 'package:pulsepages/components/comic_photo.dart';
import 'package:pulsepages/components/desk.dart';
import 'package:pulsepages/components/landing.dart';
import 'package:pulsepages/components/show_message.dart';
import 'package:pulsepages/components/sticker_text.dart';
import 'package:pulsepages/models/comic_moment.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/models/movie_sound.dart';
import 'package:pulsepages/screens/edit_panel_page.dart';
import 'package:pulsepages/services/share_service.dart';
import 'package:pulsepages/theme.dart';

/// Shows a day as a comic or as a video. The user can change every panel, and
/// leave out what's private, before it's shared or saved.
class SharePage extends StatefulWidget {
  final DateTime day;
  final String? title;
  final List<DayEvent> events;
  final ShareService service;

  const SharePage({
    super.key,
    required this.day,
    required this.title,
    required this.events,
    required this.service,
  });

  @override
  State<SharePage> createState() => _SharePageState();
}

class _SharePageState extends State<SharePage>
    with SingleTickerProviderStateMixin {
  late final List<ComicMoment> _allMoments = [
    for (final (i, event) in widget.events.indexed) ComicMoment.of(event, i),
  ];

  /// The ids of the moments that were left out.
  final _hidden = <String>{};
  bool _showTitle = true;
  bool _showPlaces = true;
  int _layout = 0;

  bool _isVideo = false;
  late ComicMovie _movie = _planMovie();

  /// Plays the video. It's also used to go through it for the file.
  late final _player = AnimationController(vsync: this);

  /// The file of [_movie], once it was made.
  String? _videoPath;

  bool _isBusy = false;

  /// From 0 to 1 while a video is made.
  final _progress = ValueNotifier<double?>(null);

  final _pageKeys = <GlobalKey>[];
  final _frameKey = GlobalKey();

  List<ComicMoment> get _moments => [
    for (final moment in _allMoments)
      if (!_hidden.contains(moment.id)) moment,
  ];

  String? get _title => _showTitle ? widget.title : null;

  ComicMovie _planMovie() => ComicMovie(
    day: widget.day,
    title: _title,
    moments: _moments,
    showPlaces: _showPlaces,
    layout: _layout,
  );

  @override
  void dispose() {
    _player.dispose();
    _progress.dispose();
    super.dispose();
  }

  void _change(VoidCallback change) {
    setState(() {
      change();
      _movie = _planMovie();
      _videoPath = null;
    });
    if (_isVideo) _play();
  }

  void _show({required bool isVideo}) {
    setState(() => _isVideo = isVideo);
    isVideo ? _play() : _player.stop();
  }

  void _play({double from = 0}) {
    if (_moments.isEmpty) return _player.stop();
    _player
      ..duration = Duration(milliseconds: (_movie.duration * 1000).round())
      ..value = from
      ..repeat();
  }

  void _edit(ComicMoment moment) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => EditPanelPage(
              moment: moment,
              showPlace: _showPlaces,
              onChanged: (changed) {
                final index = _allMoments.indexWhere((m) => m.id == moment.id);
                _change(() => _allMoments[index] = changed);
              },
              onLeaveOut: () => _change(() => _hidden.add(moment.id)),
            ),
      ),
    );
  }

  Future<void> _share() => _run(
    problem: "Couldn't share it. Try again.",
    () async =>
        _isVideo
            ? await widget.service.shareVideo(await _makeVideo())
            : await widget.service.sharePages(await _drawPages()),
  );

  Future<void> _save() => _run(
    done: 'Saved to your gallery',
    problem: "Couldn't save it. Try again.",
    () async =>
        _isVideo
            ? await widget.service.saveVideo(await _makeVideo())
            : await widget.service.savePages(await _drawPages()),
  );

  Future<void> _run(
    Future<void> Function() action, {
    required String problem,
    String? done,
  }) async {
    setState(() => _isBusy = true);
    try {
      await action();
      if (done != null && mounted) showMessage(context, done);
    } on GalException catch (e) {
      debugPrint('Saving the comic failed: $e');
      if (mounted) {
        showMessage(
          context,
          e.type == GalExceptionType.permissionDenied
              ? 'Allow photo access to save it.'
              : problem,
        );
      }
    } on _LeftPage {
      debugPrint('The video was stopped');
    } catch (e) {
      debugPrint('Sharing the comic failed: $e');
      if (mounted) showMessage(context, problem);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  /// A photo that can't be loaded stays a drawing.
  Future<void> _loadPhotos() async {
    await ComicPhoto.prepare(context, [
      for (final moment in _moments)
        if (moment.photoUrl case final url?) url,
    ]);
    await WidgetsBinding.instance.endOfFrame;
  }

  Future<List<Uint8List>> _drawPages() async {
    await _loadPhotos();
    final count = comicPages(_moments).length;
    return [
      for (final key in _pageKeys.take(count))
        // 1080 x 1440 pixels.
        await _draw(key, pixelRatio: 2.4, format: ImageByteFormat.png),
    ];
  }

  Future<String> _makeVideo() async {
    if (_videoPath case final path?) return path;
    final movie = _movie;
    final position = _player.value;
    _player.stop();
    _progress.value = 0;
    try {
      await _loadPhotos();
      final count = (movie.duration * ShareService.framesPerSecond).floor();
      final path = await widget.service.makeVideo(
        frameCount: count,
        sound: mixMovieSound(movie.cues, movie.duration),
        drawFrame: (frame) async {
          if (!mounted) throw const _LeftPage();
          _player.value = frame / count;
          _progress.value = frame / count;
          await WidgetsBinding.instance.endOfFrame;
          if (!mounted) throw const _LeftPage();
          return _draw(
            _frameKey,
            pixelRatio: ShareService.videoWidth / ComicMovieFrame.size.width,
            format: ImageByteFormat.rawRgba,
          );
        },
      );
      return _videoPath = path;
    } finally {
      if (mounted) {
        _progress.value = null;
        _play(from: position);
      }
    }
  }

  Future<Uint8List> _draw(
    GlobalKey key, {
    required double pixelRatio,
    required ImageByteFormat format,
  }) async {
    final part =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await part.toImage(pixelRatio: pixelRatio);
    final bytes = await image.toByteData(format: format);
    image.dispose();
    return bytes!.buffer.asUint8List();
  }

  @override
  Widget build(BuildContext context) {
    final pages = comicPages(_moments);
    while (_pageKeys.length < pages.length) {
      _pageKeys.add(GlobalKey());
    }

    return Desk(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          scrolledUnderElevation: 0,
          toolbarHeight: 64,
          titleSpacing: 0,
          title: const FittedBox(child: StickerText('Your comic', size: 32)),
        ),
        // The pages can't be changed while they're being drawn.
        body: AbsorbPointer(
          absorbing: _isBusy,
          // All pages have to be drawn, so this isn't a ListView.
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 450),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildTabs(),
                    const SizedBox(height: 14),
                    if (pages.isEmpty)
                      const _Hint('Everything is left out.')
                    else if (_isVideo) ...[
                      _buildMovie(),
                      const _Hint('The finished video has sound effects.'),
                    ] else ...[
                      for (final (i, moments) in pages.indexed)
                        Padding(
                          padding: EdgeInsets.only(top: i == 0 ? 0 : 20),
                          child: _buildPage(i, moments),
                        ),
                      const _Hint('Tap a panel to change it.'),
                    ],
                    _buildChoices(),
                  ],
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 17, 10),
            child: ValueListenableBuilder(
              valueListenable: _progress,
              builder:
                  (context, progress, _) =>
                      progress == null
                          ? _buildActions(canShare: pages.isNotEmpty)
                          : _buildProgress(progress),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabs() {
    return Row(
      children: [
        for (final (isVideo, label, icon) in const [
          (false, 'Picture', Icons.auto_stories),
          (true, 'Video', Icons.movie),
        ])
          Expanded(
            child: ComicChip(
              label,
              icon: icon,
              isSelected: _isVideo == isVideo,
              onTap: () => _show(isVideo: isVideo),
            ),
          ),
      ],
    );
  }

  Widget _buildPage(int index, List<ComicMoment> moments) {
    return Landing(
      lift: 0.12,
      delay: Duration(milliseconds: 120 + index * 90),
      child: DecoratedBox(
        decoration: const BoxDecoration(boxShadow: _shadow),
        child: AspectRatio(
          aspectRatio: ComicPage.size.aspectRatio,
          child: FittedBox(
            child: RepaintBoundary(
              key: _pageKeys[index],
              child: ComicPage(
                day: widget.day,
                title: _title,
                moments: moments,
                number: index + 1,
                showPlaces: _showPlaces,
                layout: _layout,
                onTap: _edit,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMovie() {
    return Center(
      child: SizedBox(
        // With the buttons, it fits on the screen.
        height: (MediaQuery.sizeOf(context).height * 0.56).clamp(260, 640),
        child: AspectRatio(
          aspectRatio: ComicMovieFrame.size.aspectRatio,
          child: DecoratedBox(
            decoration: const BoxDecoration(boxShadow: _shadow),
            child: Semantics(
              button: true,
              label: 'Video of your day, play or pause',
              excludeSemantics: true,
              child: GestureDetector(
                onTap:
                    () =>
                        _player.isAnimating
                            ? _player.stop()
                            : _play(from: _player.value),
                child: FittedBox(
                  child: RepaintBoundary(
                    key: _frameKey,
                    child: AnimatedBuilder(
                      animation: _player,
                      builder:
                          (context, _) => ComicMovieFrame(
                            movie: _movie,
                            time: _player.value * _movie.duration,
                          ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChoices() {
    final hasPlaces = _allMoments.any((moment) => moment.place != null);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        if (_moments.isNotEmpty)
          ComicChip(
            'Mix panels',
            icon: Icons.shuffle,
            onTap: () => _change(() => _layout++),
          ),
        if (widget.title != null)
          ComicChip(
            'Title',
            icon: _showTitle ? Icons.check : Icons.close,
            isSelected: _showTitle,
            onTap: () => _change(() => _showTitle = !_showTitle),
          ),
        if (hasPlaces)
          ComicChip(
            'Places',
            icon: _showPlaces ? Icons.check : Icons.close,
            isSelected: _showPlaces,
            onTap: () => _change(() => _showPlaces = !_showPlaces),
          ),
        for (final moment in _allMoments)
          if (_hidden.contains(moment.id))
            ComicChip(
              'Add "${moment.words}"',
              icon: Icons.add,
              onTap: () => _change(() => _hidden.remove(moment.id)),
            ),
      ],
    );
  }

  Widget _buildActions({required bool canShare}) {
    final isEnabled = canShare && !_isBusy;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 8,
      children: [
        ComicButton.main(
          'Share',
          icon: const Icon(Icons.share, size: 20),
          onPressed: isEnabled ? _share : null,
        ),
        ComicButton(
          'Save to gallery',
          icon: const Icon(Icons.download, size: 20),
          onPressed: isEnabled ? _save : null,
        ),
      ],
    );
  }

  Widget _buildProgress(double progress) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Making the video… ${(progress * 100).round()}%',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: const BoxDecoration(
            border: Border.fromBorderSide(inkSide),
          ),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 18,
            color: AppColors.yellow,
            backgroundColor: AppColors.paper,
          ),
        ),
      ],
    );
  }
}

const _shadow = [
  BoxShadow(color: Color(0x66000000), offset: Offset(0, 5), blurRadius: 9),
];

class _Hint extends StatelessWidget {
  final String text;

  const _Hint(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// The user went back while the video was made.
class _LeftPage implements Exception {
  const _LeftPage();
}
