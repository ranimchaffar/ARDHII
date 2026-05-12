import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import 'leaf_disease_scan_screen.dart';
import 'leaf_disease_chat_screen.dart';
import 'leaf_disease_eval_screen.dart';
import 'leaf_disease_about_screen.dart';
import 'leaf_disease_survey_screen.dart';

class LeafDiseaseHomeScreen extends StatelessWidget {
  const LeafDiseaseHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArdhiColors.surface,
      appBar: AppBar(
        title: const Text('Leaf Disease'),
        leading: const BackButton(),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            _buildHero(),
            const SizedBox(height: 28),
            _buildSectionLabel('Detection'),
            const SizedBox(height: 14),
            _ModeCard(
              icon: '🌿',
              title: 'Analyze a Leaf',
              subtitle:
                  'MobileNetV2 + Grad-CAM + U-Net — identifies disease, localises and segments the infected area.',
              accent: const Color(0xFF1a7a4a),
              bg: const Color(0xFFe8f5ee),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const LeafDiseaseScanScreen()),
              ),
            ),
            const SizedBox(height: 24),
            _buildSectionLabel('AI Assistant'),
            const SizedBox(height: 14),
            _ModeCard(
              icon: '💬',
              title: 'Ask AgroBot',
              subtitle:
                  'Multilingual plant disease chatbot (EN / FR / AR). Powered by Groq LLM.',
              accent: const Color(0xFF8E44AD),
              bg: const Color(0xFFF3E8F8),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const LeafDiseaseChatScreen()),
              ),
            ),
            const SizedBox(height: 14),
            _ModeCard(
              icon: '⭐',
              title: 'LLM Evaluation',
              subtitle:
                  'Evaluate chatbot quality on 5 criteria using LLM-as-a-Judge.',
              accent: const Color(0xFFD4A843),
              bg: const Color(0xFFFFF8E8),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const LeafDiseaseEvalScreen()),
              ),
            ),
            const SizedBox(height: 24),
            _buildSectionLabel('Information'),
            const SizedBox(height: 14),
            _ModeCard(
              icon: 'ℹ️',
              title: 'About',
              subtitle:
                  'Model accuracy, pipeline details, and list of 15 detectable diseases.',
              accent: const Color(0xFF2980B9),
              bg: const Color(0xFFE8F4FB),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const LeafDiseaseAboutScreen()),
              ),
            ),
            const SizedBox(height: 14),
            _ModeCard(
              icon: '📋',
              title: 'Survey',
              subtitle:
                  'Share your feedback to help us improve Ardhi.',
              accent: const Color(0xFF27AE60),
              bg: const Color(0xFFE8F8F0),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const LeafDiseaseSurveyScreen()),
              ),
            ),
            const SizedBox(height: 24),
            _buildSectionLabel('Supported crops'),
            const SizedBox(height: 12),
            _buildCropChips(),
            const SizedBox(height: 24),
            _buildDisclaimer(),
          ],
        ),
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0a4a2f), Color(0xFF1a7a4a)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'PILLAR 5',
              style: GoogleFonts.dmSans(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                letterSpacing: 1,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Plant Leaf\nDisease Detection',
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 26,
              color: Colors.white,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '15 diseases · 3 crops · MobileNetV2 + U-Net segmentation.',
            style: GoogleFonts.dmSans(
              fontSize: 13,
              color: Colors.white.withOpacity(0.85),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String label) => Text(
        label.toUpperCase(),
        style: GoogleFonts.dmSans(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1,
          color: ArdhiColors.gray400,
        ),
      );

  Widget _buildCropChips() {
    final crops = ['🫑 Pepper', '🥔 Potato', '🍅 Tomato'];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: crops
          .map((c) => Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: ArdhiColors.white,
                  border: Border.all(color: ArdhiColors.gray200),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(c,
                    style: GoogleFonts.dmSans(
                        fontSize: 13, color: ArdhiColors.gray800)),
              ))
          .toList(),
    );
  }

  Widget _buildDisclaimer() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ArdhiColors.amber50,
        borderRadius: BorderRadius.circular(10),
        border:
            Border.all(color: ArdhiColors.amber400.withOpacity(0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('⚠️', style: TextStyle(fontSize: 16)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Decision support only. Always confirm with a licensed agronomist.',
              style: GoogleFonts.dmSans(
                fontSize: 12,
                color: ArdhiColors.amber600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final String icon;
  final String title;
  final String subtitle;
  final Color accent;
  final Color bg;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: ArdhiColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                  color: bg, borderRadius: BorderRadius.circular(12)),
              child: Center(
                  child:
                      Text(icon, style: const TextStyle(fontSize: 24))),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: GoogleFonts.dmSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: ArdhiColors.gray900)),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: GoogleFonts.dmSans(
                          fontSize: 12,
                          color: ArdhiColors.gray600,
                          height: 1.4)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios,
                size: 14, color: ArdhiColors.gray400),
          ],
        ),
      ),
    );
  }
}
