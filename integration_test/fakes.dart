import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:permission_handler_platform_interface/permission_handler_platform_interface.dart';
import 'package:pulsepages/services/backend_service.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

/// Stands in for the backend, Cloudinary and OpenStreetMap.
///
/// Requests to those hosts are sent to a server inside the test, everything
/// else still uses the network.
class FakeServices extends HttpOverrides {
  FakeServices._(this._server, this.photo) {
    _server.listen(_handle);
  }

  static Future<FakeServices> start() async {
    final photo = await rootBundle.load('assets/google_icon.png');
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    return FakeServices._(server, photo.buffer.asUint8List());
  }

  static final _hosts = {
    Uri.parse(BackendService.url).host,
    'api.cloudinary.com',
    'res.cloudinary.com',
    'nominatim.openstreetmap.org',
  };

  static const _backendPaths = {
    '/images/sign',
    '/images/delete',
    '/caption',
    '/journal',
  };

  final HttpServer _server;
  final Uint8List photo;

  /// What was uploaded to and deleted from Cloudinary, in order.
  final List<String> imageLog = [];
  int _uploads = 0;

  /// What the app sent to the backend for captions and journals.
  final List<Map<String, dynamic>> aiRequests = [];

  /// How many times the app looked up the name of a place.
  int placeLookups = 0;

  bool uploadsWork = true;

  /// The AI reply, or null to answer with an error.
  String? aiReply;

  /// What the AI would like to know about the next event.
  String? aiQuestion;

  /// The events of each paragraph in the journal of the AI.
  List<List<int>> aiParagraphs = const [];

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..connectionFactory = (uri, proxyHost, proxyPort) {
        if (_hosts.contains(uri.host)) {
          return Socket.startConnect(_server.address, _server.port);
        }
        return uri.isScheme('https')
            ? SecureSocket.startConnect(uri.host, uri.port)
            : Socket.startConnect(uri.host, uri.port);
      };
  }

  Future<void> _handle(HttpRequest request) async {
    final body = await request.fold<List<int>>(
      [],
      (all, part) => all..addAll(part),
    );
    final path = request.uri.path;
    final response = request.response;

    if (_backendPaths.contains(path)) {
      final token = request.headers.value('authorization') ?? '';
      if (!token.startsWith('Bearer ey')) {
        response.statusCode = HttpStatus.unauthorized;
        _json(response, {'error': 'Log in first'});
      } else {
        _backend(path, jsonDecode(utf8.decode(body)), response);
      }
    } else if (path.endsWith('/image/upload') && request.method == 'POST') {
      if (uploadsWork) {
        final id = RegExp(
          r'pulsepages_images/\w+/photo\d+',
        ).stringMatch(latin1.decode(body));
        imageLog.add('upload $id');
        _json(response, {
          'secure_url':
              'https://res.cloudinary.com/placeholder/image/upload/v1/$id.png',
        });
      } else {
        response.statusCode = HttpStatus.internalServerError;
      }
    } else if (path.endsWith('.png')) {
      response.headers.contentType = ContentType('image', 'png');
      response.add(photo);
    } else if (path == '/reverse' &&
        '${request.headers.value('user-agent')}'.startsWith('Dart')) {
      // The real one also refuses apps that don't say who they are.
      response.statusCode = HttpStatus.forbidden;
    } else if (path == '/reverse') {
      placeLookups++;
      _json(response, {
        'display_name': 'Beach Road, Galle, Sri Lanka',
        'address': {'road': 'Beach Road', 'city': 'Galle'},
      });
    } else {
      response.statusCode = HttpStatus.serviceUnavailable;
    }
    await response.close();
  }

  void _backend(String path, Map<String, dynamic> body, HttpResponse response) {
    aiRequests.addAll([if (path == '/caption' || path == '/journal') body]);
    switch (path) {
      case '/images/sign':
        final user = FirebaseAuth.instance.currentUser!.uid;
        _json(response, {
          'url': 'https://api.cloudinary.com/v1_1/placeholder/image/upload',
          'fields': {
            'public_id': 'pulsepages_images/$user/photo${++_uploads}',
            'signature': 'placeholder',
          },
        });
      case '/images/delete':
        final id = (body['imageUrl'] as String).split('/v1/').last;
        imageLog.add('delete ${id.replaceAll('.png', '')}');
        _json(response, {'deleted': true});
      case _ when aiReply == null:
        response.statusCode = HttpStatus.badGateway;
        _json(response, {'error': 'The AI is not available right now'});
      case '/caption':
        _json(response, {
          'photo': body['imageUrl'] == null ? null : 'a plate of crab',
          'caption': aiReply,
          'sound': 'Crunch',
          'picture': 'seafood',
          if (body['canAsk'] == true) ...{
            'question': aiQuestion,
            'answers': aiQuestion == null ? [] : ['Friends', 'Family'],
          },
        });
      case '/journal':
        _json(response, {'journal': aiReply, 'paragraphs': aiParagraphs});
    }
  }

  void _json(HttpResponse response, Object data) {
    response.headers.contentType = ContentType.json;
    response.write(jsonEncode(data));
  }
}

/// Signs in with a test account the Firebase Auth emulator accepts.
class FakeGoogleSignIn extends GoogleSignInPlatform {
  @override
  Future<void> init(InitParameters params) async {}

  @override
  Future<AuthenticationResults> authenticate(
    AuthenticateParameters params,
  ) async {
    return AuthenticationResults(
      user: const GoogleSignInUserData(email: 'test@example.com', id: 'test'),
      authenticationTokens: AuthenticationTokenData(
        idToken: jsonEncode({
          'sub': 'test',
          'email': 'test@example.com',
          'email_verified': true,
        }),
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeImagePicker extends ImagePickerPlatform {
  FakeImagePicker(this.photo);

  final Uint8List photo;

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    final file = File('${Directory.systemTemp.path}/picked.png');
    await file.writeAsBytes(photo);
    return XFile(file.path);
  }
}

class FakePermissions extends PermissionHandlerPlatform {
  @override
  Future<Map<Permission, PermissionStatus>> requestPermissions(
    List<Permission> permissions,
  ) async {
    return {for (final p in permissions) p: PermissionStatus.granted};
  }
}

/// Remembers what was shared, because a test can't use Android's share menu.
class FakeShare extends SharePlatform {
  final List<ShareParams> shared = [];

  @override
  Future<ShareResult> share(ShareParams params) async {
    shared.add(params);
    return const ShareResult('', ShareResultStatus.success);
  }
}

class FakeLocation extends GeolocatorPlatform {
  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    return Position(
      latitude: 6.03,
      longitude: 80.22,
      timestamp: DateTime.now(),
      accuracy: 1,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}
