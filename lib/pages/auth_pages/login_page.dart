import 'package:expansetrackerv002/services/auth_services.dart';
import 'package:flutter/material.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _loading = false;
  String? _error;

  Future<void> _handleSignIn() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await AuthService.signInWithGoogle();
      if (result == null) {
        // User cancelled
        setState(() {
          _error = 'Sign in cancelled.';
        });
      }
      // If success, StreamBuilder in main will navigate to Home automatically
    } catch (e) {
      setState(() {
        _error = 'Sign in failed: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign in')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const FlutterLogo(size: 120),
              const SizedBox(height: 24),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ElevatedButton.icon(
                icon: const Icon(Icons.login),
                label: _loading
                    ? const Text('Signing in...')
                    : const Text('Sign in with Google'),
                onPressed: _loading ? null : _handleSignIn,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
