import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pulsepages/components/screen_header.dart';
import 'package:pulsepages/components/trail_view.dart';
import 'package:pulsepages/theme.dart';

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
    return Column(
      children: [
        ScreenHeader(
          title: 'Profile',
          action: CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.field,
            foregroundImage:
                photoUrl == null ? null : CachedNetworkImageProvider(photoUrl!),
            // Shown without a photo, or when it doesn't load.
            child: const Icon(Icons.person, size: 32, color: AppColors.muted),
          ),
        ),
        Expanded(
          child: TrailView(
            children: [
              TrailMessage(
                title: name.isEmpty ? email : name,
                text: name.isEmpty ? '' : email,
                action: FilledButton(
                  onPressed: onLogOut,
                  child: const Text('Log out'),
                ),
              ),
            ],
          ),
        ),
        // OpenStreetMap asks for this wherever its data is used.
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: Text(
            'Place names © OpenStreetMap contributors',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ),
      ],
    );
  }
}
