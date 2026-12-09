import 'dart:convert';
import 'package:classconnect/config/app_env.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';
import "package:flutter/material.dart";

const _purple = Color.fromARGB(255, 124, 92, 191);
const _darkPurple = Color.fromARGB(255, 113, 68, 192);

class AttendanceAIScreen extends StatefulWidget {
  const AttendanceAIScreen({super.key});

  @override
  State<AttendanceAIScreen> createState() => _AttendanceAIScreenState();
}

class _AttendanceAIScreenState extends State<AttendanceAIScreen> {
  String result = "";
  bool loading = false;
  int present = 0;
  int totalClasses = 30;
  double percentage = 0;
  String riskLevel = "";

  final model = GenerativeModel(
    model: 'gemini-2.5-flash',
    apiKey: requiredEnv('ATTENDANCE_GEMINI_API_KEY'),
  );

  @override
  void initState() {
    super.initState();
    analyzeAttendance();
  }

  Future<void> analyzeAttendance() async {
    setState(() {
      loading = true;
      result = "";
      riskLevel = "";
    });

    final uid = FirebaseAuth.instance.currentUser?.uid;

    // Fetch weeklyLectures from user profile
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    final userData = userDoc.data() as Map<String, dynamic>? ?? {};
    final weeklyLectures = (userData['weeklyLectures'] as num?)?.toInt() ?? 6;

    // Get the earliest attendance record to calculate weeks elapsed
    final snapshot = await FirebaseFirestore.instance
        .collection('attendance')
        .where('studentUid', isEqualTo: uid)
        .get();

    present = snapshot.docs.length;

    // Calculate weeks elapsed from first attendance or default to current week count
    int weeksElapsed = 1;
    if (snapshot.docs.isNotEmpty) {
      final timestamps = snapshot.docs
          .map((d) => (d.data() as Map)['timestamp'] as Timestamp?)
          .where((t) => t != null)
          .map((t) => t!.toDate())
          .toList();
      if (timestamps.isNotEmpty) {
        timestamps.sort();
        final firstDate = timestamps.first;
        final diff = DateTime.now().difference(firstDate).inDays;
        weeksElapsed = (diff / 7).ceil().clamp(1, 52);
      }
    }

    // Total classes = weekly lectures × weeks elapsed
    totalClasses = (weeklyLectures * weeksElapsed).clamp(present, 9999);

    final absent = totalClasses - present;
    percentage = totalClasses > 0 ? (present / totalClasses) * 100 : 0;

    final prompt = """
A student has:
Present: $present classes
Absent: $absent classes
Attendance: ${percentage.toStringAsFixed(2)}%
Total Classes Conducted: $totalClasses
Weekly Lectures: $weeklyLectures per week
Weeks Elapsed: $weeksElapsed weeks

Analyze and return ONLY a JSON object with this structure (no markdown, no extra text):
{
  "risk": "Safe" or "Warning" or "Danger",
  "summary": "One line summary",
  "explanation": "2-3 sentence explanation",
  "suggestion": "Actionable improvement tip"
}
""";

    try {
      final response = await model.generateContent([Content.text(prompt)]);
      final raw = response.text ?? "";
      _parseResult(raw);
    } catch (e) {
      setState(() {
        result = "Error: $e";
      });
    }

    setState(() => loading = false);
  }

  void _parseResult(String raw) {
    try {
      final cleaned = raw
          .replaceAll(RegExp(r'```json\s*'), '')
          .replaceAll(RegExp(r'```\s*'), '')
          .trim();
      final json = jsonDecode(cleaned) as Map<String, dynamic>;
      setState(() {
        riskLevel = json['risk'] ?? '';
        result = [
          json['summary'] ?? '',
          json['explanation'] ?? '',
          json['suggestion'] ?? '',
        ].where((s) => s.isNotEmpty).join('\n\n');
      });
    } catch (_) {
      setState(() {
        result = raw;
      });
    }
  }

  Color get _riskColor {
    switch (riskLevel) {
      case 'Danger':
        return Colors.red;
      case 'Warning':
        return Colors.orange;
      case 'Safe':
        return Colors.green;
      default:
        return _purple;
    }
  }

  IconData get _riskIcon {
    switch (riskLevel) {
      case 'Danger':
        return Icons.dangerous_rounded;
      case 'Warning':
        return Icons.warning_amber_rounded;
      case 'Safe':
        return Icons.check_circle_rounded;
      default:
        return Icons.analytics_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FB),
      body: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
            decoration: const BoxDecoration(
              color: _purple,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios_new,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "AI Powered 🤖",
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                    Text(
                      "Attendance Risk",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                GestureDetector(
                  onTap: analyzeAttendance,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.refresh_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: loading
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: _purple),
                        SizedBox(height: 16),
                        Text(
                          "Analyzing your attendance...",
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        // Stats row
                        Row(
                          children: [
                            _statCard("Present", "$present", Colors.green),
                            const SizedBox(width: 12),
                            _statCard(
                              "Absent",
                              "${totalClasses - present}",
                              Colors.red,
                            ),
                            const SizedBox(width: 12),
                            _statCard(
                              "Percentage",
                              "${percentage.toStringAsFixed(1)}%",
                              _purple,
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Progress bar
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.07),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    "Attendance Progress",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  Text(
                                    "${percentage.toStringAsFixed(1)}%",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: _riskColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: percentage / 100,
                                  minHeight: 12,
                                  backgroundColor: Colors.black12,
                                  color: _riskColor,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text("Min required: 75%", style: TextStyle(fontSize: 12, color: Colors.grey)),
                                  Text("$present / $totalClasses classes", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Risk card
                        if (riskLevel.isNotEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: _riskColor.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _riskColor.withOpacity(0.3),
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: _riskColor.withOpacity(0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _riskIcon,
                                    color: _riskColor,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        riskLevel,
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: _riskColor,
                                        ),
                                      ),
                                      Text(
                                        "Risk Level",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: _riskColor.withOpacity(0.7),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                        const SizedBox(height: 16),

                        // AI Analysis card
                        if (result.isNotEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.07),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: _purple.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        "🤖",
                                        style: TextStyle(fontSize: 18),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    const Text(
                                      "AI Analysis",
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: _darkPurple,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                const Divider(height: 1, color: Colors.black12),
                                const SizedBox(height: 14),
                                Text(
                                  result,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.black54,
                                    height: 1.7,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.07),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
