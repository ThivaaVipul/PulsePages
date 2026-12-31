import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pulsepages/components/desk.dart';
import 'package:pulsepages/components/opening_scene.dart';
import 'package:pulsepages/components/show_message.dart';
import 'package:pulsepages/screens/auth/login_page.dart';
import 'package:pulsepages/screens/home_page.dart';
import 'package:pulsepages/theme.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  try {
    // Required once before any other google_sign_in call since v7.
    await GoogleSignIn.instance.initialize();
  } catch (e) {
    // Email sign-in still works, so don't block the app from starting.
    debugPrint('Google sign-in setup failed: $e');
  }
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PulsePages',
      theme: appTheme,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        FlutterQuillLocalizations.delegate,
      ],
      builder: (context, child) => MessageHost(child: child!),
      home: AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.active) {
          final User? user = snapshot.data;

          // If user is authenticated, navigate to HomePage
          if (user != null) {
            return HomePage();
          }

          // If not authenticated, show login page
          return LoginPage();
        } else {
          // While checking, show a loading indicator
          return const Desk(child: OpeningScene(text: 'Opening your pages…'));
        }
      },
    );
  }
}
