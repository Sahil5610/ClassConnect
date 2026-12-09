import 'dart:io';
import 'package:classconnect/config/app_env.dart';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:path_provider/path_provider.dart';

const _purple = Color.fromARGB(255, 124, 92, 191);
const _darkPurple = Color.fromARGB(255, 113, 68, 192);
const _bg = Color(0xFFF4F8FB);

class NotesScreen extends StatefulWidget {
  final List<Map<String, dynamic>> repeatedQuestions;
  const NotesScreen({super.key, required this.repeatedQuestions});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final String _apiKey = requiredEnv('GEMINI_API_KEY');
  Set<int> _selected = {};
  bool _isLoading = false;
  bool _isSaving = false;
  List<Map<String, String>> _parsedNotes = [];

  Future<void> _generateNotes() async {
    if (_selected.isEmpty) { _snack("Select at least one question", isError: true); return; }
    setState(() { _isLoading = true; _parsedNotes = []; });
    final questions = _selected.map((i) => "- ${widget.repeatedQuestions[i]['question']}").join("\n");
    try {
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _apiKey);
      final prompt = """You are a study notes generator. For each question below, return ONLY a plain-text block in this exact format:
Q: <question text>
-> <concise answer, 2-4 sentences, no bullet symbols, no asterisks, no markdown>
Repeat this Q / -> pattern for every question. Nothing else.
Questions:\n$questions""";
      final response = await model.generateContent([Content.text(prompt)]);
      _parsedNotes = _parseNotes(response.text ?? "");
    } catch (e) {
      _snack("Error: $e", isError: true);
    }
    setState(() { _isLoading = false; });
  }

  List<Map<String, String>> _parseNotes(String raw) {
    final result = <Map<String, String>>[];
    final blocks = raw.split(RegExp(r'(?=Q:)', multiLine: true));
    for (final block in blocks) {
      final trimmed = block.trim();
      if (trimmed.isEmpty) continue;
      final qMatch = RegExp(r'^Q:\s*(.+)', multiLine: true).firstMatch(trimmed);
      final aMatch = RegExp(r'->\s*([\s\S]+)$', multiLine: true).firstMatch(trimmed);
      if (qMatch != null) result.add({'q': qMatch.group(1)?.trim() ?? '', 'a': aMatch?.group(1)?.trim() ?? ''});
    }
    return result;
  }

  Future<void> _savePdf() async {
    if (_parsedNotes.isEmpty) return;
    setState(() { _isSaving = true; });
    try {
      final pdf = PdfDocument();
      final page = pdf.pages.add();
      final g = page.graphics;
      final w = page.getClientSize().width;
      final titleFont = PdfStandardFont(PdfFontFamily.helvetica, 20, style: PdfFontStyle.bold);
      final qFont = PdfStandardFont(PdfFontFamily.helvetica, 13, style: PdfFontStyle.bold);
      final aFont = PdfStandardFont(PdfFontFamily.helvetica, 12);
      final labelFont = PdfStandardFont(PdfFontFamily.helvetica, 10, style: PdfFontStyle.bold);
      double y = 20;
      g.drawString("Study Notes", titleFont, brush: PdfSolidBrush(PdfColor(124, 92, 191)), bounds: Rect.fromLTWH(0, y, w, 30));
      y += 40;
      g.drawLine(PdfPen(PdfColor(200, 200, 200), width: 1), Offset(0, y), Offset(w, y));
      y += 16;
      for (int i = 0; i < _parsedNotes.length; i++) {
        final note = _parsedNotes[i];
        if (y > pdf.pages[pdf.pages.count - 1].getClientSize().height - 100) { pdf.pages.add(); y = 20; }
        final cp = pdf.pages[pdf.pages.count - 1];
        final cg = cp.graphics;
        final cw = cp.getClientSize().width;
        cg.drawString("Q${i+1}", labelFont, brush: PdfSolidBrush(PdfColor(124, 92, 191)), bounds: Rect.fromLTWH(0, y, 30, 18));
        final qRes = PdfTextElement(text: note['q']!, font: qFont, brush: PdfSolidBrush(PdfColor(50, 50, 50))).draw(page: cp, bounds: Rect.fromLTWH(34, y, cw - 34, 200))!;
        y += qRes.bounds.height + 8;
        cg.drawString("->", labelFont, brush: PdfSolidBrush(PdfColor(113, 68, 192)), bounds: Rect.fromLTWH(0, y, 24, 18));
        final aRes = PdfTextElement(text: note['a']!, font: aFont, brush: PdfSolidBrush(PdfColor(80, 80, 80))).draw(page: cp, bounds: Rect.fromLTWH(28, y, cw - 28, 400))!;
        y += aRes.bounds.height + 20;
        cg.drawLine(PdfPen(PdfColor(220, 220, 220), width: 0.5), Offset(0, y), Offset(cw, y));
        y += 14;
      }
      final bytes = await pdf.save();
      pdf.dispose();
      final fileName = 'study_notes_${DateTime.now().millisecondsSinceEpoch}.pdf';
      File file;
      if (Platform.isAndroid) {
        file = File('/storage/emulated/0/Download/$fileName');
      } else {
        final appDir = await getApplicationDocumentsDirectory();
        file = File('${appDir.path}/$fileName');
      }
      await file.writeAsBytes(bytes, flush: true);
      _snack('Saved to Downloads: $fileName');
    } catch (e) {
      _snack("Failed: $e", isError: true);
    }
    setState(() { _isSaving = false; });
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: isError ? Colors.red : _purple,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
            decoration: const BoxDecoration(
              color: _purple,
              borderRadius: BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
            ),
            child: Row(
              children: [
                IconButton(icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20), onPressed: () => Navigator.pop(context)),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("AI Powered 🤖", style: TextStyle(color: Colors.white70, fontSize: 14)),
                    Text("Generate Notes", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
                const Spacer(),
                if (_parsedNotes.isNotEmpty)
                  _isSaving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white54))
                      : GestureDetector(
                          onTap: _savePdf,
                          child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(10)), child: const Text("💾", style: TextStyle(fontSize: 20))),
                        ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Select Repeated Questions", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.black54, letterSpacing: 0.8)),
                  const SizedBox(height: 10),
                  ...widget.repeatedQuestions.asMap().entries.map((entry) {
                    final i = entry.key; final q = entry.value; final sel = _selected.contains(i);
                    return GestureDetector(
                      onTap: () => setState(() => sel ? _selected.remove(i) : _selected.add(i)),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: sel ? _purple.withOpacity(0.08) : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: sel ? _purple.withOpacity(0.5) : Colors.black12, width: sel ? 1.5 : 1),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4)],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 22, height: 22,
                              decoration: BoxDecoration(color: sel ? _purple : Colors.transparent, borderRadius: BorderRadius.circular(6), border: Border.all(color: sel ? _purple : Colors.black26, width: 1.5)),
                              child: sel ? const Center(child: Text("✓", style: TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.bold))) : null,
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Text(q['question'] as String, style: TextStyle(fontSize: 13, color: sel ? _darkPurple : Colors.black87, height: 1.4))),
                            const SizedBox(width: 8),
                            Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3), decoration: BoxDecoration(color: _purple.withOpacity(0.1), borderRadius: BorderRadius.circular(6)), child: Text("×${q['freq']}", style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _darkPurple))),
                          ],
                        ),
                      ),
                    );
                  }),

                  if (_parsedNotes.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    const Row(children: [Text("📖", style: TextStyle(fontSize: 16)), SizedBox(width: 8), Text("Generated Notes", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.black54, letterSpacing: 0.8))]),
                    const SizedBox(height: 12),
                    ..._parsedNotes.asMap().entries.map((e) => _buildNoteCard(e.key, e.value)),
                  ],
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: GestureDetector(
          onTap: _isLoading ? null : _generateNotes,
          child: Container(
            height: 56,
            decoration: BoxDecoration(
              color: _isLoading ? Colors.black12 : _purple,
              borderRadius: BorderRadius.circular(16),
              boxShadow: _isLoading ? [] : [BoxShadow(color: _purple.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 6))],
            ),
            child: Center(
              child: _isLoading
                  ? const Row(mainAxisSize: MainAxisSize.min, children: [SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white54)), SizedBox(width: 12), Text("Generating...", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black38))])
                  : const Row(mainAxisSize: MainAxisSize.min, children: [Text("📝", style: TextStyle(fontSize: 18)), SizedBox(width: 8), Text("Generate Notes", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white))]),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _purple.withOpacity(0.15)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(color: _purple.withOpacity(0.07), borderRadius: const BorderRadius.vertical(top: Radius.circular(16))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: _purple.withOpacity(0.15), borderRadius: BorderRadius.circular(6)), child: Text("Q${index+1}", style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _darkPurple))),
              const SizedBox(width: 10),
              Expanded(child: Text(note['q'] ?? '', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87, height: 1.5))),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text("→", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _purple)),
              const SizedBox(width: 10),
              Expanded(child: Text(note['a'] ?? '', style: const TextStyle(fontSize: 13, color: Colors.black54, height: 1.65))),
            ]),
          ),
        ],
      ),
    );
  }
}
