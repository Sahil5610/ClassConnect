import 'dart:io';
import 'package:classconnect/widgets/login_screen.dart';
import 'package:classconnect/widgets/session_prefs.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

const _purple = Color.fromARGB(255, 124, 92, 191);
const _darkPurple = Color.fromARGB(255, 113, 68, 192);

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final user = FirebaseAuth.instance.currentUser;
  File? _pickedImage;
  Map<String, dynamic> _data = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final doc = await FirebaseFirestore.instance.collection('users').doc(user?.uid).get();
    setState(() {
      _data = doc.data() as Map<String, dynamic>? ?? {};
      _loading = false;
    });
  }

  Future<void> _pickImage() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            ListTile(
              leading: const CircleAvatar(backgroundColor: Color.fromARGB(30, 124, 92, 191), child: Icon(Icons.photo_library, color: _purple)),
              title: const Text('Choose from Gallery'),
              onTap: () async {
                Navigator.pop(context);
                final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
                if (picked != null) setState(() => _pickedImage = File(picked.path));
              },
            ),
            ListTile(
              leading: const CircleAvatar(backgroundColor: Color.fromARGB(30, 124, 92, 191), child: Icon(Icons.camera_alt, color: _purple)),
              title: const Text('Take a Photo'),
              onTap: () async {
                Navigator.pop(context);
                final picked = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 80);
                if (picked != null) setState(() => _pickedImage = File(picked.path));
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _openEditSheet() {
    final isStudent = (_data['role'] ?? '') == 'student';
    final nameCtrl = TextEditingController(text: _data['name'] ?? '');
    final classCtrl = TextEditingController(text: _data['classDivision'] ?? '');
    final yearCtrl = TextEditingController(text: _data['year'] ?? '');
    final weeklyCtrl = TextEditingController(text: _data['weeklyLectures']?.toString() ?? '');
    final subjectCtrl = TextEditingController(text: _data['subject'] ?? '');
    final designationCtrl = TextEditingController(text: _data['designation'] ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 24, bottom: MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Edit Profile", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _darkPurple)),
              const SizedBox(height: 20),
              _sheetField("Full Name", nameCtrl, Icons.person_outline),
              if (isStudent) ...[
                _sheetField("Class & Division", classCtrl, Icons.class_),
                _sheetField("Year (e.g. 3rd Year)", yearCtrl, Icons.school_outlined),
                _sheetField("Weekly Lectures (e.g. 30)", weeklyCtrl, Icons.calendar_today, keyboardType: TextInputType.number),
              ] else ...[
                _sheetField("Subject", subjectCtrl, Icons.menu_book_outlined),
                _sheetField("Designation", designationCtrl, Icons.badge_outlined),
              ],
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () async {
                  final updates = <String, dynamic>{'name': nameCtrl.text.trim()};
                  if (isStudent) {
                    updates['classDivision'] = classCtrl.text.trim();
                    updates['year'] = yearCtrl.text.trim();
                    final wl = int.tryParse(weeklyCtrl.text.trim());
                    if (wl != null) updates['weeklyLectures'] = wl;
                  } else {
                    updates['subject'] = subjectCtrl.text.trim();
                    updates['designation'] = designationCtrl.text.trim();
                  }
                  await FirebaseFirestore.instance.collection('users').doc(user?.uid).update(updates);
                  await user?.updateDisplayName(nameCtrl.text.trim());
                  Navigator.pop(ctx);
                  _loadData();
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: _purple,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(color: _purple.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: const Center(child: Text("Save Changes", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sheetField(String label, TextEditingController ctrl, IconData icon, {TextInputType keyboardType = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: ctrl,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: _purple, size: 20),
          filled: true,
          fillColor: const Color(0xFFF4F8FB),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _purple, width: 1.5)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(backgroundColor: Colors.white, body: Center(child: CircularProgressIndicator(color: _purple)));

    final name = _data['name'] ?? 'User';
    final email = _data['email'] ?? '';
    final role = _data['role'] ?? '';
    final isStudent = role == 'student';
    final classDivision = _data['classDivision'] ?? '';
    final year = _data['year'] ?? '';
    final subject = _data['subject'] ?? '';
    final designation = _data['designation'] ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FB),
      body: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(top: 60, bottom: 28),
            decoration: const BoxDecoration(
              color: _purple,
              borderRadius: BorderRadius.only(bottomLeft: Radius.circular(35), bottomRight: Radius.circular(35)),
            ),
            child: Column(
              children: [
                // Avatar with edit button
                Stack(
                  children: [
                    GestureDetector(
                      onTap: _pickImage,
                      child: CircleAvatar(
                        radius: 48,
                        backgroundColor: Colors.white,
                        backgroundImage: _pickedImage != null ? FileImage(_pickedImage!) : null,
                        child: _pickedImage == null
                            ? const Icon(Icons.person, size: 52, color: _darkPurple)
                            : null,
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          child: const Icon(Icons.camera_alt, size: 16, color: _darkPurple),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 4),
                Text(email, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 6),
                // Role + class badge row
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _headerBadge(role.toUpperCase(), Icons.badge_outlined),
                      if (isStudent && classDivision.isNotEmpty)
                        _headerBadge(classDivision.toUpperCase(), Icons.class_),
                      if (isStudent && year.isNotEmpty)
                        _headerBadge(year, Icons.school_outlined),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Info tiles
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  _tile(Icons.person_outline, 'Role', role.toUpperCase()),
                  if (isStudent && classDivision.isNotEmpty)
                    _tile(Icons.class_, 'Class & Division', classDivision),
                  if (isStudent && year.isNotEmpty)
                    _tile(Icons.school_outlined, 'Year', year),
                  if (isStudent && (_data['weeklyLectures'] != null))
                    _tile(Icons.calendar_today, 'Weekly Lectures', '${_data['weeklyLectures']} lectures/week'),
                  if (!isStudent && subject.isNotEmpty)
                    _tile(Icons.menu_book_outlined, 'Subject', subject),
                  if (!isStudent && designation.isNotEmpty)
                    _tile(Icons.badge_outlined, 'Designation', designation),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),

          // Edit + Logout buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: GestureDetector(
              onTap: _openEditSheet,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _purple, width: 1.5),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.edit_outlined, color: _purple, size: 18),
                    SizedBox(width: 8),
                    Text("Edit Profile", style: TextStyle(color: _purple, fontWeight: FontWeight.bold, fontSize: 15)),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: GestureDetector(
              onTap: () async {
                await FirebaseAuth.instance.signOut();
                await SessionPrefs.clear();
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: _darkPurple,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: _purple.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.logout, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text("Logout", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerBadge(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white70, size: 12),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _tile(IconData icon, String title, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          CircleAvatar(backgroundColor: _purple.withOpacity(0.15), child: Icon(icon, color: _darkPurple)),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey), overflow: TextOverflow.ellipsis),
                Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
