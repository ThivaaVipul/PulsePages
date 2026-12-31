import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pulsepages/services/place_service.dart';

Position positionAt(DateTime time) => Position(
  latitude: 6.03,
  longitude: 80.22,
  timestamp: time,
  accuracy: 1,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

class FakeLocation extends GeolocatorPlatform {
  LocationPermission permission = LocationPermission.denied;
  LocationPermission answer = LocationPermission.whileInUse;
  Object? error;
  Position? lastKnown;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async => permission = answer;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    if (error != null) throw error!;
    return positionAt(DateTime.now());
  }

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async => lastKnown;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeLocation location;

  /// Like the real one, it refuses apps that don't say who they are.
  final map = MockClient((request) async {
    final userAgent = request.headers['User-Agent'] ?? 'Dart';
    if (userAgent.startsWith('Dart')) return http.Response('Blocked', 403);
    return http.Response.bytes(
      utf8.encode(
        jsonEncode({
          'display_name': 'Beach Road, Galle, Sri Lanka',
          'address': {'road': 'Beach Road', 'city': 'Galle'},
        }),
      ),
      200,
    );
  });

  setUp(() => GeolocatorPlatform.instance = location = FakeLocation());

  Matcher failsWith(String message) => throwsA(
    isA<PlaceException>().having(
      (e) => e.message,
      'message',
      contains(message),
    ),
  );

  test('finds the name of the place', () async {
    final place = await findPlace(client: map);
    expect(place.name, 'Beach Road, Galle');
    expect(place.address, 'Beach Road, Galle, Sri Lanka');
    expect(place.location['latitude'], 6.03);
  });

  test('says what to do when location is not allowed', () async {
    location.answer = LocationPermission.denied;
    await expectLater(findPlace(client: map), failsWith('Allow location'));
    location.answer = LocationPermission.deniedForever;
    await expectLater(findPlace(client: map), failsWith("phone's settings"));
  });

  test('says when location is off on the phone', () async {
    location.error = const LocationServiceDisabledException();
    await expectLater(findPlace(client: map), failsWith('Turn on location'));
  });

  test('uses a recent position when finding a new one takes long', () async {
    location.error = TimeoutException('');
    await expectLater(findPlace(client: map), failsWith('near a window'));

    final now = DateTime.now();
    location.lastKnown = positionAt(now.subtract(const Duration(hours: 2)));
    await expectLater(findPlace(client: map), failsWith('near a window'));

    location.lastKnown = positionAt(now.subtract(const Duration(minutes: 2)));
    expect((await findPlace(client: map)).name, 'Beach Road, Galle');
  });

  test('tells a missing connection from a refusal', () async {
    final offline = MockClient((_) async => throw http.ClientException('off'));
    await expectLater(
      findPlace(client: offline),
      failsWith('Check your connection'),
    );
    final refused = MockClient((_) async => http.Response('', 403));
    await expectLater(findPlace(client: refused), failsWith('403'));
  });
}
