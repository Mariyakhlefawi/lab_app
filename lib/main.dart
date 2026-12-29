import 'package:flutter/material.dart';
import 'login_screen.dart';

void main() {
  runApp(const MyLabApp());
}

class MyLabApp extends StatelessWidget {
  const MyLabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MyLab App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}