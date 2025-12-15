import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final GoogleSignIn _googleSignIn = GoogleSignIn();

  /// Sign in with Google (returns UserCredential or null if cancelled)
  static Future<UserCredential?> signInWithGoogle() async {
    try {
      // Trigger the sign-in flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null; // User aborted

      // Obtain auth details from the request
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Create a new credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase
      return await _auth.signInWithCredential(credential);
    } catch (e) {
      //print("Google Sign-In error: $e");
      Get.snackbar(
        "Google Sign-In error.",
        "Something went wrong. During Google Sign-in.",
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(20),
        // backgroundColor: Colors.black.withOpacity(0.8),
        backgroundColor: Colors.redAccent.withValues(alpha: 0.3),
        colorText: Colors.white,
      );
      return null;
    }
  }

  /// Sign out
  static Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  /// Current user stream
  static Stream<User?> get userChanges => _auth.userChanges();
}
