import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class IssueScreen extends StatefulWidget {
  @override
  State<IssueScreen> createState() => _IssueScreenState();
}

class _IssueScreenState extends State<IssueScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController titleController = TextEditingController();
  final TextEditingController descController = TextEditingController();

  String category = "Academic";
  String priority = "Medium";
  bool isLoading = false;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  // 🌿 Design tokens
  static const Color _bg = Color(0xFF080D09);
  static const Color _surface = Color(0xFF111916);
  static const Color _surfaceElevated = Color(0xFF192420);
  static const Color _accent = Color(0xFF3ECF7A);
  static const Color _accentDim = Color(0xFF2A9457);
  static const Color _accentGlow = Color(0x334CAF7D);
  static const Color _textPrimary = Color(0xFFEBF2E7);
  static const Color _textSecondary = Color(0xFF7A9E82);
  static const Color _textTertiary = Color(0xFF3E5C44);
  static const Color _border = Color(0xFF1E2E22);
  static const Color _borderFocus = Color(0xFF3ECF7A);

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    titleController.dispose();
    descController.dispose();
    super.dispose();
  }

  Future<void> submitIssue() async {
    if (titleController.text.isEmpty || descController.text.isEmpty) {
      _showSnack("Please fill in all fields", isError: true);
      return;
    }

    setState(() => isLoading = true);

    try {
      await FirebaseFirestore.instance.collection("issues").add({
        "title": titleController.text.trim(),
        "description": descController.text.trim(),
        "category": category,
        "priority": priority,
        "status": "pending",
        "studentName": FirebaseAuth.instance.currentUser?.displayName ?? 'Student',
        "studentEmail": FirebaseAuth.instance.currentUser?.email ?? '',
        "createdAt": FieldValue.serverTimestamp(),
      });

      _showSnack("Issue submitted successfully");
      titleController.clear();
      descController.clear();
    } catch (e) {
      _showSnack("Something went wrong. Try again.", isError: true);
    }

    setState(() => isLoading = false);
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: _textPrimary,
              size: 18,
            ),
            const SizedBox(width: 10),
            Text(
              msg,
              style: const TextStyle(color: _textPrimary, fontSize: 14),
            ),
          ],
        ),
        backgroundColor: isError
            ? const Color(0xFF8B2020)
            : const Color(0xFF1A4731),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isError ? const Color(0xFFCF3E3E) : _accent,
            width: 0.5,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: _buildAppBar(),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SlideTransition(
          position: _slideAnim,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 28),
                _buildFormCard(),
                const SizedBox(height: 16),
                _buildPriorityCard(),
                const SizedBox(height: 28),
                _buildSubmitButton(),
                const SizedBox(height: 20),
                _buildFooterNote(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: _bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: GestureDetector(
        onTap: () => Navigator.of(context).maybePop(),
        child: Container(
          margin: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _border),
          ),
          child: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: _textSecondary,
            size: 16,
          ),
        ),
      ),
      title: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: _accent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            "Report Issue",
            style: TextStyle(
              color: _textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 16),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: _accentGlow,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _accent.withOpacity(0.3)),
          ),
          child: const Text(
            "Help",
            style: TextStyle(
              color: _accent,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: _accentGlow,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _accent.withOpacity(0.2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.flag_outlined, color: _accent, size: 13),
              const SizedBox(width: 5),
              const Text(
                "Issue Tracker",
                style: TextStyle(
                  color: _accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          "Raise an Issue",
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            color: _textPrimary,
            height: 1.1,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          "Describe the problem clearly and our team\nwill address it as soon as possible.",
          style: TextStyle(color: _textSecondary, fontSize: 14, height: 1.6),
        ),
      ],
    );
  }

  Widget _buildFormCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionLabel("ISSUE DETAILS"),
          const SizedBox(height: 16),

          // Title field
          _buildLabel("Title"),
          const SizedBox(height: 8),
          _buildTextField(
            controller: titleController,
            hint: "e.g. Wi-Fi not working in Block C",
            icon: Icons.title_rounded,
          ),
          const SizedBox(height: 18),

          // Description field
          _buildLabel("Description"),
          const SizedBox(height: 8),
          _buildTextField(
            controller: descController,
            hint: "Describe the issue in detail...",
            icon: Icons.notes_rounded,
            maxLines: 5,
          ),
          const SizedBox(height: 18),

          // Category
          _buildLabel("Category"),
          const SizedBox(height: 8),
          _buildDropdown(
            value: category,
            items: ["Academic", "Technical", "Facilities"],
            icon: Icons.category_outlined,
            onChanged: (val) => setState(() => category = val!),
          ),
        ],
      ),
    );
  }

  Widget _buildPriorityCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionLabel("PRIORITY LEVEL"),
          const SizedBox(height: 16),
          Row(
            children: ["Low", "Medium", "High"].map((level) {
              final isSelected = priority == level;
              final Color levelColor = level == "High"
                  ? const Color(0xFFCF6E3E)
                  : level == "Medium"
                  ? const Color(0xFFCFB33E)
                  : const Color(0xFF3ECF7A);

              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => priority = level),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: EdgeInsets.only(right: level != "High" ? 10 : 0),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? levelColor.withOpacity(0.15)
                          : _surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected ? levelColor : _border,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          level == "High"
                              ? Icons.keyboard_double_arrow_up_rounded
                              : level == "Medium"
                              ? Icons.remove_rounded
                              : Icons.keyboard_double_arrow_down_rounded,
                          color: isSelected ? levelColor : _textTertiary,
                          size: 20,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          level,
                          style: TextStyle(
                            color: isSelected ? levelColor : _textTertiary,
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return GestureDetector(
      onTap: isLoading ? null : submitIssue,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: double.infinity,
        height: 58,
        decoration: BoxDecoration(
          gradient: isLoading
              ? const LinearGradient(
                  colors: [Color(0xFF2A6045), Color(0xFF1E4D38)],
                )
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF4ECF84), Color(0xFF27B876)],
                ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: isLoading
              ? []
              : [
                  BoxShadow(
                    color: _accent.withOpacity(0.35),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white54,
                    strokeWidth: 2.5,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.send_rounded,
                      color: Color(0xFF08200F),
                      size: 18,
                    ),
                    SizedBox(width: 10),
                    Text(
                      "Submit Issue",
                      style: TextStyle(
                        color: Color(0xFF08200F),
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildFooterNote() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: const [
        Icon(Icons.lock_outline_rounded, color: _textTertiary, size: 12),
        SizedBox(width: 6),
        Text(
          "Your report is submitted securely & anonymously",
          style: TextStyle(color: _textTertiary, fontSize: 12),
        ),
      ],
    );
  }

  Widget _sectionLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        color: _textTertiary,
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.5,
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        color: _textSecondary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(color: _textPrimary, fontSize: 14, height: 1.5),
      cursorColor: _accent,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: _textTertiary, fontSize: 14),
        prefixIcon: maxLines == 1
            ? Icon(icon, color: _textTertiary, size: 18)
            : null,
        prefixIconConstraints: const BoxConstraints(
          minWidth: 48,
          minHeight: 48,
        ),
        filled: true,
        fillColor: _surfaceElevated,
        contentPadding: EdgeInsets.symmetric(
          horizontal: maxLines > 1 ? 16 : 0,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _borderFocus, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required IconData icon,
    required Function(String?) onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      dropdownColor: _surfaceElevated,
      icon: const Icon(
        Icons.keyboard_arrow_down_rounded,
        color: _textSecondary,
        size: 20,
      ),
      style: const TextStyle(color: _textPrimary, fontSize: 14),
      items: items
          .map(
            (e) => DropdownMenuItem(
              value: e,
              child: Row(children: [const SizedBox(width: 4), Text(e)]),
            ),
          )
          .toList(),
      onChanged: onChanged,
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: _textTertiary, size: 18),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 48,
          minHeight: 48,
        ),
        filled: true,
        fillColor: _surfaceElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _borderFocus, width: 1.5),
        ),
      ),
    );
  }
}
