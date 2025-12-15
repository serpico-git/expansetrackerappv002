import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart'; // For PlatformException

// Initialize the Local Authentication handler
final LocalAuthentication _auth = LocalAuthentication();

class BiometricLocker extends StatefulWidget {
  final Widget child;

  // The child is the main content of your app (e.g., AppWrapper or HomePage)
  const BiometricLocker({super.key, required this.child});

  @override
  State<BiometricLocker> createState() => _BiometricLockerState();
}

class _BiometricLockerState extends State<BiometricLocker>
    with WidgetsBindingObserver {
  // --- STATE MANAGEMENT ---
  bool _isAuthenticated = false;
  bool _isAttemptingAuth = false;

  @override
  void initState() {
    super.initState();
    // Start listening for app lifecycle changes (e.g., coming back from background)
    WidgetsBinding.instance.addObserver(this);
    // Initial check when the widget loads
    _authenticateOnStartup();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // --- LIFECYCLE OBSERVER ---
  // This method handles locking the app when it resumes from the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // If the app is inactive (minimized, paused, or backgrounded)
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      // Lock the app screen when it leaves the foreground
      if (_isAuthenticated) {
        setState(() {
          _isAuthenticated = false;
        });
      }
    }
    // If the app is resuming (coming back to the foreground) and is currently locked
    else if (state == AppLifecycleState.resumed &&
        !_isAuthenticated &&
        !_isAttemptingAuth) {
      _authenticateUser(); // Trigger re-authentication
    }
  }

  // --- AUTHENTICATION LOGIC ---

  Future<void> _authenticateOnStartup() async {
    // We only need to check if biometrics are available once.
    // If not, we allow access immediately.
    final bool canAuthenticate = await _checkBiometricAvailability();

    if (canAuthenticate) {
      await _authenticateUser();
    } else {
      // No biometrics available/set up, so bypass the lock
      setState(() {
        _isAuthenticated = true;
      });
    }
  }

  Future<bool> _checkBiometricAvailability() async {
    try {
      final bool canCheck = await _auth.canCheckBiometrics;
      final List<BiometricType> available = await _auth
          .getAvailableBiometrics();

      // Return true if biometrics can be checked AND at least one type is available
      return canCheck && available.isNotEmpty;
    } on PlatformException catch (e) {
      print("Biometric Check Error: $e");
      return false; // Assume lock is disabled on error
    }
  }

  Future<void> _authenticateUser() async {
    if (_isAttemptingAuth) return;

    setState(() {
      _isAttemptingAuth = true; // Prevent multiple simultaneous attempts
    });

    try {
      final bool authenticated = await _auth.authenticate(
        localizedReason: 'Verify your identity to unlock your expense data.',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );

      setState(() {
        _isAuthenticated = authenticated;
        _isAttemptingAuth = false;
      });
    } on PlatformException catch (e) {
      print("Authentication Failed: $e");
      setState(() {
        _isAttemptingAuth = false;
        _isAuthenticated = false; // Lock the user out on critical failure
      });
    }
  }

  // --- UI RENDER ---

  @override
  Widget build(BuildContext context) {
    if (_isAuthenticated) {
      // If authentication succeeds, show the main app content
      return widget.child;
    } else {
      // If locked, show a simple lock screen over the app
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock_outline,
                size: 80,
                color: Theme.of(context).primaryColor,
              ),
              const SizedBox(height: 20),
              const Text(
                'Access Locked',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text('Authenticate to continue.'),
              const SizedBox(height: 40),
              // Button to manually retry authentication
              ElevatedButton.icon(
                onPressed: _isAttemptingAuth ? null : _authenticateUser,
                icon: const Icon(Icons.fingerprint),
                label: const Text('Retry Unlock'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 30,
                    vertical: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }
}
