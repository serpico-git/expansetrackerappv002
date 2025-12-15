import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expansetrackerv002/services/biometric_locker.dart';
import 'package:expansetrackerv002/services/firestore_services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'controllers/transaction_controller.dart';
import 'pages/auth_pages/login_page.dart'; // Ensure you have your login page
import 'pages/widgets/app_wrapper.dart';
import 'package:firebase_auth/firebase_auth.dart';

const String __app_id = 'expense-tracker-ledger-app';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // NEW: Initialize FirestoreService with the application ID
  FirestoreService.initialize(__app_id);

  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  // 2. REGISTER THE SERVICE FIRST (The dependency)
  // Get.put registers the instance for global access
  Get.put(FirestoreService());

  // 3. REGISTER THE CONTROLLER
  // The TransactionController's onInit will run here and try to find FirestoreService
  Get.put(TransactionController());

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Robinhood-inspired Palette
    const rhGreen = Color(0xFF00C805);
    const rhBlack = Colors.black;
    return GetMaterialApp(
      title: 'Ledger',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        primaryColor: rhBlack,
        scaffoldBackgroundColor: Colors.white,

        // Minimalist AppBar
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          scrolledUnderElevation: 0,
          titleTextStyle: TextStyle(
            color: rhBlack,
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
          iconTheme: IconThemeData(color: rhBlack),
        ),

        // Clean Input Decoration
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF5F8FA), // Very subtle grey for inputs
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: rhGreen, width: 2),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 18,
          ),
          labelStyle: const TextStyle(
            color: Colors.grey,
            fontWeight: FontWeight.w500,
          ),
        ),

        // Text Theme
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: rhBlack, fontWeight: FontWeight.w600),
          bodyMedium: TextStyle(color: rhBlack),
        ),

        // Color Scheme
        colorScheme: const ColorScheme.light(
          primary: rhBlack,
          secondary: rhGreen,
          surface: Colors.white,
          error: Color(0xFFFF5000), // Robinhood Orange/Red
        ),
        useMaterial3: true,
      ),
      // home: StreamBuilder<User?>(
      //   stream: FirebaseAuth.instance.authStateChanges(),
      //   builder: (context, snapshot) {
      //     if (snapshot.hasData) return const AppWrapper();
      //     return const LoginPage();
      //   },
      // ),
      home: BiometricLocker(child: const Root()),
    );
  }
}

class Root extends StatelessWidget {
  const Root({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          // User is authenticated, show the main application wrapper
          return const AppWrapper();
          // return BiometricLocker(
          //   // Replace 'AppWrapper' with whatever widget is your main app screen
          //   child: AppWrapper(),
          // );
        }

        // Not logged in - show LoginScreen. You said this is already done; placeholder below.
        return const LoginPage();
      },
    );
  }
}
