import 'package:flutter/material.dart';
import 'package:sub_vigil/pages/home_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SubVigil',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2857D9)),
        scaffoldBackgroundColor: const Color(0xFFF5F8FF),
      ),
      home: const HomePage(),
    );
  }
}
