import 'package:flutter/material.dart';

import 'screens/abby_html_screen.dart';

void main() => runApp(const AbbyTvApp());

class AbbyTvApp extends StatelessWidget {
  const AbbyTvApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ABBY TV',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF080B14),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B7CFF),
          brightness: Brightness.dark,
          surface: const Color(0xFF111725),
        ),
      ),
      home: const AbbyHtmlScreen(),
    );
  }
}
