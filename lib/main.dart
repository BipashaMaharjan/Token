import 'package:flutter/material.dart';
import 'package:line_status/User/Features/welcome.dart';
import 'package:line_status/User/Features/profile_screen.dart';
import 'package:line_status/User/Features/login.dart';
import 'package:line_status/User/Features/signup.dart';
import 'package:line_status/User/Features/dashboard.dart';
import 'package:line_status/staff/Features/staff_dashboard.dart';
import 'package:line_status/User/Features/token_booking.dart';
import 'package:line_status/User/Features/token_statuspage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

 Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const supabaseUrl = 'https://mldlqkxchilmwgeydwle.supabase.co';
  const supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im1sZGxxa3hjaGlsbXdnZXlkd2xlIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTI2NzcwNjYsImV4cCI6MjA2ODI1MzA2Nn0.QjD5zlcq2_sEvmGZEMntVMKlekd-atTX14lcHiOS2s0';

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  runApp(const MyApp());
}


class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Token System',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const WelcomeScreen(),
      routes: {
        '/profile': (context) => const ProfileScreen(),
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignupScreen(),
        '/user/dashboard': (context) => const UserDashboard(),
        '/staff/dashboard': (context) => const StaffDashboard(),
        '/token/booking': (context) => const TokenBookingScreen(),
      },
    );
  }
}

