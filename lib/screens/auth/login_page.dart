import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pulsepages/components/show_message.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pulsepages/screens/auth/auth_layout.dart';
import 'package:pulsepages/screens/auth/signup_page.dart';
import 'package:pulsepages/screens/home_page.dart';
import 'forgot_password.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  // ignore: library_private_types_in_public_api
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool isLoading = false;

  void _showToast(String message) {
    if (mounted) showMessage(context, message);
  }

  Future<void> _signInWithEmailPassword() async {
    if (emailController.text.trim().isEmpty ||
        passwordController.text.trim().isEmpty) {
      _showToast("Fill in both fields.");
      return;
    }

    setState(() => isLoading = true);

    try {
      final UserCredential userCredential = await _auth
          .signInWithEmailAndPassword(
            email: emailController.text.trim(),
            password: passwordController.text.trim(),
          );

      if (userCredential.user != null) {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => HomePage()),
          );
        }
      }
    } on FirebaseAuthException catch (e) {
      _showToast(_getFriendlyErrorMessage(e.code));
    } catch (e) {
      _showToast("Couldn't log in. Try again.");
    }

    if (mounted) setState(() => isLoading = false);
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

      if (userCredential.user != null) {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => HomePage()),
          );
        }
      }
    } catch (e) {
      _showToast("Couldn't log in with Google. Try again.");
    }
    if (mounted) {
      setState(() => isLoading = false);
    }
  }

  String _getFriendlyErrorMessage(String errorCode) {
    switch (errorCode) {
      case 'user-not-found':
        return "No account with this email.";
      case 'wrong-password':
        return "Wrong password.";
      case 'invalid-email':
        return "That's not an email address.";
      case 'user-disabled':
        return "This account has been disabled.";
      default:
        return "Wrong email or password.";
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Pulse Pages',
      children: [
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
        AuthButton(
          label: 'Log in',
          isLoading: isLoading,
          onPressed: _signInWithEmailPassword,
        ),
        GoogleButton(onPressed: isLoading ? null : _signInWithGoogle),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed:
                  () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const SignUpPage()),
                  ),
              child: const Text('Create account'),
            ),
            TextButton(
              onPressed:
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ForgotPasswordPage(),
                    ),
                  ),
              child: const Text('Forgot password?'),
            ),
          ],
        ),
      ],
    );
  }
}
