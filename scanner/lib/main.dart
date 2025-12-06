import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'pages/home_page.dart';
import 'services/firebase_service.dart';
import 'services/nfc_handler.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  try {
    await FirebaseService.initialize();
    if (FirebaseService.isInitialized) {
      print('[Main] ✅ Firebase ready - notifications enabled');
    } else {
      print('[Main] ⚠️ Firebase not initialized - notifications disabled');
      print(
        '[Main] To enable: Add google-services.json (Android) or GoogleService-Info.plist (iOS)',
      );
    }
  } catch (e) {
    print('[Main] Firebase initialization failed: $e');
    print('[Main] App will continue without Firebase features');
  }

  // Initialize NFC Handler
  NfcHandler.initialize();

  runApp(const ScannerApp());
}

class ScannerApp extends StatelessWidget {
  const ScannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      builder: (context, child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'NFC Scanner',
        theme: _buildTheme(),
        home: child,
      ),
      child: const HomePage(),
    );
  }

  ThemeData _buildTheme() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: const Color(0xFF0D111A),
      colorScheme: base.colorScheme.copyWith(
        primary: const Color(0xFF34D399),
        secondary: const Color(0xFF60A5FA),
        surface: Colors.white.withOpacity(0.08),
      ),
      textTheme: TextTheme(
        bodySmall: TextStyle(fontSize: 10.sp, color: Colors.white70),
        bodyMedium: TextStyle(fontSize: 12.sp, color: Colors.white70),
        titleMedium: TextStyle(
          fontSize: 14.sp,
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: TextStyle(
          fontSize: 14.sp,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      cardColor: const Color(0x66202735),
    );
  }
}
