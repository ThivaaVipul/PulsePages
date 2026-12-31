import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/models/pictures.dart';
import 'package:pulsepages/services/backend_service.dart';

/// Asks the AI for captions after an event is saved, so nobody has to wait.
///
/// This isn't part of the Today screen, because writing goes on when the user
/// opens another tab.
class CaptionWriter {
  /// Someone who skips this many questions gets no more on that day.
  static const _maxSkipped = 2;

  /// The ids of the events whose caption is being written.
  static final ValueNotifier<Set<String>> writing = ValueNotifier(const {});

  static Future<void> write(
    DocumentReference<Map<String, dynamic>> event, {
    required String description,
    String? placeName,
    String? imageUrl,
    String? question,
    String? answer,
  }) async {
    if (writing.value.contains(event.id)) return;
    writing.value = {...writing.value, event.id};

    try {
      final today = await _others(event);
      final skipped = today.where((other) => other.answer?.isEmpty ?? false);
      final caption = await BackendService.generateCaption(
        description: description,
        placeName: placeName,
        imageUrl: imageUrl,
        // So the day doesn't have the same drawing twice.
        usedPictures: [
          for (final other in today)
            if (other.imageUrl == null) pictureFor(other),
        ],
        usedSounds: [...today.map((other) => other.sound).nonNulls],
        canAsk: answer == null && skipped.length < _maxSkipped,
        asked: [...today.map((other) => other.question).nonNulls],
        question: question,
        answer: answer,
      );
      // The event can be deleted or get its own caption in the meantime.
      final current = await event.get();
      final data = current.data();
      if (data == null) return;
      // An answer makes the AI's caption better, but not the user's own one.
      final isOpen =
          data['caption'] == null ||
          (answer != null && data['isOwnCaption'] != true);
      if (isOpen) {
        // It's on the screen right away. Waiting for the server would keep the
        // dots there, and hide the question.
        unawaited(
          event.update(caption).catchError((Object e) {
            debugPrint('Saving the caption failed: $e');
          }),
        );
      }
    } catch (e) {
      // The caption stays empty, and the event shows "Try again".
      debugPrint('Caption generation failed: $e');
    } finally {
      writing.value = {...writing.value}..remove(event.id);
    }
  }

  /// The other events of the same day. The phone already has them.
  static Future<List<DayEvent>> _others(
    DocumentReference<Map<String, dynamic>> event,
  ) async {
    final day = await event.parent.get(const GetOptions(source: Source.cache));
    return [
      for (final other in day.docs)
        if (other.id != event.id) DayEvent.fromMap(other.id, other.data()),
    ];
  }
}
