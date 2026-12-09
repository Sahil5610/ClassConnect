import 'package:flutter_dotenv/flutter_dotenv.dart';

String requiredEnv(String name) {
  final value = dotenv.env[name];
  if (value == null || value.isEmpty) {
    throw StateError('Missing required environment variable: $name');
  }
  return value;
}
