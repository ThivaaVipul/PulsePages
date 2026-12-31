import 'dart:io';

import 'package:flutter/material.dart';
import 'package:pulsepages/components/comic_button.dart';
import 'package:pulsepages/components/pick_photo.dart';
import 'package:pulsepages/components/show_message.dart';
import 'package:pulsepages/services/place_service.dart';
import 'package:pulsepages/theme.dart';

/// What the user typed and attached.
class NewEvent {
  final String description;
  final File? photo;
  final Place? place;

  const NewEvent({required this.description, this.photo, this.place});
}

/// The line at the bottom of the Today screen for adding an event.
class EventComposer extends StatefulWidget {
  /// Saves the event. Returns false if it failed, to keep what was typed.
  final Future<bool> Function(NewEvent event) onAdd;

  /// Nothing has been saved today yet.
  final bool isFirst;

  /// Replaced in tests.
  final Future<Place> Function() onFindPlace;

  const EventComposer({
    super.key,
    required this.onAdd,
    this.isFirst = false,
    this.onFindPlace = findPlace,
  });

  @override
  State<EventComposer> createState() => _EventComposerState();
}

class _EventComposerState extends State<EventComposer> {
  final TextEditingController _text = TextEditingController();
  final FocusNode _focus = FocusNode();
  File? _photo;
  Place? _place;
  bool _isFindingPlace = false;
  bool _isSaving = false;

  bool get _hasText => _text.text.trim().isNotEmpty;

  /// The extra row stays out of the way until the user starts an event.
  bool get _isStarted =>
      _focus.hasFocus || _hasText || _photo != null || _place != null;

  @override
  void initState() {
    super.initState();
    _text.addListener(_refresh);
    _focus.addListener(_refresh);
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  Future<void> _addPhoto() async {
    final photo = await pickPhoto(context);
    if (photo != null && mounted) setState(() => _photo = photo);
  }

  Future<void> _addPlace() async {
    setState(() => _isFindingPlace = true);
    try {
      final place = await widget.onFindPlace();
      if (mounted) setState(() => _place = place);
    } catch (e) {
      debugPrint('Finding the place failed: $e');
      if (mounted) {
        showMessage(
          context,
          e is PlaceException
              ? e.message
              : "Couldn't find your place. Try again.",
        );
      }
    } finally {
      if (mounted) setState(() => _isFindingPlace = false);
    }
  }

  Future<void> _submit() async {
    if (!_hasText || _isSaving || _isFindingPlace) return;
    setState(() => _isSaving = true);
    final isSaved = await widget.onAdd(
      NewEvent(description: _text.text.trim(), photo: _photo, place: _place),
    );
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      if (isSaved) {
        _text.clear();
        _photo = null;
        _place = null;
      }
    });
    if (isSaved) _focus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [if (_isStarted) _buildAttachments(), _buildLine()],
      ),
    );
  }

  Widget _buildAttachments() {
    final photo = _photo;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          if (photo != null) ...[
            DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: const BoxDecoration(
                border: Border.fromBorderSide(inkSide),
              ),
              child: Image.file(
                photo,
                width: 48,
                height: 48,
                fit: BoxFit.cover,
              ),
            ),
            _buildRemove('Remove photo', () => setState(() => _photo = null)),
          ],
          Flexible(child: _buildPlace()),
        ],
      ),
    );
  }

  Widget _buildRemove(String label, VoidCallback onRemove) => IconButton(
    tooltip: label,
    onPressed: _isSaving ? null : onRemove,
    color: Colors.white,
    icon: const Icon(Icons.close, size: 22),
  );

  Widget _buildPlace() {
    final place = _place;
    if (place == null) {
      return ComicButton(
        _isFindingPlace ? 'Looking…' : 'Add place',
        onPressed: _isFindingPlace || _isSaving ? null : _addPlace,
        icon: const Icon(Icons.place_outlined, size: 20),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            place.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
        _buildRemove('Remove place', () => setState(() => _place = null)),
      ],
    );
  }

  Widget _buildLine() {
    return CustomPaint(
      painter: const _BubblePainter(),
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        margin: const EdgeInsets.only(top: _BubblePainter.tail),
        padding: const EdgeInsets.only(left: 20, right: 4),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _text,
                focusNode: _focus,
                enabled: !_isSaving,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _submit(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  hintText:
                      widget.isFirst ? 'What happened?' : 'What happened next?',
                  hintStyle: const TextStyle(color: AppColors.muted),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Add a photo',
              onPressed: _isSaving ? null : _addPhoto,
              icon: const Icon(Icons.photo_camera_outlined),
            ),
            if (_isSaving)
              const SizedBox.square(
                dimension: 48,
                child: Padding(
                  padding: EdgeInsets.all(13),
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
              )
            else if (_hasText)
              IconButton.filled(
                tooltip: 'Add event',
                onPressed: _isFindingPlace ? null : _submit,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.red,
                  side: inkSide,
                ),
                icon: const Icon(Icons.arrow_upward),
              ),
          ],
        ),
      ),
    );
  }
}

/// A speech bubble that points up, to the day.
class _BubblePainter extends CustomPainter {
  static const tail = 14.0;

  const _BubblePainter();

  @override
  void paint(Canvas canvas, Size size) {
    const radius = Radius.circular(26);
    final Size(:width, :height) = size;
    final path =
        Path()
          ..moveTo(52, tail)
          ..lineTo(width - 26, tail)
          ..arcToPoint(Offset(width, tail + 26), radius: radius)
          ..lineTo(width, height - 26)
          ..arcToPoint(Offset(width - 26, height), radius: radius)
          ..lineTo(26, height)
          ..arcToPoint(Offset(0, height - 26), radius: radius)
          ..lineTo(0, tail + 26)
          ..arcToPoint(const Offset(26, tail), radius: radius)
          ..lineTo(32, tail)
          ..lineTo(22, 1)
          ..close();
    canvas
      ..drawPath(path, Paint()..color = AppColors.paper)
      ..drawPath(
        path,
        Paint()
          ..color = AppColors.ink
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 3,
      );
  }

  @override
  bool shouldRepaint(_BubblePainter oldDelegate) => false;
}
