import 'package:classconnect/widgets/login_screen.dart';
import 'package:classconnect/widgets/splashScreen.dart';
import 'package:classconnect/test.dart';
import 'package:classconnect/config/app_env.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  requiredEnv('GEMINI_API_KEY');
  requiredEnv('ATTENDANCE_GEMINI_API_KEY');
  await Firebase.initializeApp(
    options: FirebaseOptions(
      apiKey: requiredEnv('FIREBASE_API_KEY'),
      appId: "1:451909866194:android:a4aaead2b03c4be1aa130b",
      messagingSenderId: "451909866194",
      projectId: "innovex-ce15e",
    ),
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        primaryColor: const Color(0xFF4A90E2),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => SplashScreen(),
        '/login': (context) => const LoginScreen(),
      },
    );
  }
}
