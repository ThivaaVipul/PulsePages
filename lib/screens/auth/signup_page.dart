import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pulsepages/components/show_message.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pulsepages/screens/home_page.dart';
import 'auth_layout.dart';
import 'login_page.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  // ignore: library_private_types_in_public_api
  _SignUpPageState createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  bool isLoading = false;

  void _showToast(String message) {
    if (mounted) showMessage(context, message);
  }

  Future<void> _signUpWithEmailPassword() async {
    if (usernameController.text.trim().isEmpty ||
        emailController.text.trim().isEmpty ||
        passwordController.text.trim().isEmpty ||
        confirmPasswordController.text.trim().isEmpty) {
      _showToast("Fill in all fields.");
      return;
    }

    if (passwordController.text != confirmPasswordController.text) {
      _showToast("The passwords don't match.");
      return;
    }

    setState(() => isLoading = true);

    try {
      final UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(
            email: emailController.text.trim(),
            password: passwordController.text.trim(),
          );

      final User? user = userCredential.user;

      if (user != null) {
        // Store user details in Firestore
        await _firestore.collection("users").doc(user.uid).set({
          "username": usernameController.text.trim(),
          "email": user.email,
          "uid": user.uid,
          "createdAt": FieldValue.serverTimestamp(),
        });

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => HomePage()),
        );
      }
    } on FirebaseAuthException catch (e) {
      _showToast(_getFriendlyErrorMessage(e.code));
    } catch (e) {
      _showToast("Couldn't sign up. Try again.");
    }

    if (mounted) setState(() => isLoading = false);
  }

  String _getFriendlyErrorMessage(String errorCode) {
    switch (errorCode) {
      case 'email-already-in-use':
        return "This email already has an account.";
      case 'invalid-email':
        return "That's not an email address.";
      case 'weak-password':
        return "Use a longer password.";
      case 'operation-not-allowed':
        return "Sign-up is closed right now.";
      default:
        return "Couldn't sign up. Try again.";
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => isLoading = true);
    try {
      final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();

      final GoogleSignInAuthentication googleAuth = googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential = await _auth.signInWithCredential(
        credential,
      );
      final User? user = userCredential.user;

      if (user != null) {
        final userDoc =
            await _firestore.collection("users").doc(user.uid).get();

        if (!userDoc.exists) {
          await _firestore.collection("users").doc(user.uid).set({
            "username": googleUser.displayName ?? "Unknown User",
            "email": user.email,
            "uid": user.uid,
            "createdAt": FieldValue.serverTimestamp(),
          });
        }

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => HomePage()),
        );
      }
    } catch (e) {
      debugPrint('Google sign-in failed: $e');
      _showToast("Couldn't log in with Google. Try again.");
    }

    if (mounted) setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Create account',
      children: [
        AuthField(controller: usernameController, label: 'Name'),
        AuthField(
          controller: emailController,
          label: 'Email',
          keyboardType: TextInputType.emailAddress,
        ),
        AuthField(
          controller: passwordController,
          label: 'Password',
          isPassword: true,
        ),
        AuthField(
          controller: confirmPasswordController,
          label: 'Password again',
          isPassword: true,
        ),
        AuthButton(
          label: 'Sign up',
          isLoading: isLoading,
          onPressed: _signUpWithEmailPassword,
        ),
        GoogleButton(onPressed: isLoading ? null : _signInWithGoogle),
        TextButton(
          onPressed:
              () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const LoginPage()),
              ),
          child: const Text('I have an account'),
        ),
      ],
    );
  }
}
