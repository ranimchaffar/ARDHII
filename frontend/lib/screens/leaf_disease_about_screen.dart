import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

class LeafDiseaseAboutScreen extends StatelessWidget {
  const LeafDiseaseAboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArdhiColors.surface,
      appBar: AppBar(title: const Text('About'), leading: const BackButton()),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 8),
          // Hero
          Container(
            width: double.infinity, padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF0a4a2f), Color(0xFF1a7a4a)]),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('🌿 Ardhi — أرضي', style: GoogleFonts.dmSerifDisplay(fontSize: 24, color: Colors.white)),
              const SizedBox(height: 8),
              Text('Intelligent system for early detection of plant diseases in Tunisia.',
                  style: GoogleFonts.dmSans(fontSize: 13, color: Colors.white.withOpacity(0.85), height: 1.4)),
            ]),
          ),
          const SizedBox(height: 20),
          // Stats row
          Row(children: [
            _statCard('15', 'Detectable\ndiseases', '🌿'),
            const SizedBox(width: 10),
            _statCard('84%', 'MobileNetV2\nAccuracy', '🎯'),
            const SizedBox(width: 10),
            _statCard('97%', 'U-Net Val\nAccuracy', '🔬'),
            const SizedBox(width: 10),
            _statCard('3', 'Languages\nFR/AR/EN', '🌍'),
          ]),
          const SizedBox(height: 20),
          // Models
          Text('AI MODELS', style: GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1, color: ArdhiColors.gray400)),
          const SizedBox(height: 12),
          _modelCard('Model 1 — MobileNetV2', 'Disease classification across 15 classes', 0.84, '84%',
              'Trained on 20,638 PlantVillage images · 2-phase fine-tuning'),
          const SizedBox(height: 10),
          _modelCard('Model 2 — U-Net', 'Pixel-by-pixel segmentation of infected area', 0.97, '97%',
              'Trained on Grad-CAM masks · Val accuracy: 97.4%'),
          const SizedBox(height: 20),
          // Pipeline
          Text('DETECTION PIPELINE', style: GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1, color: ArdhiColors.gray400)),
          const SizedBox(height: 12),
          _pipelineCard(),
          const SizedBox(height: 20),
          // Diseases
          Text('15 DETECTABLE DISEASES', style: GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1, color: ArdhiColors.gray400)),
          const SizedBox(height: 12),
          _diseasesCard(),
        ]),
      ),
    );
  }

  Widget _statCard(String value, String label, String icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: ArdhiColors.gray100)),
        child: Column(children: [
          Text(icon, style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 4),
          Text(value, style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w800, color: const Color(0xFF1a7a4a))),
          Text(label, style: GoogleFonts.dmSans(fontSize: 9, color: ArdhiColors.gray600, height: 1.3), textAlign: TextAlign.center),
        ]),
      ),
    );
  }

  Widget _modelCard(String title, String subtitle, double accuracy, String label, String detail) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray100)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600, color: ArdhiColors.gray900)),
            Text(subtitle, style: GoogleFonts.dmSans(fontSize: 12, color: ArdhiColors.gray600)),
          ])),
          Text(label, style: GoogleFonts.dmSans(fontSize: 22, fontWeight: FontWeight.w800, color: const Color(0xFF1a7a4a))),
        ]),
        const SizedBox(height: 8),
        ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: accuracy, minHeight: 8, backgroundColor: ArdhiColors.gray100, valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF1a7a4a)))),
        const SizedBox(height: 6),
        Text(detail, style: GoogleFonts.dmSans(fontSize: 11, color: ArdhiColors.gray600)),
      ]),
    );
  }

  Widget _pipelineCard() {
    final steps = [
      (const Color(0xFF0a4a2f), '1', 'MobileNetV2', 'Identifies the disease (What?)'),
      (const Color(0xFF1a7a4a), '2', 'Grad-CAM', 'Localises the suspect area (Where?)'),
      (const Color(0xFF2dba6e), '3', 'U-Net', 'Segments precisely (How much?)'),
    ];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray100)),
      child: Column(children: steps.map((s) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Container(width: 28, height: 28, decoration: BoxDecoration(color: s.$1, shape: BoxShape.circle), alignment: Alignment.center,
              child: Text(s.$2, style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white))),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.$3, style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: ArdhiColors.gray900)),
            Text(s.$4, style: GoogleFonts.dmSans(fontSize: 11, color: ArdhiColors.gray600)),
          ]),
        ]),
      )).toList()),
    );
  }

  Widget _diseasesCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray100)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: _diseaseGroup('🫑 Pepper (2)', ['Bacterial spot', 'Healthy'])),
        const SizedBox(width: 10),
        Expanded(child: _diseaseGroup('🥔 Potato (3)', ['Early blight', 'Late blight', 'Healthy'])),
        const SizedBox(width: 10),
        Expanded(child: _diseaseGroup('🍅 Tomato (10)', ['Bacterial spot', 'Early blight', 'Late blight', 'Leaf Mold', 'Septoria', 'Spider mites', 'Target Spot', 'YellowLeaf', 'Mosaic virus', 'Healthy'])),
      ]),
    );
  }

  Widget _diseaseGroup(String title, List<String> diseases) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w700, color: ArdhiColors.gray900)),
      const SizedBox(height: 6),
      ...diseases.map((d) => Padding(padding: const EdgeInsets.only(bottom: 3),
          child: Text('• $d', style: GoogleFonts.dmSans(fontSize: 10, color: ArdhiColors.gray600, height: 1.3)))),
    ]);
  }
}
