import 'package:flutter/material.dart';
import 'login_screen.dart';

void main() {
  runApp(const LabGlowApp());
}

class LabGlowApp extends StatelessWidget {
  const LabGlowApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'LabGlow Enterprise',
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF9FAFB),
        primaryColor: const Color(0xFF111827),
      ),
      home: const LoginScreen(),
    );
  }
}