import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

/// Talks to the backend in `backend/`, which holds the Cloudinary and AI keys.
class BackendService {
  static const String url = String.fromEnvironment(
    'BACKEND_URL',
    defaultValue: 'https://pulsepages.lostlink-lk-app.workers.dev',
  );

  /// Uploads a photo to the user's own folder and returns its address.
  static Future<String> uploadImage(File image) async {
    final upload = await _post('/images/sign');
    final request =
        http.MultipartRequest('POST', Uri.parse(upload['url']))
          ..fields.addAll(Map<String, String>.from(upload['fields']))
          ..files.add(await http.MultipartFile.fromPath('file', image.path));

    final response = await http.Response.fromStream(await request.send());
    if (response.statusCode != 200) {
      throw BackendException("Couldn't upload the photo");
    }
    return jsonDecode(response.body)['secure_url'];
  }

  static Future<void> deleteImage(String imageUrl) async {
    await _post('/images/delete', {'imageUrl': imageUrl});
  }

  /// Returns the caption, sound and picture of an event, and what its photo
  /// shows. If the AI may ask ([canAsk]), there's also a question with answers.
  static Future<Map<String, dynamic>> generateCaption({
    required String description,
    String? placeName,
    String? imageUrl,
    List<String> usedPictures = const [],
    List<String> usedSounds = const [],
    bool canAsk = false,
    List<String> asked = const [],
    String? question,
    String? answer,
  }) async {
    final reply = await _post('/caption', {
      'description': description,
      'placeName': placeName,
      'imageUrl': imageUrl,
      'usedPictures': usedPictures,
      'usedSounds': usedSounds,
      if (canAsk) ...{'canAsk': true, 'asked': asked},
      if (answer != null) ...{'question': question, 'answer': answer},
    });
    return {
      'photo': reply['photo'],
      'caption': reply['caption'],
      'sound': reply['sound'],
      'picture': reply['picture'],
      if (canAsk) ...{
        'question': reply['question'],
        'answers': reply['answers'] ?? const [],
      },
    };
  }

  /// Returns the AI's reply, see parseJournalDelta, and the numbers of the
  /// events that each paragraph is about, starting at 1.
  static Future<({String journal, List<List<int>> paragraphs})> generateJournal(
    List<Map<String, dynamic>> events,
  ) async {
    final reply = await _post('/journal', {
      'events': [
        for (final event in events)
          {
            'description': event['description'],
            // What the AI wrote itself isn't something that happened.
            if (event['isOwnCaption'] == true) 'note': event['caption'],
            'photo': event['photo'],
            if (event['answer'] case final String answer
                when answer.isNotEmpty) ...{
              'question': event['question'],
              'answer': answer,
            },
            'placeName': event['placeName'],
            if (event['timestamp'] case final Timestamp timestamp)
              'time': DateFormat('HH:mm').format(timestamp.toDate()),
          },
      ],
    });
    return (
      journal: reply['journal'] as String,
      paragraphs: [
        for (final events in reply['paragraphs'] as List? ?? const [])
          [...(events as List).cast<int>()],
      ],
    );
  }

  static Future<Map<String, dynamic>> _post(
    String path, [
    Map<String, dynamic> body = const {},
  ]) async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (token == null) throw BackendException('Log in first');

    final response = await http
        .post(
          Uri.parse('$url$path'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(body),
        )
        // Long enough for the backend to try the AI three times.
        .timeout(const Duration(minutes: 2));

    Object? reply;
    try {
      reply = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      // Not from the backend itself, for example a Cloudflare error page.
    }
    if (response.statusCode == 200 && reply is Map<String, dynamic>) {
      return reply;
    }
    throw BackendException(
      reply is Map && reply['error'] is String
          ? reply['error']
          : 'Something went wrong (${response.statusCode})',
    );
  }
}

class BackendException implements Exception {
  BackendException(this.message);

  final String message;

  @override
  String toString() => message;
}
