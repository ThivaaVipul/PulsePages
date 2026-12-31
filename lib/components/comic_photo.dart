import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// A photo for the comic. It's made smaller, because it can be from a camera.
ImageProvider comicPhoto(String url) => ResizeImage(
  CachedNetworkImageProvider(url),
  width: 1080,
  height: 1440,
  policy: ResizeImagePolicy.fit,
);

/// A photo that fills its space, and can look like a drawing.
class ComicPhoto extends StatefulWidget {
  final String url;
  final bool isDrawn;

  /// Shown until the photo is there, or if it can't be loaded.
  final Widget placeholder;

  const ComicPhoto({
    super.key,
    required this.url,
    required this.isDrawn,
    required this.placeholder,
  });

  static ui.FragmentProgram? _program;

  /// Loads everything that's needed to draw [urls] right away.
  static Future<void> prepare(BuildContext context, List<String> urls) =>
      Future.wait([
        _loadProgram(),
        for (final url in urls)
          precacheImage(comicPhoto(url), context, onError: (error, _) {}),
      ]).timeout(const Duration(seconds: 10), onTimeout: () => const []);

  static Future<void> _loadProgram() async {
    try {
      _program ??= await ui.FragmentProgram.fromAsset(
        'shaders/comic_photo.frag',
      );
    } catch (e) {
      // The photo is shown as it is.
      debugPrint('Loading the photo effect failed: $e');
    }
  }

  @override
  State<ComicPhoto> createState() => _ComicPhotoState();
}

class _ComicPhotoState extends State<ComicPhoto> {
  ImageStream? _stream;
  ImageInfo? _photo;
  ui.FragmentShader? _shader;

  late final _listener = ImageStreamListener(
    (photo, _) => setState(() {
      _photo?.dispose();
      _photo = photo;
    }),
    onError: (error, _) => debugPrint('Loading a photo failed: $error'),
  );

  @override
  void initState() {
    super.initState();
    _createShader();
  }

  Future<void> _createShader() async {
    if (ComicPhoto._program == null) await ComicPhoto._loadProgram();
    if (mounted) {
      setState(() => _shader = ComicPhoto._program?.fragmentShader());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  void didUpdateWidget(ComicPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _photo?.dispose();
      _photo = null;
      _load();
    }
  }

  void _load() {
    final stream = comicPhoto(
      widget.url,
    ).resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _photo?.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo?.image;
    if (photo == null) return widget.placeholder;
    return CustomPaint(
      size: Size.infinite,
      painter: _PhotoPainter(photo, widget.isDrawn ? _shader : null),
    );
  }
}

class _PhotoPainter extends CustomPainter {
  final ui.Image photo;
  final ui.FragmentShader? shader;

  const _PhotoPainter(this.photo, this.shader);

  @override
  void paint(Canvas canvas, Size size) {
    final photoSize = Size(photo.width.toDouble(), photo.height.toDouble());
    // Like BoxFit.cover.
    final part = Alignment.center.inscribe(
      applyBoxFit(BoxFit.cover, photoSize, size).source,
      Offset.zero & photoSize,
    );
    final shader = this.shader;
    if (shader == null) {
      canvas.drawImageRect(
        photo,
        part,
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.medium,
      );
      return;
    }
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, part.left / photoSize.width)
      ..setFloat(3, part.top / photoSize.height)
      ..setFloat(4, part.width / photoSize.width)
      ..setFloat(5, part.height / photoSize.height)
      ..setImageSampler(0, photo, filterQuality: FilterQuality.medium);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_PhotoPainter oldDelegate) =>
      oldDelegate.photo != photo || oldDelegate.shader != shader;
}
