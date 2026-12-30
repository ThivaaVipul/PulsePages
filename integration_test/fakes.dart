import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:permission_handler_platform_interface/permission_handler_platform_interface.dart';

/// Stands in for Cloudinary, OpenRouter and OpenStreetMap.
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

  static const _hosts = {
    'api.cloudinary.com',
    'res.cloudinary.com',
    'openrouter.ai',
    'nominatim.openstreetmap.org',
  };

  final HttpServer _server;
  final Uint8List photo;

  /// What was uploaded to and deleted from Cloudinary, in order.
  final List<String> imageLog = [];
  int _uploads = 0;

  bool uploadsWork = true;

  /// The AI reply, or null to answer with an error.
  String? aiReply;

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
    final body = await request.fold<List<int>>([], (all, part) => all..addAll(part));
    final path = request.uri.path;
    final response = request.response;

    if (path.endsWith('/image/upload') && request.method == 'POST') {
      if (uploadsWork) {
        final id = 'pulsepages_images/photo${++_uploads}';
        imageLog.add('upload $id');
        _json(response, {
          'secure_url':
              'https://res.cloudinary.com/placeholder/image/upload/v1/$id.png',
        });
      } else {
        response.statusCode = HttpStatus.internalServerError;
      }
    } else if (path.endsWith('/image/destroy')) {
      final form = Uri.splitQueryString(utf8.decode(body));
      imageLog.add('delete ${form['public_id']}');
      _json(response, {'result': 'ok'});
    } else if (path.endsWith('.png')) {
      response.headers.contentType = ContentType('image', 'png');
      response.add(photo);
    } else if (path.endsWith('/chat/completions') && aiReply != null) {
      _json(response, {
        'choices': [
          {
            'message': {'content': aiReply},
          },
        ],
      });
    } else if (path == '/reverse') {
      _json(response, {
        'display_name': 'Beach Road, Galle, Sri Lanka',
        'address': {'road': 'Beach Road', 'city': 'Galle'},
      });
    } else {
      response.statusCode = HttpStatus.serviceUnavailable;
    }
    await response.close();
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

class FakeLocation extends GeolocatorPlatform {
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
