import 'package:cloud_firestore/cloud_firestore.dart';

/// One thing that happened, as shown on the Today screen.
class DayEvent {
  final String id;
  final String description;
  final DateTime time;
  final String? caption;
  final String? imageUrl;
  final String? placeName;

  const DayEvent({
    required this.id,
    required this.description,
    required this.time,
    this.caption,
    this.imageUrl,
    this.placeName,
  });

  factory DayEvent.fromMap(String id, Map<String, dynamic> data) => DayEvent(
    id: id,
    description: data['description'] ?? '',
    time: (data['timestamp'] as Timestamp).toDate(),
    caption: data['caption'],
    imageUrl: data['imageUrl'],
    placeName: data['placeName'],
  );
}
