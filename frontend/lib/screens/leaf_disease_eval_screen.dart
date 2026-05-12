import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../theme/app_theme.dart';

class LeafDiseaseEvalScreen extends StatefulWidget {
  const LeafDiseaseEvalScreen({super.key});
  @override
  State<LeafDiseaseEvalScreen> createState() => _LeafDiseaseEvalScreenState();
}

class _LeafDiseaseEvalScreenState extends State<LeafDiseaseEvalScreen> {
  static const String _base = 'http://10.0.2.2:8000';
  final _ctrl = TextEditingController();
  bool _loading = false;
  String _response = '';
  Map<String, dynamic> _scores = {};
  final List<Map<String, dynamic>> _history = [];

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _evaluate() async {
    final q = _ctrl.text.trim();
    if (q.isEmpty) return;
    setState(() { _loading = true; _response = ''; _scores = {}; });
    try {
      final chatRes = await http.post(
        Uri.parse('$_base/leaf/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'messages': [{'role': 'user', 'content': q}]}),
      ).timeout(const Duration(seconds: 60));
      final reply = chatRes.statusCode == 200
          ? (jsonDecode(chatRes.body) as Map)['reply'] as String
          : 'Error ${chatRes.statusCode}';

      final evalRes = await http.post(
        Uri.parse('$_base/leaf/evaluate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'question': q, 'response': reply}),
      ).timeout(const Duration(seconds: 60));
      final scores = evalRes.statusCode == 200
          ? jsonDecode(evalRes.body) as Map<String, dynamic>
          : <String, dynamic>{};

      setState(() {
        _response = reply;
        _scores = scores;
        if (scores.isNotEmpty) {
          _history.insert(0, {
            'q': q.length > 40 ? '${q.substring(0, 40)}...' : q,
            'e': scores['exactitude'] ?? 0,
            'c': scores['completude'] ?? 0,
            'cl': scores['clarte'] ?? 0,
            'l': scores['langue'] ?? 0,
            'o': scores['originalite'] ?? 0,
            'm': scores['score_moyen'] ?? 0.0,
          });
        }
      });
    } catch (e) {
      setState(() => _response = 'Error: $e');
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArdhiColors.surface,
      appBar: AppBar(title: const Text('LLM Evaluation'), leading: const BackButton()),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF0a4a2f), Color(0xFF1a7a4a)]),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('⭐ LLM-as-a-Judge', style: GoogleFonts.dmSerifDisplay(fontSize: 22, color: Colors.white)),
              const SizedBox(height: 6),
              Text('Automatic chatbot evaluation on 5 criteria by llama-3.3-70b',
                  style: GoogleFonts.dmSans(fontSize: 12, color: Colors.white70, height: 1.4)),
            ]),
          ),
          const SizedBox(height: 20),
          Container(
            decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray200)),
            child: TextField(
              controller: _ctrl, maxLines: 3,
              style: GoogleFonts.dmSans(fontSize: 13),
              decoration: const InputDecoration(hintText: 'Ex: My tomato leaves have brown spots...', border: InputBorder.none, contentPadding: EdgeInsets.all(14)),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity, height: 48,
            child: ElevatedButton(
              onPressed: _loading ? null : _evaluate,
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1a7a4a), foregroundColor: Colors.white, disabledBackgroundColor: ArdhiColors.gray200, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: _loading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : Text('Evaluate Response', style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600)),
            ),
          ),
          if (_response.isNotEmpty) ...[
            const SizedBox(height: 16),
            _card('📄 Chatbot Response', Text(_response, style: GoogleFonts.dmSans(fontSize: 13, color: ArdhiColors.gray800, height: 1.5))),
          ],
          if (_scores.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildScores(),
          ],
          if (_history.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildHistory(),
          ],
        ]),
      ),
    );
  }

  Widget _card(String title, Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray100)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: ArdhiColors.gray900)),
        const SizedBox(height: 8),
        child,
      ]),
    );
  }

  Widget _buildScores() {
    final criteria = [('exactitude','⚡ Accuracy'),('completude','📋 Completeness'),('clarte','💡 Clarity'),('langue','🌍 Language'),('originalite','✨ Originality')];
    final avg = (_scores['score_moyen'] as num?)?.toDouble() ?? 0.0;
    final note = (_scores['remarques'] as String?) ?? '';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray100)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('📊 Judge Scores', style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: ArdhiColors.gray900)),
        const SizedBox(height: 12),
        ...criteria.map((c) {
          final score = (_scores[c.$1] as num?)?.toDouble() ?? 0.0;
          return Padding(padding: const EdgeInsets.only(bottom: 10), child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(c.$2, style: GoogleFonts.dmSans(fontSize: 12, color: ArdhiColors.gray700)),
              Text('${score.toInt()}/5', style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF1a7a4a))),
            ]),
            const SizedBox(height: 4),
            ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: score/5, minHeight: 8, backgroundColor: ArdhiColors.gray100, valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF1a7a4a)))),
          ]));
        }),
        const SizedBox(height: 8),
        Container(width: double.infinity, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFf0faf4), borderRadius: BorderRadius.circular(8)),
          child: Column(children: [
            Text('${avg.toStringAsFixed(1)}/5', style: GoogleFonts.dmSerifDisplay(fontSize: 28, color: const Color(0xFF1a7a4a))),
            Text('Average score', style: GoogleFonts.dmSans(fontSize: 12, color: ArdhiColors.gray600)),
          ]),
        ),
        if (note.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: ArdhiColors.amber50, borderRadius: BorderRadius.circular(8), border: const Border(left: BorderSide(color: ArdhiColors.amber400, width: 3))),
            child: Text('💬 $note', style: GoogleFonts.dmSans(fontSize: 12, color: ArdhiColors.amber600, height: 1.4)),
          ),
        ],
      ]),
    );
  }

  Widget _buildHistory() {
    return _card('📊 Evaluation History', Column(children: _history.map((h) => Container(
      margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: ArdhiColors.surface, borderRadius: BorderRadius.circular(8)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(h['q'] as String, style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w600, color: ArdhiColors.gray800)),
        const SizedBox(height: 6),
        Row(children: [
          _chip('Acc', h['e']), _chip('Cmp', h['c']), _chip('Clr', h['cl']), _chip('Lng', h['l']), _chip('Ori', h['o']),
          const Spacer(),
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: const Color(0xFF1a7a4a), borderRadius: BorderRadius.circular(10)),
            child: Text('${(h['m'] as num).toStringAsFixed(1)}/5', style: GoogleFonts.dmSans(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ]),
      ]),
    )).toList()));
  }

  Widget _chip(String l, dynamic s) => Container(
    margin: const EdgeInsets.only(right: 4), padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
    decoration: BoxDecoration(color: ArdhiColors.gray100, borderRadius: BorderRadius.circular(5)),
    child: Text('$l:$s', style: GoogleFonts.dmSans(fontSize: 9, color: ArdhiColors.gray700)),
  );
}
