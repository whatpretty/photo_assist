import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PhotoAssistApp());
}

/// 摄影助手 App 入口
class PhotoAssistApp extends StatelessWidget {
  const PhotoAssistApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '摄影助手',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.blueGrey,
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
