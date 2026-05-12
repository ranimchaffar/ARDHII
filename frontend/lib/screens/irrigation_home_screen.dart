import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import 'irrigation_input_screen.dart';

class IrrigationHomeScreen extends StatelessWidget {
  const IrrigationHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArdhiColors.surface,
      appBar: AppBar(
        title: const Text('Irrigation'),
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
            _buildSectionLabel('Decision Tool'),
            const SizedBox(height: 14),
            _ModeCard(
              icon: '💧',
              title: 'Irrigation Prediction',
              subtitle:
                  'Enter weather and soil data. ML + Groq LLM gives you a clear irrigate / do not irrigate decision.',
              accent: ArdhiColors.teal400,
              bg: ArdhiColors.teal50,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const IrrigationInputScreen()),
              ),
            ),
            const SizedBox(height: 24),
            _buildSectionLabel('How it works'),
            const SizedBox(height: 12),
            _buildSteps(),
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
          colors: [Color(0xFF0077A8), Color(0xFF00A8CC)],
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
            child: Text('PILLAR 3',
                style: GoogleFonts.dmSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: 1)),
          ),
          const SizedBox(height: 14),
          Text('Smart Irrigation\nDecision Support',
              style: GoogleFonts.dmSerifDisplay(
                  fontSize: 26, color: Colors.white, height: 1.2)),
          const SizedBox(height: 10),
          Text(
            'ML model + Groq LLM — tells you when and how much to irrigate.',
            style: GoogleFonts.dmSans(
                fontSize: 13,
                color: Colors.white.withOpacity(0.85),
                height: 1.5),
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
            color: ArdhiColors.gray400),
      );

  Widget _buildSteps() {
    final steps = [
      ('1', 'Enter weather data', 'Temperature, humidity, rainfall, ET₀'),
      ('2', 'ML prediction', 'Model estimates irrigation probability'),
      ('3', 'Decision engine', 'Consensus algorithm: irrigate or not?'),
      ('4', 'LLM advice', 'Groq gives you a plain-language recommendation'),
    ];
    return Column(
      children: steps.map((s) {
        final (num, title, desc) = s;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                    color: Color(0xFF0077A8), shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(num,
                    style: GoogleFonts.dmSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: GoogleFonts.dmSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: ArdhiColors.gray900)),
                    Text(desc,
                        style: GoogleFonts.dmSans(
                            fontSize: 12,
                            color: ArdhiColors.gray600,
                            height: 1.3)),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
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
              'Decision support only. Always consider local conditions and consult an agronomist.',
              style: GoogleFonts.dmSans(
                  fontSize: 12,
                  color: ArdhiColors.amber600,
                  height: 1.4),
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
