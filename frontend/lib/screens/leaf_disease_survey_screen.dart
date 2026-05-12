import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

class LeafDiseaseSurveyScreen extends StatefulWidget {
  const LeafDiseaseSurveyScreen({super.key});
  @override
  State<LeafDiseaseSurveyScreen> createState() => _LeafDiseaseSurveyScreenState();
}

class _LeafDiseaseSurveyScreenState extends State<LeafDiseaseSurveyScreen> {
  double _satisfaction = 3;
  double _utility = 3;
  String _language = 'English';
  final _commentCtrl = TextEditingController();
  String _result = '';
  int _total = 0;
  final List<double> _satisfactionScores = [];
  final List<double> _utilityScores = [];

  @override
  void dispose() { _commentCtrl.dispose(); super.dispose(); }

  void _submit() {
    _total++;
    _satisfactionScores.add(_satisfaction);
    _utilityScores.add(_utility);
    final avgSat = _satisfactionScores.reduce((a, b) => a + b) / _satisfactionScores.length;
    final avgUtil = _utilityScores.reduce((a, b) => a + b) / _utilityScores.length;
    setState(() {
      _result = '✅ Thank you for your feedback!\n'
          '═══════════════════════\n'
          '📊 Statistics ($_total response(s)):\n'
          '❤️ Satisfaction: ${avgSat.toStringAsFixed(1)} / 5\n'
          '🎯 Utility: ${avgUtil.toStringAsFixed(1)} / 5\n'
          '🌍 Language: $_language\n'
          '💬 Comment: ${_commentCtrl.text.trim().isEmpty ? "None" : _commentCtrl.text.trim()}\n'
          '═══════════════════════\n'
          '🌿 Your feedback has been recorded!';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArdhiColors.surface,
      appBar: AppBar(title: const Text('Survey'), leading: const BackButton()),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 8),
          Container(
            width: double.infinity, padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF0a4a2f), Color(0xFF1a7a4a)]),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text('📋 Your opinion helps us improve Ardhi',
                style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
          ),
          const SizedBox(height: 20),
          _sliderCard('❤️ Overall satisfaction (1 = Poor, 5 = Excellent)', _satisfaction, (v) => setState(() => _satisfaction = v)),
          const SizedBox(height: 12),
          _sliderCard('🎯 Utility for your agriculture', _utility, (v) => setState(() => _utility = v)),
          const SizedBox(height: 12),
          _languageCard(),
          const SizedBox(height: 12),
          _commentCard(),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity, height: 48,
            child: ElevatedButton(
              onPressed: _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1a7a4a), foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('📩 Submit my feedback', style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600)),
            ),
          ),
          if (_result.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity, padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFFe8f5ee), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1a7a4a).withOpacity(0.3))),
              child: Text(_result, style: GoogleFonts.dmSans(fontSize: 13, color: const Color(0xFF0a4a2f), height: 1.5)),
            ),
          ],
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFFf0faf4), borderRadius: BorderRadius.circular(12), border: const Border(left: BorderSide(color: Color(0xFF2dba6e), width: 4))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('🌿 Why this survey?', style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: ArdhiColors.gray900)),
              const SizedBox(height: 8),
              ...[
                'Improve model accuracy',
                'Add new crops',
                'Adapt available languages',
                'Improve user interface',
              ].map((t) => Padding(padding: const EdgeInsets.only(bottom: 4),
                  child: Text('• $t', style: GoogleFonts.dmSans(fontSize: 12, color: ArdhiColors.gray700)))),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _sliderCard(String label, double value, void Function(double) onChanged) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray100)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500, color: ArdhiColors.gray800)),
        Row(children: [
          Expanded(child: Slider(value: value, min: 1, max: 5, divisions: 4, activeColor: const Color(0xFF1a7a4a), onChanged: onChanged)),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: const Color(0xFF1a7a4a), borderRadius: BorderRadius.circular(8)),
            child: Text('${value.toInt()}/5', style: GoogleFonts.dmSans(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ]),
      ]),
    );
  }

  Widget _languageCard() {
    final langs = ['English', 'Français', 'عربي', 'Other'];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray100)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('🌍 Preferred language', style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500, color: ArdhiColors.gray800)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: langs.map((l) => GestureDetector(
          onTap: () => setState(() => _language = l),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: _language == l ? const Color(0xFF1a7a4a) : ArdhiColors.gray100,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(l, style: GoogleFonts.dmSans(fontSize: 13, color: _language == l ? Colors.white : ArdhiColors.gray700, fontWeight: _language == l ? FontWeight.w600 : FontWeight.normal)),
          ),
        )).toList()),
      ]),
    );
  }

  Widget _commentCard() {
    return Container(
      decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray100)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            child: Text('💬 Comment or suggestion (optional)', style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500, color: ArdhiColors.gray800))),
        TextField(
          controller: _commentCtrl, maxLines: 3,
          style: GoogleFonts.dmSans(fontSize: 13),
          decoration: const InputDecoration(hintText: 'Ex: I would like more crops...', border: InputBorder.none, contentPadding: EdgeInsets.all(14)),
        ),
      ]),
    );
  }
}
