import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:path_provider/path_provider.dart';

class NotesScreen extends StatefulWidget {
  final List<Map<String, dynamic>> repeatedQuestions;
  const NotesScreen({super.key, required this.repeatedQuestions});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  static const Color _bg = Color(0xFF0C110E);
  static const Color _card = Color(0xFF172019);
  static const Color _accent = Color(0xFF4CAF7D);
  static const Color _accentSoft = Color(0xFF7DD9A4);
  static const Color _textPrimary = Color(0xFFE8F0E4);
  static const Color _textSecondary = Color(0xFF6B8C72);
  static const Color _border = Color(0xFF243328);
  static const Color _danger = Color(0xFFFF6450);
  static const Color _teal = Color(0xFF2DBEA0);

  final String _apiKey = "AIzaSyBfd7SWcpYpXX2rM5FyPLxPbDSV_mf1uJQ";

  Set<int> _selected = {};
  bool _isLoading = false;
  bool _isSaving = false;

  // Parsed list of {question, answer}
  List<Map<String, String>> _parsedNotes = [];

  // ── Generate ──────────────────────────────────────────────────────────────
  Future<void> _generateNotes() async {
    if (_selected.isEmpty) {
      _snack("Select at least one question", isError: true);
      return;
    }
    setState(() {
      _isLoading = true;
      _parsedNotes = [];
    });

    final questions = _selected
        .map((i) => "- ${widget.repeatedQuestions[i]['question']}")
        .join("\n");

    try {
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _apiKey);
      final prompt =
          """
You are a study notes generator. For each question below, return ONLY a plain-text block in this exact format:

Q: <question text>
-> <concise answer, 2-4 sentences, no bullet symbols, no asterisks, no markdown>

Repeat this Q / -> pattern for every question. Nothing else.

Questions:
$questions
""";
      final response = await model.generateContent([Content.text(prompt)]);
      final raw = response.text ?? "";
      _parsedNotes = _parseNotes(raw);
    } catch (e) {
      _snack("Error: $e", isError: true);
    }
    setState(() {
      _isLoading = false;
    });
  }

  // ── Parse "Q: ... -> ..." blocks ─────────────────────────────────────────
  List<Map<String, String>> _parseNotes(String raw) {
    final result = <Map<String, String>>[];
    // Split on lines starting with "Q:"
    final blocks = raw.split(RegExp(r'(?=Q:)', multiLine: true));
    for (final block in blocks) {
      final trimmed = block.trim();
      if (trimmed.isEmpty) continue;
      final qMatch = RegExp(r'^Q:\s*(.+)', multiLine: true).firstMatch(trimmed);
      final aMatch = RegExp(
        r'->\s*([\s\S]+)$',
        multiLine: true,
      ).firstMatch(trimmed);
      if (qMatch != null) {
        result.add({
          'q': qMatch.group(1)?.trim() ?? '',
          'a': aMatch?.group(1)?.trim() ?? '',
        });
      }
    }
    return result;
  }

  // ── Save as PDF ───────────────────────────────────────────────────────────
  Future<void> _savePdf() async {
    if (_parsedNotes.isEmpty) return;
    setState(() {
      _isSaving = true;
    });

    try {
      // ── Build PDF ──
      final pdf = PdfDocument();
      final page = pdf.pages.add();
      final graphics = page.graphics;
      final pageWidth = page.getClientSize().width;

      final titleFont = PdfStandardFont(
        PdfFontFamily.helvetica,
        20,
        style: PdfFontStyle.bold,
      );
      final qFont = PdfStandardFont(
        PdfFontFamily.helvetica,
        13,
        style: PdfFontStyle.bold,
      );
      final aFont = PdfStandardFont(PdfFontFamily.helvetica, 12);
      final labelFont = PdfStandardFont(
        PdfFontFamily.helvetica,
        10,
        style: PdfFontStyle.bold,
      );

      double y = 20;
      graphics.drawString(
        "Study Notes",
        titleFont,
        brush: PdfSolidBrush(PdfColor(76, 175, 125)),
        bounds: Rect.fromLTWH(0, y, pageWidth, 30),
      );
      y += 40;
      graphics.drawLine(
        PdfPen(PdfColor(36, 51, 40), width: 1),
        Offset(0, y),
        Offset(pageWidth, y),
      );
      y += 16;

      for (int i = 0; i < _parsedNotes.length; i++) {
        final note = _parsedNotes[i];
        if (y > pdf.pages[pdf.pages.count - 1].getClientSize().height - 100) {
          pdf.pages.add();
          y = 20;
        }
        final cp = pdf.pages[pdf.pages.count - 1];
        final g = cp.graphics;
        final w = cp.getClientSize().width;

        g.drawString(
          "Q${i + 1}",
          labelFont,
          brush: PdfSolidBrush(PdfColor(76, 175, 125)),
          bounds: Rect.fromLTWH(0, y, 30, 18),
        );
        final qRes = PdfTextElement(
          text: note['q']!,
          font: qFont,
          brush: PdfSolidBrush(PdfColor(50, 50, 50)),
        ).draw(page: cp, bounds: Rect.fromLTWH(34, y, w - 34, 200))!;
        y += qRes.bounds.height + 8;

        g.drawString(
          "->",
          labelFont,
          brush: PdfSolidBrush(PdfColor(45, 190, 160)),
          bounds: Rect.fromLTWH(0, y, 24, 18),
        );
        final aRes = PdfTextElement(
          text: note['a']!,
          font: aFont,
          brush: PdfSolidBrush(PdfColor(80, 80, 80)),
        ).draw(page: cp, bounds: Rect.fromLTWH(28, y, w - 28, 400))!;
        y += aRes.bounds.height + 20;

        g.drawLine(
          PdfPen(PdfColor(200, 200, 200), width: 0.5),
          Offset(0, y),
          Offset(w, y),
        );
        y += 14;
      }

      final bytes = await pdf.save();
      pdf.dispose();

      final fileName =
          'study_notes_${DateTime.now().millisecondsSinceEpoch}.pdf';
      File file;

      if (Platform.isAndroid) {
        final downloads = Directory('/storage/emulated/0/Download');
        file = File('${downloads.path}/$fileName');
      } else {
        final appDir = await getApplicationDocumentsDirectory();
        file = File('${appDir.path}/$fileName');
      }

      await file.writeAsBytes(bytes, flush: true);
      _snack('Saved to Downloads: $fileName');
    } catch (e) {
      _snack("Failed: $e", isError: true);
    }

    setState(() {
      _isSaving = false;
    });
  }

  void _snack(String msg, {bool isError = false}) {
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

  // ── UI ────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: true,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Center(
            child: Text(
              "←",
              style: TextStyle(fontSize: 22, color: _textSecondary),
            ),
          ),
        ),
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
              "Generate Notes",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: _textPrimary,
              ),
            ),
          ],
        ),
        actions: [
          if (_parsedNotes.isNotEmpty)
            _isSaving
                ? const Padding(
                    padding: EdgeInsets.only(right: 16),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _accentSoft,
                      ),
                    ),
                  )
                : GestureDetector(
                    onTap: _savePdf,
                    child: const Padding(
                      padding: EdgeInsets.only(right: 14),
                      child: Text("💾", style: TextStyle(fontSize: 22)),
                    ),
                  ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Question selector ──
              const Text(
                "Select Repeated Questions",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _textSecondary,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),
              ...widget.repeatedQuestions.asMap().entries.map((entry) {
                final i = entry.key;
                final q = entry.value;
                final sel = _selected.contains(i);
                return GestureDetector(
                  onTap: () => setState(
                    () => sel ? _selected.remove(i) : _selected.add(i),
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: sel ? _accent.withOpacity(0.1) : _card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: sel ? _accent.withOpacity(0.5) : _border,
                        width: sel ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: sel ? _accent : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: sel ? _accent : _textSecondary,
                              width: 1.5,
                            ),
                          ),
                          child: sel
                              ? const Center(
                                  child: Text(
                                    "✓",
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF0C110E),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            q['question'] as String,
                            style: TextStyle(
                              fontSize: 13,
                              color: sel ? _accentSoft : _textPrimary,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _accent.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            "×${q['freq']}",
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _accentSoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),

              // ── Notes output ──
              if (_parsedNotes.isNotEmpty) ...[
                const SizedBox(height: 28),
                Row(
                  children: const [
                    Text("📖", style: TextStyle(fontSize: 16)),
                    SizedBox(width: 8),
                    Text(
                      "Generated Notes",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _textSecondary,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ..._parsedNotes.asMap().entries.map(
                  (e) => _buildNoteCard(e.key, e.value),
                ),
              ],

              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: GestureDetector(
          onTap: _isLoading ? null : _generateNotes,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 56,
            decoration: BoxDecoration(
              color: _isLoading ? _border : _accent,
              borderRadius: BorderRadius.circular(16),
              boxShadow: _isLoading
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
              child: _isLoading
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
                          "Generating...",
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
                        Text("📝", style: TextStyle(fontSize: 18)),
                        SizedBox(width: 8),
                        Text(
                          "Generate Notes",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0C110E),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNoteCard(int index, Map<String, String> note) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _accent.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Question row ──
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: _accent.withOpacity(0.08),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _accent.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    "Q${index + 1}",
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: _accentSoft,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    note['q'] ?? '',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _textPrimary,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Answer row ──
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "→",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _teal,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    note['a'] ?? '',
                    style: const TextStyle(
                      fontSize: 13,
                      color: _textSecondary,
                      height: 1.65,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
