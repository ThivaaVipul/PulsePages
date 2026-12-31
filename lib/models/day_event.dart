import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

/// Like "7:40 am". The font has no narrow space, which DateFormat uses.
String eventTime(DateTime time) =>
    DateFormat('h:mm a').format(time).toLowerCase().replaceAll('\u202f', ' ');

/// One thing that happened, as shown on the Today screen.
class DayEvent {
  final String id;
  final String description;
  final DateTime time;
  final String? caption;
  final String? imageUrl;
  final String? placeName;

  /// A sound word like "Slurp", from the AI.
  final String? sound;

  /// The name of a drawing, from the AI. See pictureFor.
  final String? picture;

  const DayEvent({
    required this.id,
    required this.description,
    required this.time,
    this.caption,
    this.imageUrl,
    this.placeName,
    this.sound,
    this.picture,
  });

  factory DayEvent.fromMap(String id, Map<String, dynamic> data) => DayEvent(
    id: id,
    description: data['description'] ?? '',
    time: (data['timestamp'] as Timestamp).toDate(),
    caption: data['caption'],
    imageUrl: data['imageUrl'],
    placeName: data['placeName'],
    sound: data['sound'],
    picture: data['picture'],
  );
}
