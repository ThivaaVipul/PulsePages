import 'dart:io';

import 'package:flutter/material.dart';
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

  /// Draws a border around the line, to point it out on an empty day.
  final bool isHighlighted;

  /// Replaced in tests.
  final Future<Place> Function() onFindPlace;

  const EventComposer({
    super.key,
    required this.onAdd,
    this.isHighlighted = false,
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
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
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
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          if (photo != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.file(
                photo,
                width: 48,
                height: 48,
                fit: BoxFit.cover,
              ),
            ),
            IconButton(
              tooltip: 'Remove photo',
              onPressed: _isSaving ? null : () => setState(() => _photo = null),
              icon: const Icon(Icons.close, size: 20),
            ),
          ],
          Flexible(child: _buildPlace()),
        ],
      ),
    );
  }

  Widget _buildPlace() {
    final place = _place;
    if (place == null) {
      return TextButton.icon(
        onPressed: _isFindingPlace || _isSaving ? null : _addPlace,
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          disabledForegroundColor: AppColors.muted,
        ),
        icon: const Icon(Icons.place_outlined, size: 20),
        label: Text(_isFindingPlace ? 'Finding your place…' : 'Add place'),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(width: 8),
        const Icon(Icons.place, size: 20, color: Colors.white),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            place.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, color: AppColors.soft),
          ),
        ),
        IconButton(
          tooltip: 'Remove place',
          onPressed: _isSaving ? null : () => setState(() => _place = null),
          icon: const Icon(Icons.close, size: 20),
        ),
      ],
    );
  }

  Widget _buildLine() {
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.only(left: 20, right: 4),
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(28),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border:
            widget.isHighlighted
                ? Border.all(color: AppColors.star, width: 2)
                : null,
      ),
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
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
              decoration: const InputDecoration(
                hintText: 'What just happened?',
                hintStyle: TextStyle(color: Colors.white),
                filled: false,
                border: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Add a photo',
            onPressed: _isSaving ? null : _addPhoto,
            icon: const Icon(Icons.photo_camera_outlined),
          ),
          if (_isSaving)
            const SizedBox(
              width: 48,
              height: 48,
              child: Padding(
                padding: EdgeInsets.all(13),
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            )
          else if (_hasText)
            IconButton.filled(
              tooltip: 'Add event',
              onPressed: _isFindingPlace ? null : _submit,
              icon: const Icon(Icons.arrow_upward),
            ),
        ],
      ),
    );
  }
}
