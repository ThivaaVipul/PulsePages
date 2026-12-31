import 'dart:typed_data';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:pulsepages/components/comic_button.dart';
import 'package:pulsepages/components/comic_page.dart';
import 'package:pulsepages/components/desk.dart';
import 'package:pulsepages/components/landing.dart';
import 'package:pulsepages/components/show_message.dart';
import 'package:pulsepages/components/sticker_text.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/theme.dart';

/// Shows a day as a comic, and lets the user leave things out before it's
/// shared or saved.
class SharePage extends StatefulWidget {
  final DateTime day;
  final String? title;
  final List<DayEvent> events;

  /// These get the pages as PNG files.
  final Future<void> Function(List<Uint8List> pages) onShare;
  final Future<void> Function(List<Uint8List> pages) onSave;

  const SharePage({
    super.key,
    required this.day,
    required this.title,
    required this.events,
    required this.onShare,
    required this.onSave,
  });

  @override
  State<SharePage> createState() => _SharePageState();
}

class _SharePageState extends State<SharePage> {
  /// The events that were left out.
  final _hidden = <String>{};
  bool _showTitle = true;
  bool _showPlaces = true;
  bool _isBusy = false;

  final _pageKeys = <GlobalKey>[];

  List<DayEvent> get _events => [
    for (final event in widget.events)
      if (!_hidden.contains(event.id)) event,
  ];

  Future<void> _run(
    Future<void> Function(List<Uint8List> pages) action, {
    required String problem,
    String? done,
  }) async {
    setState(() => _isBusy = true);
    try {
      await action(await _drawPages());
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
    } catch (e) {
      debugPrint('Sharing the comic failed: $e');
      if (mounted) showMessage(context, problem);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<List<Uint8List>> _drawPages() async {
    final count = comicPages(_events).length;
    // A photo that can't be loaded stays a drawing.
    await Future.wait([
      for (final url in _events.map((event) => event.imageUrl).nonNulls)
        precacheImage(comicPhoto(url), context, onError: (error, _) {}),
    ]).timeout(const Duration(seconds: 10), onTimeout: () => []);
    await WidgetsBinding.instance.endOfFrame;

    final pages = <Uint8List>[];
    for (final key in _pageKeys.take(count)) {
      final page =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      // 1080 x 1440 pixels.
      final image = await page.toImage(pixelRatio: 2.4);
      final bytes = await image.toByteData(format: ImageByteFormat.png);
      image.dispose();
      pages.add(bytes!.buffer.asUint8List());
    }
    return pages;
  }

  @override
  Widget build(BuildContext context) {
    final pages = comicPages(_events);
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
        // All pages have to be drawn, so this isn't a ListView.
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 450),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, events) in pages.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: _buildPage(i, events),
                    ),
                  _buildChoices(),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: _buildActions(canShare: pages.isNotEmpty),
      ),
    );
  }

  Widget _buildPage(int index, List<DayEvent> events) {
    return Landing(
      lift: 0.12,
      delay: Duration(milliseconds: 120 + index * 90),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Color(0x66000000),
              offset: Offset(0, 5),
              blurRadius: 9,
            ),
          ],
        ),
        child: AspectRatio(
          aspectRatio: ComicPage.size.aspectRatio,
          child: FittedBox(
            child: Semantics(
              image: true,
              label: 'Comic page ${index + 1}',
              excludeSemantics: true,
              child: RepaintBoundary(
                key: _pageKeys[index],
                child: ComicPage(
                  day: widget.day,
                  title: _showTitle ? widget.title : null,
                  events: events,
                  number: index + 1,
                  showPlaces: _showPlaces,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChoices() {
    final hasPlaces = widget.events.any(
      (event) => event.placeName?.isNotEmpty ?? false,
    );

    return Material(
      color: AppColors.paper,
      shape: const RoundedRectangleBorder(side: inkSide),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Text(
              "Untick what's private",
              style: TextStyle(
                fontFamily: comicFont,
                fontSize: 24,
                height: 1.1,
              ),
            ),
          ),
          if (widget.title != null)
            _buildChoice(
              'Title',
              value: _showTitle,
              onChanged: (value) => _showTitle = value,
            ),
          if (hasPlaces)
            _buildChoice(
              'Places',
              value: _showPlaces,
              onChanged: (value) => _showPlaces = value,
            ),
          for (final event in widget.events)
            _buildChoice(
              event.description,
              value: !_hidden.contains(event.id),
              onChanged:
                  (value) =>
                      value ? _hidden.remove(event.id) : _hidden.add(event.id),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildChoice(
    String label, {
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return CheckboxListTile(
      value: value,
      // The pages are being drawn while it's busy.
      onChanged: _isBusy ? null : (value) => setState(() => onChanged(value!)),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
      visualDensity: VisualDensity.compact,
      checkColor: AppColors.ink,
      side: inkSide,
      title: Text(
        label,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _buildActions({required bool canShare}) {
    final isEnabled = canShare && !_isBusy;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 17, 10),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            ComicButton.main(
              'Share',
              icon: const Icon(Icons.share, size: 20),
              onPressed:
                  isEnabled
                      ? () => _run(
                        widget.onShare,
                        problem: "Couldn't share it. Try again.",
                      )
                      : null,
            ),
            ComicButton(
              'Save to gallery',
              icon: const Icon(Icons.download, size: 20),
              onPressed:
                  isEnabled
                      ? () => _run(
                        widget.onSave,
                        done: 'Saved to your gallery',
                        problem: "Couldn't save it. Try again.",
                      )
                      : null,
            ),
          ],
        ),
      ),
    );
  }
}
