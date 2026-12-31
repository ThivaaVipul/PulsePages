import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class Place {
  final String name;
  final String? address;

  /// The position on the map, in the form it's saved in.
  final Map<String, dynamic> location;

  const Place({required this.name, this.address, this.location = const {}});
}

/// Has a message that tells the user what to do.
class PlaceException implements Exception {
  final String message;

  const PlaceException(this.message);

  @override
  String toString() => message;
}

/// Asks for the location permission and finds out where the user is.
///
/// Only called when the user taps "Add place".
Future<Place> findPlace({http.Client? client}) async {
  await _askPermission();
  final position = await _findPosition();
  final (name, address) = await _lookUp(position, client ?? http.Client());

  return Place(
    name: name,
    address: address,
    location: {
      'latitude': position.latitude,
      'longitude': position.longitude,
      'timestamp': position.timestamp.toIso8601String(),
      'accuracy': position.accuracy,
      'altitude': position.altitude,
      'heading': position.heading,
      'speed': position.speed,
      'speedAccuracy': position.speedAccuracy,
    },
  );
}

/// Uses Geolocator, because permission_handler calls it denied when the user
/// only allows their approximate location.
Future<void> _askPermission() async {
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.deniedForever) {
    throw const PlaceException(
      "Allow location for this app in your phone's settings to add your place.",
    );
  }
  if (permission == LocationPermission.denied) {
    throw const PlaceException('Allow location access to add your place.');
  }
}

Future<Position> _findPosition() async {
  try {
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
  } on LocationServiceDisabledException {
    throw const PlaceException(
      'Turn on location on your phone, then try again.',
    );
  } on TimeoutException {
    // Indoors it can take long. A recent position is close enough.
    final last = await Geolocator.getLastKnownPosition();
    if (last != null &&
        DateTime.now().difference(last.timestamp) <
            const Duration(minutes: 10)) {
      return last;
    }
    throw const PlaceException(
      "Your phone couldn't find where you are. Try again near a window or outside.",
    );
  }
}

/// Returns the name and the full address of a position.
Future<(String, String?)> _lookUp(Position position, http.Client client) async {
  final http.Response response;
  try {
    response = await client
        .get(
          Uri.https('nominatim.openstreetmap.org', '/reverse', {
            'format': 'json',
            'lat': '${position.latitude}',
            'lon': '${position.longitude}',
            'zoom': '18',
            'addressdetails': '1',
          }),
          headers: {
            // OpenStreetMap wants to know which app is asking. See
            // https://operations.osmfoundation.org/policies/nominatim/
            'User-Agent': 'PulsePages (Android journaling app)',
            'Accept-Language':
                PlatformDispatcher.instance.locale.toLanguageTag(),
          },
        )
        .timeout(const Duration(seconds: 20));
  } catch (_) {
    throw const PlaceException(
      "Couldn't look up your place. Check your connection and try again.",
    );
  }
  if (response.statusCode != 200) {
    throw PlaceException(
      "The map service didn't answer (${response.statusCode}). Try again later.",
    );
  }

  final data = jsonDecode(utf8.decode(response.bodyBytes));
  final name = placeName(data['address'] ?? {}) ?? data['display_name'];
  if (name == null) {
    throw const PlaceException("Couldn't find a name for this place.");
  }
  return (name as String, data['display_name'] as String?);
}

/// A short name from an OpenStreetMap address, like "Beach Road, Galle".
String? placeName(Map<String, dynamic> address) {
  final city =
      address['city'] ??
      address['town'] ??
      address['village'] ??
      address['county'];
  final parts = [address['road'], city].nonNulls;
  return parts.isEmpty ? null : parts.join(', ');
}
