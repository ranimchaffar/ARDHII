import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import 'livestock_symptoms_screen.dart';
import 'livestock_image_screen.dart';
import 'livestock_chatbot_screen.dart';

class LivestockHomeScreen extends StatelessWidget {
  const LivestockHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArdhiColors.surface,
      appBar: AppBar(
        title: const Text('Livestock'),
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
            _buildSectionLabel('Diagnosis Modes'),
            const SizedBox(height: 14),
            _ModeCard(
              icon: '🩺',
              title: 'Symptom-based',
              subtitle:
                  'Describe what you observe — temperature, heart rate, symptoms.',
              accent: ArdhiColors.primary600,
              bg: ArdhiColors.primary50,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const LivestockSymptomsScreen(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _ModeCard(
              icon: '📷',
              title: 'Image-based',
              subtitle:
                  'Take or upload a photo. EfficientNet returns a disease group.',
              accent: const Color(0xFF185FA5),
              bg: const Color(0xFFE6F1FB),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const LivestockImageScreen(),
                ),
              ),
            ),
            const SizedBox(height: 24),
            _buildSectionLabel('AI Assistant'),
            const SizedBox(height: 14),
            _ModeCard(
              icon: '💬',
              title: 'Ask VetBot',
              subtitle:
                  'Chat with the AI assistant. Multilingual: EN / FR / AR.',
              accent: const Color(0xFF8E44AD),
              bg: const Color(0xFFF3E8F8),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const LivestockChatbotScreen(),
                ),
              ),
            ),
            const SizedBox(height: 24),
            _buildSectionLabel('Supported animals'),
            const SizedBox(height: 12),
            _buildAnimalChips(),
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
          colors: [Color(0xFF185FA5), Color(0xFF2A88D6)],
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
              'PILLAR 4',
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
            'Disease Detection\nfor Livestock',
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 26,
              color: Colors.white,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '38 diseases · 4 animal types · symptoms, image, chatbot, heatmap.',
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

  Widget _buildSectionLabel(String label) {
    return Text(
      label.toUpperCase(),
      style: GoogleFonts.dmSans(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1,
        color: ArdhiColors.gray400,
      ),
    );
  }

  Widget _buildAnimalChips() {
    final animals = ['🐶 Dogs', '🐱 Cats', '🐄 Cows', '🐔 Chickens'];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: animals.map((a) {
        return Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: ArdhiColors.white,
            border: Border.all(color: ArdhiColors.gray200),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            a,
            style: GoogleFonts.dmSans(
              fontSize: 13,
              color: ArdhiColors.gray800,
            ),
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
        border: Border.all(color: ArdhiColors.amber400.withOpacity(0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('⚠️', style: TextStyle(fontSize: 16)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Decision support only. Always confirm with a licensed veterinarian.',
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
                color: bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(icon, style: const TextStyle(fontSize: 24)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.dmSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: ArdhiColors.gray900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      color: ArdhiColors.gray600,
                      height: 1.4,
                    ),
                  ),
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
