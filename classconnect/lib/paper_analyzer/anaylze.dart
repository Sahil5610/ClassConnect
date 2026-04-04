import 'dart:convert';
import 'dart:io';
import 'package:classconnect/paper_analyzer/notes_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

class AnalyzerScreen extends StatefulWidget {
  @override
  State<AnalyzerScreen> createState() => _AnalyzerScreenState();
}

class _AnalyzerScreenState extends State<AnalyzerScreen>
    with TickerProviderStateMixin {
  bool isLoading = false;

  final String apiKey = "AIzaSyBfd7SWcpYpXX2rM5FyPLxPbDSV_mf1uJQ";

  List<File> selectedFiles = [];
  List<PlatformFile> selectedPlatformFiles = [];
  String result = "";

  // Structured parsed data
  List<Map<String, dynamic>> repeatedQuestions = []; // {question, freq}
  List<String> predictions = [];
  List<String> strategyPoints = [];

  late AnimationController _pulseController;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // ─── Forest Green & Sage Palette ─────────────────────────────────────────
  static const Color _bg = Color(0xFF0C110E);
  static const Color _surface = Color(0xFF111A13);
  static const Color _card = Color(0xFF172019);
  static const Color _accent = Color(0xFF4CAF7D);
  static const Color _accentSoft = Color(0xFF7DD9A4);
  static const Color _sage = Color(0xFFA3D1A1);
  static const Color _teal = Color(0xFF2DBEA0);
  static const Color _danger = Color(0xFFFF6450);
  static const Color _textPrimary = Color(0xFFE8F0E4);
  static const Color _textSecondary = Color(0xFF6B8C72);
  static const Color _border = Color(0xFF243328);

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> pickPdfs() async {
    if (selectedFiles.length >= 3) {
      _showSnack("Maximum 3 PDFs already selected", isError: true);
      return;
    }

    FilePickerResult? picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      allowMultiple: true,
      withData: true, // load bytes directly — avoids file path permission issues
    );

    if (picked != null) {
      final remaining = 3 - selectedFiles.length;
      final newFiles = picked.files
          .where((e) => e.path != null)
          .map((e) => File(e.path!))
          .take(remaining)
          .toList();
      final newPlatformFiles = picked.files.take(remaining).toList();
      setState(() {
        selectedFiles = [...selectedFiles, ...newFiles];
        selectedPlatformFiles = [...selectedPlatformFiles, ...newPlatformFiles];
      });
      if (picked.files.length > remaining) {
        _showSnack("Only $remaining more PDF(s) added (max 3)", isError: false);
      }
    }
  }

  Future<String> extractAllText() async {
    String combinedText = "";
    for (final pf in selectedPlatformFiles) {
      final bytes = pf.bytes ?? await File(pf.path!).readAsBytes();
      final PdfDocument document = PdfDocument(inputBytes: bytes);
      combinedText += PdfTextExtractor(document).extractText();
      document.dispose();
    }
    return combinedText;
  }

  Future<void> analyze() async {
    if (selectedFiles.isEmpty) {
      _showSnack("Please upload at least one PDF", isError: true);
      return;
    }

    setState(() {
      isLoading = true;
      result = "";
      repeatedQuestions = [];
      predictions = [];
      strategyPoints = [];
    });
    _fadeController.reset();

    try {
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: apiKey);
      final text = await extractAllText();

      final prompt =
          """
Analyze the following exam question papers carefully.

Return ONLY a valid JSON object with exactly this structure (no markdown, no extra text, no asterisks, no stars):

{
  "repeated": [
    {"question": "Question text here", "frequency": 3},
    {"question": "Another question", "frequency": 2}
  ],
  "predictions": [
    "Predicted question one",
    "Predicted question two"
  ],
  "strategy": [
    "Focus on Unit 3: Data Structures",
    "Revise last 3 years of repeated topics",
    "Skip Unit 6 — historically low weight"
  ]
}

Rules:
- No markdown formatting, no asterisks, no bullet symbols in text
- Questions must be clean plain sentences
- repeated list must be sorted by frequency descending
- Keep each item concise (max 12 words)
- Return ONLY the JSON, nothing else

Paper content:
$text
""";

      final response = await model.generateContent([Content.text(prompt)]);
      final raw = response.text ?? "";
      _parseStructuredResponse(raw);
      setState(() {
        result = raw;
      });
      _fadeController.forward();
    } catch (e) {
      setState(() {
        result = "Error: $e";
      });
      _fadeController.forward();
    }

    setState(() {
      isLoading = false;
    });
  }

  void _parseStructuredResponse(String raw) {
    try {
      // Strip possible markdown code fences
      String cleaned = raw
          .replaceAll(RegExp(r'```json\s*'), '')
          .replaceAll(RegExp(r'```\s*'), '')
          .replaceAll(RegExp(r'[*]+'), '') // remove all asterisks/stars
          .trim();

      final Map<String, dynamic> json = Map<String, dynamic>.from(
        _jsonDecode(cleaned),
      );

      // Repeated questions — already sorted by AI, but sort again client-side
      final rawRepeated = (json['repeated'] as List?) ?? [];
      final parsed = rawRepeated.map<Map<String, dynamic>>((e) {
        return {
          'question': _clean(e['question']?.toString() ?? ''),
          'freq': (e['frequency'] as num?)?.toInt() ?? 1,
        };
      }).toList();
      parsed.sort((a, b) => (b['freq'] as int).compareTo(a['freq'] as int));
      repeatedQuestions = parsed;

      // Predictions
      predictions = ((json['predictions'] as List?) ?? [])
          .map((e) => _clean(e.toString()))
          .where((s) => s.isNotEmpty)
          .toList();

      // Strategy
      strategyPoints = ((json['strategy'] as List?) ?? [])
          .map((e) => _clean(e.toString()))
          .where((s) => s.isNotEmpty)
          .toList();
    } catch (_) {
      // Fallback — leave lists empty, raw result shown
    }
  }

  String _clean(String s) => s
      .replaceAll(RegExp(r'[*#`]+'), '')
      .replaceAll(RegExp(r'^\s*[-•]\s*'), '')
      .trim();

  // Minimal JSON decoder using dart:convert
  dynamic _jsonDecode(String s) => jsonDecode(s);

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: _textPrimary)),
        backgroundColor: isError ? _danger : _accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        const SizedBox(height: 8),
        AnimatedBuilder(
          animation: _pulseController,
          builder: (_, __) {
            final glow = 0.4 + 0.6 * _pulseController.value;
            return Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _accent.withOpacity(0.12),
                boxShadow: [
                  BoxShadow(
                    color: _accent.withOpacity(glow * 0.4),
                    blurRadius: 36,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: const Text("🌿", style: TextStyle(fontSize: 36)),
            );
          },
        ),
        const SizedBox(height: 16),
        const Text(
          "Smart Paper\nAnalyzer",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
            height: 1.15,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          "Upload past papers · Get predictions · Ace the exam",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: _textSecondary,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 28),
      ],
    );
  }

  Widget _buildUploadZone() {
    return GestureDetector(
      onTap: pickPdfs,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
        decoration: BoxDecoration(
          color: selectedFiles.isEmpty ? _surface : _accent.withOpacity(0.07),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selectedFiles.isEmpty ? _border : _accent.withOpacity(0.4),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Text(
              selectedFiles.isEmpty ? "📂" : "✅",
              style: const TextStyle(fontSize: 36),
            ),
            const SizedBox(height: 10),
            Text(
              selectedFiles.isEmpty
                  ? "Tap to upload PDFs"
                  : "${selectedFiles.length} / 3 file(s) selected",
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: selectedFiles.isEmpty ? _textSecondary : _accentSoft,
              ),
            ),
            if (selectedFiles.isEmpty) ...[
              const SizedBox(height: 4),
              const Text(
                "Max 3 PDFs  ·  Question papers only",
                style: TextStyle(fontSize: 12, color: _textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFileList() {
    if (selectedFiles.isEmpty) return const SizedBox.shrink();
    return Column(
      children: selectedFiles.asMap().entries.map((entry) {
        final name = entry.value.path.split(Platform.pathSeparator).last;
        return Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _border),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _danger.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text("📄", style: TextStyle(fontSize: 14)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: _textPrimary),
                ),
              ),
              GestureDetector(
                onTap: () => setState(() {
                  selectedFiles.removeAt(entry.key);
                  selectedPlatformFiles.removeAt(entry.key);
                }),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: _border,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Center(
                    child: Text(
                      "✕",
                      style: TextStyle(fontSize: 13, color: _textSecondary),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAnalyzeButton() {
    return GestureDetector(
      onTap: isLoading ? null : analyze,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          color: isLoading ? _border : _accent,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isLoading
              ? []
              : [
                  BoxShadow(
                    color: _accent.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
        ),
        child: Center(
          child: isLoading
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _accentSoft,
                      ),
                    ),
                    SizedBox(width: 12),
                    Text(
                      "Analyzing...",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: _textSecondary,
                      ),
                    ),
                  ],
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    const Text("⚡", style: TextStyle(fontSize: 18)),
                    SizedBox(width: 8),
                    Text(
                      "Analyze Papers",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0C110E),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildResultSection() {
    final hasData =
        repeatedQuestions.isNotEmpty ||
        predictions.isNotEmpty ||
        strategyPoints.isNotEmpty;
    if (result.isEmpty && !hasData) return const SizedBox.shrink();

    return FadeTransition(
      opacity: _fadeAnimation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 28),
          Row(
            children: const [
              Text("📊", style: TextStyle(fontSize: 18)),
              SizedBox(width: 8),
              Text(
                "Analysis Results",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── Repeated Questions card ──
          if (repeatedQuestions.isNotEmpty)
            _buildCardShell("🔁", "Repeated Questions", _accent, [
              // Header row
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        "Question",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _textSecondary,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    Text(
                      "FREQ",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _textSecondary,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                height: 1,
                color: _border,
                margin: const EdgeInsets.only(bottom: 10),
              ),
              // Rows
              ...repeatedQuestions.asMap().entries.map((entry) {
                final i = entry.key;
                final q = entry.value;
                final freq = q['freq'] as int;
                final isTop = i == 0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Rank number
                      Container(
                        width: 22,
                        height: 22,
                        margin: const EdgeInsets.only(right: 10, top: 1),
                        decoration: BoxDecoration(
                          color: isTop ? _accent.withOpacity(0.2) : _border,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Center(
                          child: Text(
                            "${i + 1}",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isTop ? _accentSoft : _textSecondary,
                            ),
                          ),
                        ),
                      ),
                      // Question text
                      Expanded(
                        child: Text(
                          q['question'] as String,
                          style: const TextStyle(
                            fontSize: 13,
                            color: _textPrimary,
                            height: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Frequency badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _accent.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _accent.withOpacity(0.25),
                            width: 0.5,
                          ),
                        ),
                        child: Text(
                          "×$freq",
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _accentSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ]),

          // ── Predictions card ──
          if (predictions.isNotEmpty)
            _buildCardShell("🔮", "Predictions", _sage, [
              ...predictions.asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.only(top: 5, right: 10),
                        decoration: BoxDecoration(
                          color: _sage,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          entry.value,
                          style: const TextStyle(
                            fontSize: 13,
                            color: _textPrimary,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ]),

          // ── Strategy card ──
          if (strategyPoints.isNotEmpty)
            _buildCardShell("🎯", "Passing Strategy", _teal, [
              ...strategyPoints.asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        margin: const EdgeInsets.only(right: 10, top: 1),
                        decoration: BoxDecoration(
                          color: _teal.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Center(
                          child: Text(
                            "${entry.key + 1}",
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: _teal,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          entry.value,
                          style: const TextStyle(
                            fontSize: 13,
                            color: _textPrimary,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ]),

          // Fallback raw result
          if (!repeatedQuestions.isNotEmpty &&
              !predictions.isNotEmpty &&
              !strategyPoints.isNotEmpty &&
              result.isNotEmpty)
            _buildCardShell("📄", "Result", _accent, [
              Text(
                _clean(result),
                style: const TextStyle(
                  fontSize: 13,
                  color: _textSecondary,
                  height: 1.7,
                ),
              ),
            ]),
        ],
      ),
    );
  }

  Widget _buildCardShell(
    String emoji,
    String title,
    Color accent,
    List<Widget> children,
  ) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card header
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(emoji, style: const TextStyle(fontSize: 17)),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(height: 1, color: _border),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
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
              "PaperAI",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: _textPrimary,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        actions: [
          if (result.isNotEmpty) ...[
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      NotesScreen(repeatedQuestions: repeatedQuestions),
                ),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: const Text("📝", style: TextStyle(fontSize: 22)),
              ),
            ),
            GestureDetector(
              onTap: () => setState(() {
                result = "";
                selectedFiles = [];
                selectedPlatformFiles = [];
                _fadeController.reset();
              }),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: const Text("🔄", style: TextStyle(fontSize: 20)),
              ),
            ),
            const SizedBox(width: 4),
          ],
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              _StepPill(
                step: "01",
                label: "Upload your question papers",
                accent: _accent,
              ),
              const SizedBox(height: 12),
              _buildUploadZone(),
              _buildFileList(),
              const SizedBox(height: 24),
              _StepPill(step: "02", label: "Run AI analysis", accent: _sage),
              const SizedBox(height: 12),
              _buildAnalyzeButton(),
              _buildResultSection(),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepPill extends StatelessWidget {
  final String step;
  final String label;
  final Color accent;

  const _StepPill({
    required this.step,
    required this.label,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: accent.withOpacity(0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.withOpacity(0.25)),
          ),
          child: Text(
            "STEP $step",
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: accent,
              letterSpacing: 1.2,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: Color(0xFF6B8C72)),
        ),
      ],
    );
  }
}
