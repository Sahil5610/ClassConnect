import 'package:classconnect/widgets/home_screen.dart';
import 'package:classconnect/widgets/session_prefs.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

const kPrimaryTeal = Color(0xFF4A90E2);

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final _loginFormKey = GlobalKey<FormState>();
  final _loginEmail = TextEditingController();
  final _loginPassword = TextEditingController();
  String _loginRole = 'student';
  bool _loginPasswordVisible = false;
  bool _loginLoading = false;

  final _registerFormKey = GlobalKey<FormState>();
  final _registerName = TextEditingController();
  final _registerEmail = TextEditingController();
  final _registerPassword = TextEditingController();
  final _registerClassDiv = TextEditingController();
  final _registerSubject = TextEditingController();
  final _registerFacultyRole = TextEditingController();
  String _registerRole = 'student';
  bool _registerPasswordVisible = false;
  bool _registerLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _loginEmail.dispose();
    _loginPassword.dispose();
    _registerName.dispose();
    _registerEmail.dispose();
    _registerPassword.dispose();
    _registerClassDiv.dispose();
    _registerSubject.dispose();
    _registerFacultyRole.dispose();
    super.dispose();
  }

  Future<void> _saveUserProfile(User user, String role, {String? subject, String? designation, String? classDivision}) async {
    // Build update map — never overwrite existing subject/designation with null on login
    final Map<String, dynamic> data = {
      'uid': user.uid,
      'name': user.displayName ?? 'User',
      'email': user.email ?? '',
      'role': role,
    };
    if (subject != null && subject.isNotEmpty) data['subject'] = subject;
    if (designation != null && designation.isNotEmpty) data['designation'] = designation;
    if (classDivision != null && classDivision.isNotEmpty) data['classDivision'] = classDivision;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .set(data, SetOptions(merge: true));
  }

  void _goToDashboard(String role, {String? classDivision}) {
    SessionPrefs.save(role: role, classDivision: classDivision);
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, __, ___) => Dashboard(role: role, classDivision: classDivision),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _onLogin() async {
    if (!_loginFormKey.currentState!.validate()) return;
    setState(() => _loginLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _loginEmail.text.trim(),
        password: _loginPassword.text.trim(),
      );
      final user = FirebaseAuth.instance.currentUser!;
      await _saveUserProfile(user, _loginRole);
      // fetch classDivision from Firestore for students
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final classDiv = (doc.data() as Map<String, dynamic>?)?['classDivision'] as String?;
      _goToDashboard(_loginRole, classDivision: classDiv);
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? 'Login failed');
    } finally {
      if (mounted) setState(() => _loginLoading = false);
    }
  }

  Future<void> _onRegister() async {
    if (!_registerFormKey.currentState!.validate()) return;
    setState(() => _registerLoading = true);
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _registerEmail.text.trim(),
        password: _registerPassword.text.trim(),
      );
      await cred.user?.updateDisplayName(_registerName.text.trim());
      await cred.user?.reload();
      final user = FirebaseAuth.instance.currentUser!;
      await _saveUserProfile(
        user,
        _registerRole,
        subject: _registerRole == 'faculty' ? _registerSubject.text.trim() : null,
        designation: _registerRole == 'faculty' ? _registerFacultyRole.text.trim() : null,
        classDivision: _registerRole == 'student' ? _registerClassDiv.text.trim() : null,
      );
      _goToDashboard(_registerRole,
          classDivision: _registerRole == 'student' ? _registerClassDiv.text.trim() : null);
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? 'Registration failed');
    } finally {
      if (mounted) setState(() => _registerLoading = false);
    }
  }

  bool _googleInitialized = false;

  Future<void> _onGoogleSignIn(String role) async {
    try {
      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize();
        _googleInitialized = true;
      }
      final googleUser = await GoogleSignIn.instance.authenticate();
      final idToken = googleUser.authentication.idToken;
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      await FirebaseAuth.instance.signInWithCredential(credential);
      _goToDashboard(role);
    } catch (e) {
      _showError('Google sign-in failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xff5f2c82), Color(0xff49a09d)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 48),
                  const Icon(Icons.school, size: 64, color: Colors.white),
                  const SizedBox(height: 12),
                  const Text('ClassConnect',
                      style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)),
                  const Text('Connect • Learn • Grow',
                      style: TextStyle(fontSize: 14, color: Colors.white70)),
                  const SizedBox(height: 36),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 16, offset: const Offset(0, 8))],
                    ),
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                          child: TabBar(
                            controller: _tabController,
                            indicatorColor: kPrimaryTeal,
                            labelColor: kPrimaryTeal,
                            unselectedLabelColor: Colors.grey,
                            indicatorWeight: 3,
                            tabs: const [Tab(text: 'Login'), Tab(text: 'Register')],
                          ),
                        ),
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.6,
                          child: TabBarView(
                            controller: _tabController,
                            children: [_buildLoginForm(), _buildRegisterForm()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleToggle(String selected, ValueChanged<String> onChanged) {
    return Row(
      children: [
        _roleChip('Student', 'student', selected, onChanged),
        const SizedBox(width: 12),
        _roleChip('Faculty', 'faculty', selected, onChanged),
      ],
    );
  }

  Widget _roleChip(String label, String value, String selected, ValueChanged<String> onChanged) {
    final isSelected = selected == value;
    return GestureDetector(
      onTap: () => onChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? kPrimaryTeal : Colors.grey[100],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? kPrimaryTeal : Colors.grey.shade300),
        ),
        child: Row(
          children: [
            Icon(value == 'student' ? Icons.person : Icons.school,
                size: 16, color: isSelected ? Colors.white : Colors.grey),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    color: isSelected ? Colors.white : Colors.grey[700],
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildLoginForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _loginFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('I am a:', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
            const SizedBox(height: 8),
            _buildRoleToggle(_loginRole, (v) => setState(() => _loginRole = v)),
            const SizedBox(height: 16),
            _buildTextField(controller: _loginEmail, label: 'Email', icon: Icons.email_outlined,
                validator: (v) => (v == null || !v.contains('@')) ? 'Enter valid email' : null),
            const SizedBox(height: 14),
            _buildTextField(
              controller: _loginPassword, label: 'Password', icon: Icons.lock_outline,
              obscure: !_loginPasswordVisible,
              suffixIcon: IconButton(
                icon: Icon(_loginPasswordVisible ? Icons.visibility : Icons.visibility_off, size: 20),
                onPressed: () => setState(() => _loginPasswordVisible = !_loginPasswordVisible),
              ),
              validator: (v) => (v == null || v.length < 6) ? 'Min 6 characters' : null,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity, height: 48,
              child: ElevatedButton(
                onPressed: _loginLoading ? null : _onLogin,
                style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryTeal,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
                child: _loginLoading
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Login', style: TextStyle(fontSize: 16, color: Colors.white)),
              ),
            ),
            const SizedBox(height: 16),
            _buildGoogleButton(_loginRole),
          ],
        ),
      ),
    );
  }

  Widget _buildRegisterForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _registerFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('I am a:', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
            const SizedBox(height: 8),
            _buildRoleToggle(_registerRole, (v) => setState(() => _registerRole = v)),
            const SizedBox(height: 16),
            _buildTextField(controller: _registerName, label: 'Full Name', icon: Icons.person_outline,
                validator: (v) => (v == null || v.isEmpty) ? 'Enter your name' : null),
            const SizedBox(height: 12),
            _buildTextField(controller: _registerEmail, label: 'Email', icon: Icons.email_outlined,
                validator: (v) => (v == null || !v.contains('@')) ? 'Enter valid email' : null),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _registerPassword, label: 'Password', icon: Icons.lock_outline,
              obscure: !_registerPasswordVisible,
              suffixIcon: IconButton(
                icon: Icon(_registerPasswordVisible ? Icons.visibility : Icons.visibility_off, size: 20),
                onPressed: () => setState(() => _registerPasswordVisible = !_registerPasswordVisible),
              ),
              validator: (v) => (v == null || v.length < 6) ? 'Min 6 characters' : null,
            ),
            if (_registerRole == 'student') ...[
              const SizedBox(height: 12),
              _buildTextField(
                controller: _registerClassDiv,
                label: 'Class & Division (e.g. TEB71)',
                icon: Icons.class_outlined,
                validator: (v) => (v == null || v.isEmpty) ? 'Enter your class & division' : null,
              ),
            ],
            if (_registerRole == 'faculty') ...[
              const SizedBox(height: 12),
              _buildTextField(
                controller: _registerSubject,
                label: 'Teaching Subject (e.g. Data Structures)',
                icon: Icons.menu_book_outlined,
                validator: (v) => (v == null || v.isEmpty) ? 'Enter your subject' : null,
              ),
              const SizedBox(height: 12),
              _buildTextField(
                controller: _registerFacultyRole,
                label: 'Designation (e.g. Assistant Professor)',
                icon: Icons.badge_outlined,
                validator: (v) => (v == null || v.isEmpty) ? 'Enter your designation' : null,
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity, height: 48,
              child: ElevatedButton(
                onPressed: _registerLoading ? null : _onRegister,
                style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryTeal,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
                child: _registerLoading
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Register', style: TextStyle(fontSize: 16, color: Colors.white)),
              ),
            ),
            const SizedBox(height: 16),
            _buildGoogleButton(_registerRole),
          ],
        ),
      ),
    );
  }

  Widget _buildGoogleButton(String role) {
    return SizedBox(
      width: double.infinity, height: 48,
      child: OutlinedButton.icon(
        onPressed: () => _onGoogleSignIn(role),
        icon: Image.network('https://cdn-icons-png.flaticon.com/512/2991/2991148.png', height: 20),
        label: const Text('Continue with Google', style: TextStyle(color: Colors.black87)),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: Colors.grey.shade300),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscure = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: kPrimaryTeal, size: 20),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.grey[100],
        contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }
}
