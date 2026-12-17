import 'package:flutter/material.dart';

void main() {
  runApp(const QuishCheckApp());
}

/// Root widget for quishcheck.
class QuishCheckApp extends StatelessWidget {
  const QuishCheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'quishcheck',
      theme: ThemeData(useMaterial3: true),
      home: const Scaffold(body: Center(child: Text('quishcheck'))),
    );
  }
}
