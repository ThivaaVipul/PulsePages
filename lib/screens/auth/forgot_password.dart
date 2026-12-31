import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pulsepages/components/show_message.dart';
import 'package:pulsepages/screens/auth/auth_layout.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  // ignore: library_private_types_in_public_api
  _ForgotPasswordPageState createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final TextEditingController emailController = TextEditingController();
  bool _isLoading = false;

  Future<void> _resetPassword() async {
    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
    });

    try {
      await _auth.sendPasswordResetEmail(email: emailController.text.trim());

      if (!mounted) return;
      showMessage(context, 'Check your email for the link.');

      emailController.clear();

      // Navigate back to the login page
      Navigator.pop(context);
    } catch (e) {
      debugPrint('Sending the reset email failed: $e');
      if (!mounted) return;
      showMessage(context, "Couldn't send it. Check the address.");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'New password',
      children: [
        AuthField(
          controller: emailController,
          label: 'Email',
          keyboardType: TextInputType.emailAddress,
        ),
        AuthButton(
          label: 'Email me a link',
          isLoading: _isLoading,
          onPressed: _resetPassword,
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back'),
        ),
      ],
    );
  }
}
