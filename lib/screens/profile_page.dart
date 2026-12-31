import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pulsepages/screens/auth/login_page.dart';
import 'package:pulsepages/screens/profile_view.dart';

/// Loads who is logged in. ProfileView shows it.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final User? _user = FirebaseAuth.instance.currentUser;
  late final Future<String?> _name = _loadName();

  /// Google accounts come with a name. With an email sign-up, the name is only
  /// in Firestore.
  Future<String?> _loadName() async {
    final user = _user;
    final name = user?.displayName;
    if (user == null || (name != null && name.isNotEmpty)) return name;

    final userDoc =
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
    return userDoc.data()?['username'] as String?;
  }

  Future<void> _logOut() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _name,
      builder:
          (context, name) => ProfileView(
            // Without a name, the email is enough.
            name:
                name.connectionState == ConnectionState.waiting
                    ? ''
                    : name.data ?? '',
            email: _user?.email ?? '',
            photoUrl: largePhoto(_user?.photoURL),
            onLogOut: _logOut,
          ),
    );
  }
}
