import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pulsepages/components/comic_button.dart';
import 'package:pulsepages/components/comic_picture.dart';
import 'package:pulsepages/components/landing.dart';
import 'package:pulsepages/components/print_card.dart';
import 'package:pulsepages/components/screen_header.dart';
import 'package:pulsepages/components/sticker_text.dart';

/// Google gives out a tiny photo, unless the address asks for a larger one.
String? largePhoto(String? url) => url?.replaceFirst(
  RegExp(r'(?<=googleusercontent\.com/.*)=s\d+(-c)?$'),
  '=s600-c',
);

/// How the Profile screen looks.
class ProfileView extends StatelessWidget {
  final String name;
  final String email;
  final String? photoUrl;
  final VoidCallback onLogOut;

  const ProfileView({
    super.key,
    required this.name,
    required this.email,
    this.photoUrl,
    required this.onLogOut,
  });

  @override
  Widget build(BuildContext context) {
    const drawing = ComicPicture('happy', index: 2);

    return Column(
      children: [
        const ScreenHeader(title: 'Profile'),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(32, 16, 32, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Landing(
                  child: PrintCard(
                    tilt: -2,
                    hasTape: true,
                    padding: const EdgeInsets.fromLTRB(11, 11, 11, 16),
                    child: Column(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            AspectRatio(
                              aspectRatio: 1.15,
                              child:
                                  photoUrl == null
                                      ? drawing
                                      : CachedNetworkImage(
                                        imageUrl: photoUrl!,
                                        fit: BoxFit.cover,
                                        placeholder: (context, url) => drawing,
                                        errorWidget:
                                            (context, url, error) => drawing,
                                      ),
                            ),
                            Positioned(
                              right: -20,
                              top: 8,
                              child: Stuck(
                                child: Transform.rotate(
                                  angle: 0.16,
                                  child: const StickerText(
                                    'Hello!',
                                    size: 42,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          name.isEmpty ? email : name,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 24,
                            height: 1.15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (name.isNotEmpty)
                          Text(
                            email,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 17),
                          ),
                        const SizedBox(height: 14),
                        ComicButton.main('Log out', onPressed: onLogOut),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        // Both ask for this wherever their work is used.
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 14),
          child: Text(
            'Place names © OpenStreetMap contributors\n'
            'Drawings by OpenMoji, CC BY-SA 4.0',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.white),
          ),
        ),
      ],
    );
  }
}
