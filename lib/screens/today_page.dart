import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:pulsepages/components/event_composer.dart';
import 'package:pulsepages/components/show_message.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/screens/edit_event_page.dart';
import 'package:pulsepages/screens/today_view.dart';
import 'package:pulsepages/services/backend_service.dart';
import 'package:pulsepages/services/caption_writer.dart';
import 'package:pulsepages/services/day_store.dart';

/// Loads and saves today's events. TodayView shows them.
class TodayPage extends StatefulWidget {
  final VoidCallback onWriteJournal;

  const TodayPage({super.key, required this.onWriteJournal});

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> with WidgetsBindingObserver {
  late DateTime _day;
  late Stream<QuerySnapshot<Map<String, dynamic>>> _events;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _showDay(DateTime.now());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The app can stay open in the background until the next day.
    if (state == AppLifecycleState.resumed) _showToday();
  }

  void _showToday() {
    final now = DateTime.now();
    if (!DateUtils.isSameDay(now, _day)) setState(() => _showDay(now));
  }

  void _showDay(DateTime day) {
    _day = day;
    _events = DayStore.events(day).orderBy('timestamp').snapshots();
  }

  Future<bool> _addEvent(NewEvent newEvent) async {
    String? imageUrl;
    if (newEvent.photo != null) {
      try {
        imageUrl = await BackendService.uploadImage(newEvent.photo!);
      } catch (e) {
        debugPrint('Uploading the photo failed: $e');
        _showMessage("Couldn't upload the photo. Try again.");
        return false;
      }
    }

    final now = DateTime.now();
    final event = DayStore.events(now).doc();
    final place = newEvent.place;

    // Firestore shows the event at once and syncs it when there's a connection,
    // so don't wait for that.
    unawaited(
      event
          .set({
            'description': newEvent.description,
            'imageUrl': imageUrl,
            'caption': null,
            'timestamp': Timestamp.fromDate(now),
            'location': place?.location,
            'placeName': place?.name,
            'placeAddress': place?.address,
          })
          .catchError((Object e) {
            debugPrint('Saving the event failed: $e');
            _showMessage('Couldn\'t save "${newEvent.description}".');
          }),
    );
    unawaited(
      CaptionWriter.write(
        event,
        description: newEvent.description,
        placeName: place?.name,
        imageUrl: imageUrl,
      ),
    );
    if (mounted) _showToday();
    return true;
  }

  void _answer(QueryDocumentSnapshot<Map<String, dynamic>> doc, String answer) {
    // Shown at once and synced later, like a new event.
    unawaited(
      doc.reference.update({'answer': answer}).catchError((Object e) {
        debugPrint('Saving the answer failed: $e');
        _showMessage("Couldn't save your answer.");
      }),
    );
    if (answer.isEmpty) return;
    final event = DayEvent.fromMap(doc.id, doc.data());
    unawaited(
      CaptionWriter.write(
        doc.reference,
        description: event.description,
        placeName: event.placeName,
        imageUrl: event.imageUrl,
        question: event.question,
        answer: answer,
      ),
    );
  }

  void _showMessage(String message) {
    if (mounted) showMessage(context, message);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: _events,
      builder: (context, snapshot) {
        final isLoading = snapshot.connectionState == ConnectionState.waiting;
        final docs = isLoading ? null : snapshot.data?.docs;
        QueryDocumentSnapshot<Map<String, dynamic>> docOf(DayEvent event) =>
            docs!.firstWhere((doc) => doc.id == event.id);

        return ValueListenableBuilder(
          valueListenable: CaptionWriter.writing,
          builder:
              (context, writing, _) => TodayView(
                day: _day,
                events:
                    docs
                        ?.map((doc) => DayEvent.fromMap(doc.id, doc.data()))
                        .toList(),
                hasError: snapshot.hasError,
                writingCaptions: writing,
                onAdd: _addEvent,
                onOpen: (event) {
                  final doc = docOf(event);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (context) => EditEventPage(
                            eventData: doc.data(),
                            eventRef: doc.reference,
                          ),
                    ),
                  );
                },
                onRetryCaption:
                    (event) => CaptionWriter.write(
                      docOf(event).reference,
                      description: event.description,
                      placeName: event.placeName,
                      imageUrl: event.imageUrl,
                    ),
                onAnswer: (event, answer) => _answer(docOf(event), answer),
                onWriteJournal: widget.onWriteJournal,
              ),
        );
      },
    );
  }
}
