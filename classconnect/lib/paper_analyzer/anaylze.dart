import 'dart:convert';
import 'dart:io';
import 'package:classconnect/config/app_env.dart';
import 'package:classconnect/paper_analyzer/notes_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

const _purple = Color.fromARGB(255, 124, 92, 191);
const _darkPurple = Color.fromARGB(255, 113, 68, 192);
const _bg = Color(0xFFF4F8FB);

class AnalyzerScreen extends StatefulWidget {
  @override
  State<AnalyzerScreen> createState() => _AnalyzerScreenState();
}

class _AnalyzerScreenState extends State<AnalyzerScreen> with TickerProviderStateMixin {
  bool isLoading = false;
  final String apiKey = requiredEnv('GEMINI_API_KEY');
  List<File> selectedFiles = [];
  List<PlatformFile> selectedPlatformFiles = [];
  String result = "";
  List<Map<String, dynamic>> repeatedQuestions = [];
  List<String> predictions = [];
  List<String> strategyPoints = [];

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> pickPdfs() async {
    if (selectedFiles.length >= 3) { _showSnack("Maximum 3 PDFs already selected", isError: true); return; }
    FilePickerResult? picked = await FilePicker.platform.pickFiles(
      type: FileType.custom, allowedExtensions: ['pdf'], allowMultiple: true, withData: true,
    );
    if (picked != null) {
      final remaining = 3 - selectedFiles.length;
      final newFiles = picked.files.where((e) => e.path != null).map((e) => File(e.path!)).take(remaining).toList();
      final newPlatformFiles = picked.files.take(remaining).toList();
      setState(() {
        selectedFiles = [...selectedFiles, ...newFiles];
        selectedPlatformFiles = [...selectedPlatformFiles, ...newPlatformFiles];
      });
    }
  }

  Future<String> extractAllText() async {
    String combinedText = "";
    for (final pf in selectedPlatformFiles) {
      final bytes = pf.bytes ?? await File(pf.path!).readAsBytes();
      final doc = PdfDocument(inputBytes: bytes);
      combinedText += PdfTextExtractor(doc).extractText();
      doc.dispose();
    }
    return combinedText;
  }

