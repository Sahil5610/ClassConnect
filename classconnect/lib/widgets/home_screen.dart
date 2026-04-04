import 'package:classconnect/chat/chat_screen.dart';
import 'package:classconnect/widgets/login_screen.dart';
import 'package:classconnect/notice.dart';
import 'package:classconnect/Notice/notice_student.dart';
import 'package:classconnect/Notice/notice_facultiy.dart';
import 'package:classconnect/Report_issues/issue_reporting.dart';
import 'package:classconnect/Report_issues/issue_fetch.dart';
import 'package:classconnect/paper_analyzer/anaylze.dart';
import 'package:classconnect/widgets/session_prefs.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
// import 'package:student_companion/screens/event_screen.dart';
// import 'package:student_companion/screens/issue_screen.dart';
// import 'attendance_screen.dart';
// import 'notice_screen.dart';

// TODO: create these screens later
// import 'lost_found_screen.dart';
// import 'community_screen.dart';
// import 'chat_home.dart';

class Dashboard extends StatelessWidget {
  final String role;
  final String? classDivision;
  const Dashboard({super.key, required this.role, this.classDivision});

  @override
  Widget build(BuildContext context) {
    final bool isStudent = role == 'student';

    return Scaffold(
      body: Column(
        children: [
          _header(context, isStudent),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  int crossAxisCount = constraints.maxWidth > 600 ? 3 : 2;

                  return GridView.count(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    children: [

                      _dashboardCard(
                        title: 'Attendance',
                        icon: Icons.qr_code_scanner,
                        colors: [Colors.indigo, Colors.blue],
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => NoticeScreen(),
                          ),
                        ),
                      ),

                      _dashboardCard(
                        title: 'Notices',
                        icon: Icons.notifications_active,
                        colors: [Colors.orange, Colors.deepOrange],
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => isStudent
                                ? NoticeHubScreen()
                                : AddNoticeScreen(),
                          ),
                        ),
                      ),

                      _dashboardCard(
                        title: 'Events',
                        icon: Icons.event,
                        colors: [Colors.purple, Colors.pink],
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => NoticeScreen(),
                          ),
                        ),
                      ),

                      _dashboardCard(
                        title: 'Report Issue',
                        icon: Icons.report_problem,
                        colors: [Colors.red, Colors.redAccent],
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => isStudent
                                ? IssueScreen()
                                : IssueDashboardScreen(),
                          ),
                        ),
                      ),

                      /// 🆕 LOST & FOUND
                      _dashboardCard(
                        title: 'Lost & Found',
                        icon: Icons.search,
                        colors: [Colors.teal, Colors.green],
                        onTap: () {},
                      ),

                      /// 🆕 COMMUNITY
                      _dashboardCard(
                        title: 'Community',
                        icon: Icons.groups,
                        colors: [Colors.cyan, Colors.blueAccent],
                        onTap:  () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(role: role),
                          ),
                        ),
                      ),

                      _dashboardCard(
                        title: 'Paper Analyzer',
                        icon: Icons.analytics,
                        colors: [Color(0xFF1B5E20), Color(0xFF4CAF7D)],
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => AnalyzerScreen()),
                        ),
                      ),

                      /// 🆕 CHAT
                      _dashboardCard(
                        title: 'Chat',
                        icon: Icons.chat_bubble,
                        colors: [Colors.deepPurple, Colors.indigo],
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ChatScreen(role: role)),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 🌈 HEADER WITH QR ICON
  Widget _header(BuildContext context, bool isStudent) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xff5f2c82), Color(0xff49a09d)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Hello 👋",
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
              Text(
                isStudent ? "Student Dashboard" : "Faculty Dashboard",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold),
              ),
              if (isStudent && classDivision != null && classDivision!.isNotEmpty)
                Text(
                  classDivision!.toUpperCase(),
                  style: const TextStyle(color: Colors.white60, fontSize: 13),
                ),
            ],
          ),
          Spacer(),

          // Logout button
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: const Icon(Icons.logout, color: Colors.white),
              tooltip: 'Logout',
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                await SessionPrefs.clear();
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              },
            ),
          ),

          const SizedBox(width: 8),

          /// 📷 QR SCANNER ONLY FOR STUDENTS
          if (isStudent)
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                icon: Icon(Icons.qr_code_scanner, color: Colors.white),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => NoticeScreen(),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  /// 🎨 NEW BEAUTIFUL CARD
  Widget _dashboardCard({
    required String title,
    required IconData icon,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: colors.last.withOpacity(0.4),
              blurRadius: 8,
              offset: Offset(0, 4),
            )
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 45, color: Colors.white),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}