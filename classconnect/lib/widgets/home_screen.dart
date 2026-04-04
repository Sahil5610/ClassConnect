import 'package:classconnect/Community/comm.dart';
import 'package:classconnect/lost&found/lost_found.dart';
import 'package:classconnect/Events/events.dart';
import 'package:classconnect/Attendance/qrs.dart';
import 'package:classconnect/chat/chat_screen.dart';
import 'package:classconnect/notice.dart';
import 'package:classconnect/Notice/notice_student.dart';
import 'package:classconnect/Notice/notice_facultiy.dart';
import 'package:classconnect/Report_issues/issue_reporting.dart';
import 'package:classconnect/Report_issues/issue_fetch.dart';
import 'package:classconnect/paper_analyzer/anaylze.dart';
import 'package:classconnect/widgets/profile.dart';
import 'package:classconnect/widgets/session_prefs.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class Dashboard extends StatefulWidget {
  final String role;
  final String? classDivision;
  const Dashboard({super.key, required this.role, this.classDivision});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final bool isStudent = widget.role == 'student';

    final pages = [
      _homePage(context, isStudent),
      isStudent ? const NoticeHubScreen() : AddNoticeScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (i) => setState(() => _selectedIndex = i),
        selectedItemColor: const Color(0xFF7C5CBF),
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Modules',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications_active),
            label: 'Notices',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _homePage(BuildContext context, bool isStudent) {
    return Column(
      children: [
        _header(context, isStudent),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Full-width Attendance card
                _wideCard(
                  title: 'Attendance',
                  subtitle: isStudent
                      ? 'View your attendance history'
                      : 'View all scanned attendance',
                  icon: Icons.fact_check,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => isStudent
                          ? const StudentAttendanceHistoryScreen()
                          : const AttendanceListScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // 2-column grid for remaining cards
                GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _dashboardCard(
                      title: 'Events',
                      icon: Icons.event,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const EventsScreen()),
                      ),
                    ),
                    _dashboardCard(
                      title: 'Report Issue',
                      icon: Icons.report_problem,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => isStudent
                              ? IssueScreen()
                              : IssueDashboardScreen(),
                        ),
                      ),
                    ),
                    _dashboardCard(
                      title: 'Lost & Found',
                      icon: Icons.search,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const LostFoundScreen(),
                        ),
                      ),
                    ),
                    _dashboardCard(
                      title: 'Community',
                      icon: Icons.groups,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => CommunityScreen()),
                      ),
                    ),
                    _dashboardCard(
                      title: 'Paper Analyzer',
                      icon: Icons.analytics,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => AnalyzerScreen()),
                      ),
                    ),
                    _dashboardCard(
                      title: 'Chat',
                      icon: Icons.chat_bubble,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(role: widget.role),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _profilePage() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              color: Color(0xFFD6C6F0),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person, color: Color(0xFF7C5CBF), size: 44),
          ),
          const SizedBox(height: 16),
          const Text(
            'Profile',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D1B69),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Coming soon',
            style: TextStyle(fontSize: 14, color: Color(0xFF9E7FD4)),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, bool isStudent) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color.fromARGB(255, 124, 92, 191),
            Color.fromARGB(255, 124, 92, 191),
          ],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Hello 👋",
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
                Text(
                  isStudent ? "Student Dashboard" : "Faculty Dashboard",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                if (isStudent &&
                    widget.classDivision != null &&
                    widget.classDivision!.isNotEmpty)
                  Text(
                    widget.classDivision!.toUpperCase(),
                    style: const TextStyle(color: Colors.white60, fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),

          if (isStudent)
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AttendanceScreen(role: 'student'),
                  ),
                ),
              ),
            ),
          if (!isStudent)
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                icon: const Icon(Icons.qr_code, color: Colors.white),
                tooltip: 'Generate QR',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AttendanceScreen(role: 'faculty'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _wideCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color.fromARGB(
                  255,
                  113,
                  68,
                  192,
                ).withOpacity(0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                icon,
                size: 30,
                color: const Color.fromARGB(255, 113, 68, 192),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color.fromARGB(255, 124, 92, 191),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: Colors.black45),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Color.fromARGB(255, 124, 92, 191),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dashboardCard({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 36,
              color: const Color.fromARGB(255, 113, 68, 192),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: Color.fromARGB(255, 124, 92, 191),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
