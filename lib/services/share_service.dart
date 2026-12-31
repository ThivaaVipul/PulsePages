import 'dart:typed_data';

import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';

/// Takes pictures out of the app.
class ShareService {
  /// Opens Android's menu with the apps that can take [pictures], which are
  /// PNG files. [name] is for the file names.
  static Future<void> share(List<Uint8List> pictures, String name) =>
      SharePlus.instance.share(
        ShareParams(
          files: [
            for (final picture in pictures)
              XFile.fromData(picture, mimeType: 'image/png'),
          ],
          fileNameOverrides: [
            for (var i = 1; i <= pictures.length; i++) '$name-$i.png',
          ],
        ),
      );

  /// Saves [pictures] in the gallery.
  static Future<void> save(List<Uint8List> pictures, String name) async {
    for (final (i, picture) in pictures.indexed) {
      await Gal.putImageBytes(picture, name: '$name-${i + 1}');
    }
  }
}