  Future<void> analyze() async {
    if (selectedFiles.isEmpty) { _showSnack("Please upload at least one PDF", isError: true); return; }
    setState(() { isLoading = true; result = ""; repeatedQuestions = []; predictions = []; strategyPoints = []; });
    _fadeController.reset();
    try {
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: apiKey);
      final text = await extractAllText();
      final prompt = """Analyze the following exam question papers carefully.
Return ONLY a valid JSON object with exactly this structure (no markdown, no extra text, no asterisks, no stars):
{"repeated": [{"question": "Question text here", "frequency": 3}],"predictions": ["Predicted question one"],"strategy": ["Focus on Unit 3"]}
Rules: No markdown, questions must be clean plain sentences, repeated list sorted by frequency descending, max 12 words each, return ONLY the JSON.
Paper content:\n$text""";
      final response = await model.generateContent([Content.text(prompt)]);
      final raw = response.text ?? "";
      _parseStructuredResponse(raw);
      setState(() { result = raw; });
      _fadeController.forward();
    } catch (e) {
      setState(() { result = "Error: $e"; });
      _fadeController.forward();
    }
    setState(() { isLoading = false; });
  }

  void _parseStructuredResponse(String raw) {
    try {
      String cleaned = raw.replaceAll(RegExp(r'```json\s*'), '').replaceAll(RegExp(r'```\s*'), '').replaceAll(RegExp(r'[*]+'), '').trim();
      final json = Map<String, dynamic>.from(jsonDecode(cleaned));
      final rawRepeated = (json['repeated'] as List?) ?? [];
      final parsed = rawRepeated.map<Map<String, dynamic>>((e) => {'question': _clean(e['question']?.toString() ?? ''), 'freq': (e['frequency'] as num?)?.toInt() ?? 1}).toList();
      parsed.sort((a, b) => (b['freq'] as int).compareTo(a['freq'] as int));
      repeatedQuestions = parsed;
      predictions = ((json['predictions'] as List?) ?? []).map((e) => _clean(e.toString())).where((s) => s.isNotEmpty).toList();
      strategyPoints = ((json['strategy'] as List?) ?? []).map((e) => _clean(e.toString())).where((s) => s.isNotEmpty).toList();
    } catch (_) {}
  }

  String _clean(String s) => s.replaceAll(RegExp(r'[*#`]+'), '').replaceAll(RegExp(r'^\s*[-•]\s*'), '').trim();

  void _showSnack(String msg, {bool isError = false}) {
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
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
            decoration: const BoxDecoration(
              color: _purple,
              borderRadius: BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("AI Powered 🤖", style: TextStyle(color: Colors.white70, fontSize: 14)),
                    Text("Paper Analyzer", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
                const Spacer(),
                if (result.isNotEmpty) ...[
                  GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NotesScreen(repeatedQuestions: repeatedQuestions))),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
                      child: const Text("📝", style: TextStyle(fontSize: 20)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => setState(() { result = ""; selectedFiles = []; selectedPlatformFiles = []; _fadeController.reset(); }),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
                      child: const Text("🔄", style: TextStyle(fontSize: 20)),
                    ),
                  ),
                ],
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
                  // Step 1
                  _stepPill("01", "Upload your question papers"),
                  const SizedBox(height: 12),

                  // Upload zone
                  GestureDetector(
                    onTap: pickPdfs,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: selectedFiles.isEmpty ? Colors.black12 : _purple.withOpacity(0.4), width: 1.5),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 4))],
                      ),
                      child: Column(
                        children: [
                          Text(selectedFiles.isEmpty ? "📂" : "✅", style: const TextStyle(fontSize: 36)),
                          const SizedBox(height: 10),
                          Text(
                            selectedFiles.isEmpty ? "Tap to upload PDFs" : "${selectedFiles.length} / 3 file(s) selected",
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: selectedFiles.isEmpty ? Colors.black38 : _darkPurple),
                          ),
                          if (selectedFiles.isEmpty) ...[
                            const SizedBox(height: 4),
                            const Text("Max 3 PDFs  ·  Question papers only", style: TextStyle(fontSize: 12, color: Colors.black38)),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // File list
                  if (selectedFiles.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ...selectedFiles.asMap().entries.map((entry) {
                      final name = entry.value.path.split(Platform.pathSeparator).last;
                      return Container(
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4)]),
                        child: Row(
                          children: [
                            Container(width: 32, height: 32, decoration: BoxDecoration(color: _purple.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: const Center(child: Text("📄", style: TextStyle(fontSize: 14)))),
                            const SizedBox(width: 10),
                            Expanded(child: Text(name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: Colors.black87))),
                            GestureDetector(
                              onTap: () => setState(() { selectedFiles.removeAt(entry.key); selectedPlatformFiles.removeAt(entry.key); }),
                              child: Container(width: 26, height: 26, decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(6)), child: const Center(child: Text("✕", style: TextStyle(fontSize: 13, color: Colors.black54)))),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],

                  const SizedBox(height: 24),

                  // Step 2
                  _stepPill("02", "Run AI analysis"),
                  const SizedBox(height: 12),

                  // Analyze button
                  GestureDetector(
                    onTap: isLoading ? null : analyze,
                    child: Container(
                      width: double.infinity,
                      height: 56,
                      decoration: BoxDecoration(
                        color: isLoading ? Colors.black12 : _purple,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: isLoading ? [] : [BoxShadow(color: _purple.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 6))],
                      ),
                      child: Center(
                        child: isLoading
                            ? Row(mainAxisSize: MainAxisSize.min, children: const [SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white54)), SizedBox(width: 12), Text("Analyzing...", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black38))])
                            : const Row(mainAxisSize: MainAxisSize.min, children: [Text("⚡", style: TextStyle(fontSize: 18)), SizedBox(width: 8), Text("Analyze Papers", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white))]),
                      ),
                    ),
                  ),

                  // Results
                  if (result.isNotEmpty || repeatedQuestions.isNotEmpty)
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 28),
                          const Row(children: [Text("📊", style: TextStyle(fontSize: 18)), SizedBox(width: 8), Text("Analysis Results", style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.black87))]),
                          const SizedBox(height: 14),
                          if (repeatedQuestions.isNotEmpty) _resultCard("🔁", "Repeated Questions", _purple, [
                            const Padding(padding: EdgeInsets.only(bottom: 8), child: Row(children: [Expanded(child: Text("QUESTION", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.black38, letterSpacing: 0.8))), Text("FREQ", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.black38, letterSpacing: 0.8))])),
                            Divider(height: 1, color: Colors.black12),
                            const SizedBox(height: 10),
                            ...repeatedQuestions.asMap().entries.map((entry) {
                              final i = entry.key; final q = entry.value; final freq = q['freq'] as int;
                              return Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Container(width: 22, height: 22, margin: const EdgeInsets.only(right: 10, top: 1), decoration: BoxDecoration(color: i == 0 ? _purple.withOpacity(0.15) : Colors.black12, borderRadius: BorderRadius.circular(6)), child: Center(child: Text("${i+1}", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: i == 0 ? _darkPurple : Colors.black45)))),
                                Expanded(child: Text(q['question'] as String, style: const TextStyle(fontSize: 13, color: Colors.black87, height: 1.5))),
                                const SizedBox(width: 10),
                                Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: _purple.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Text("×$freq", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _darkPurple))),
                              ]));
                            }),
                          ]),
                          if (predictions.isNotEmpty) _resultCard("🔮", "Predictions", Colors.orange, [
                            ...predictions.map((p) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(width: 6, height: 6, margin: const EdgeInsets.only(top: 5, right: 10), decoration: const BoxDecoration(color: Colors.orange, shape: BoxShape.circle)), Expanded(child: Text(p, style: const TextStyle(fontSize: 13, color: Colors.black87, height: 1.5)))]))),
                          ]),
                          if (strategyPoints.isNotEmpty) _resultCard("🎯", "Passing Strategy", Colors.teal, [
                            ...strategyPoints.asMap().entries.map((entry) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Container(width: 20, height: 20, margin: const EdgeInsets.only(right: 10, top: 1), decoration: BoxDecoration(color: Colors.teal.withOpacity(0.12), borderRadius: BorderRadius.circular(5)), child: Center(child: Text("${entry.key+1}", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.teal)))),
                              Expanded(child: Text(entry.value, style: const TextStyle(fontSize: 13, color: Colors.black87, height: 1.5))),
                            ]))),
                          ]),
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

  Widget _stepPill(String step, String label) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: _purple.withOpacity(0.12), borderRadius: BorderRadius.circular(20), border: Border.all(color: _purple.withOpacity(0.25))),
          child: Text("STEP $step", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _darkPurple, letterSpacing: 1.2)),
        ),
        const SizedBox(width: 10),
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.black54)),
      ],
    );
  }

  Widget _resultCard(String emoji, String title, Color accent, List<Widget> children) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withOpacity(0.2)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(width: 36, height: 36, decoration: BoxDecoration(color: accent.withOpacity(0.12), borderRadius: BorderRadius.circular(10)), child: Center(child: Text(emoji, style: const TextStyle(fontSize: 17)))),
            const SizedBox(width: 10),
            Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: accent)),
          ]),
          const SizedBox(height: 14),
          Divider(height: 1, color: Colors.black12),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}
