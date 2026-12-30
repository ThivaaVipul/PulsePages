import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';

class Place {
  final String name;
  final String? address;

  /// The position on the map, in the form it's saved in.
  final Map<String, dynamic> location;

  const Place({required this.name, this.address, this.location = const {}});
}

class PlaceException implements Exception {
  final String message;

  const PlaceException(this.message);
}

/// Asks for the location permission and finds out where the user is.
///
/// Only called when the user taps "Add place".
Future<Place> findPlace() async {
  final permission = await Permission.location.request();
  if (!permission.isGranted) {
    throw const PlaceException('Allow location access to add your place.');
  }

  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 20),
    ),
  );

  final response = await http
      .get(
        Uri.https('nominatim.openstreetmap.org', '/reverse', {
          'format': 'json',
          'lat': '${position.latitude}',
          'lon': '${position.longitude}',
          'zoom': '18',
          'addressdetails': '1',
        }),
      )
      .timeout(const Duration(seconds: 20));
  if (response.statusCode != 200) {
    throw const PlaceException("Couldn't find your place. Try again.");
  }

  final data = jsonDecode(utf8.decode(response.bodyBytes));
  final name = placeName(data['address'] ?? {}) ?? data['display_name'];
  if (name == null) {
    throw const PlaceException("Couldn't find a name for this place.");
  }

  return Place(
    name: name,
    address: data['display_name'],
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
