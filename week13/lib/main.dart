import 'package:flutter/material.dart';

import 'pages/task_page.dart';

void main() {
  runApp(const Week13CiCdApp());
}

class Week13CiCdApp extends StatelessWidget {
  const Week13CiCdApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Week 13 - CI/CD & Automation',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light,
        ),
      ),
      home: const TaskPage(),
    );
  }
}
