import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:pulsepages/services/backend_service.dart';

/// Asks the AI for captions after an event is saved, so nobody has to wait.
///
/// This isn't part of the Today screen, because writing goes on when the user
/// opens another tab.
class CaptionWriter {
  /// The ids of the events whose caption is being written.
  static final ValueNotifier<Set<String>> writing = ValueNotifier(const {});

  static Future<void> write(
    DocumentReference<Map<String, dynamic>> event, {
    required String description,
    String? placeName,
    String? imageUrl,
  }) async {
    if (writing.value.contains(event.id)) return;
    writing.value = {...writing.value, event.id};

    try {
      final caption = await BackendService.generateCaption(
        description: description,
        placeName: placeName,
        imageUrl: imageUrl,
      );
      // The event can be deleted or get its own caption in the meantime.
      final current = await event.get();
      if (current.exists && current.data()?['caption'] == null) {
        await event.update({'caption': caption});
      }
    } catch (e) {
      // The caption stays empty, and the event shows "Try again".
      debugPrint('Caption generation failed: $e');
    } finally {
      writing.value = {...writing.value}..remove(event.id);
    }
  }
}
