import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/livestock_models.dart';
import '../providers/livestock_provider.dart';
import '../theme/app_theme.dart';
import 'livestock_chatbot_screen.dart';

class LivestockResultScreen extends StatelessWidget {
  const LivestockResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LivestockProvider>();
    final result = provider.result;

    return Scaffold(
      backgroundColor: ArdhiColors.surface,
      appBar: AppBar(
        title: const Text('Diagnosis'),
        leading: const BackButton(),
      ),
      body: result == null
          ? const _EmptyState()
          : _ResultBody(provider: provider, result: result),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          'No diagnosis yet. Go back and submit a case.',
          textAlign: TextAlign.center,
          style: GoogleFonts.dmSans(color: ArdhiColors.gray600),
        ),
      ),
    );
  }
}

class _ResultBody extends StatelessWidget {
  final LivestockProvider provider;
  final LivestockDiagnosis result;
  const _ResultBody({required this.provider, required this.result});

  @override
  Widget build(BuildContext context) {
    final pct = result.confidence * 100;
    final severityColor = _severityColor(pct);
    final isImageMode = result.mode == 'image';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          _buildModeTag(),
          const SizedBox(height: 14),
          _buildDiseaseCard(severityColor, pct),
          const SizedBox(height: 18),
          if (isImageMode) ...[
            _buildHeatmapPanel(context),
            const SizedBox(height: 18),
          ],
          _buildTriagePanel(context),
          const SizedBox(height: 18),
          _buildSectionLabel('Top candidates'),
          const SizedBox(height: 10),
          ..._buildTopK(),
          const SizedBox(height: 24),
          _buildMetaRow(),
          const SizedBox(height: 24),
          _buildShareButton(context),
          const SizedBox(height: 12),
          _buildChatbotButton(context),
          const SizedBox(height: 12),
          _buildNewScanButton(context),
          const SizedBox(height: 24),
          _buildDisclaimer(),
        ],
      ),
    );
  }

  // ── Pieces ───────────────────────────────────────────────────────

  Widget _buildModeTag() {
    final isImage = result.mode == 'image';
    final color =
        isImage ? const Color(0xFF185FA5) : ArdhiColors.primary600;
    final bg =
        isImage ? const Color(0xFFE6F1FB) : ArdhiColors.primary50;
    final text = isImage ? '📷 Image diagnosis' : '🩺 Symptom diagnosis';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: GoogleFonts.dmSans(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _buildDiseaseCard(Color severityColor, double pct) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ArdhiColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ArdhiColors.gray100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PREDICTED',
            style: GoogleFonts.dmSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
              color: ArdhiColors.gray400,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            result.label,
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 26,
              color: ArdhiColors.gray900,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Text(
                '${pct.toStringAsFixed(1)}%',
                style: GoogleFonts.dmSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: severityColor,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'confidence',
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  color: ArdhiColors.gray600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: result.confidence.clamp(0.0, 1.0),
              minHeight: 10,
              backgroundColor: ArdhiColors.gray100,
              valueColor: AlwaysStoppedAnimation<Color>(severityColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeatmapPanel(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ArdhiColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ArdhiColors.gray100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🔥', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Text(
                'Visual explanation',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: ArdhiColors.gray900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Grad-CAM shows where the model focused. Red = strongest signal.',
            style: GoogleFonts.dmSans(
              fontSize: 12,
              color: ArdhiColors.gray600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          if (provider.heatmapJpeg != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(
                provider.heatmapJpeg!,
                width: double.infinity,
                fit: BoxFit.contain,
              ),
            )
          else if (provider.heatmapLoading)
            Container(
              height: 160,
              alignment: Alignment.center,
              child: const CircularProgressIndicator(
                color: Color(0xFF185FA5),
                strokeWidth: 2.6,
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: provider.generateHeatmap,
                icon: const Icon(Icons.local_fire_department_outlined),
                label: const Text('Show heatmap'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: const BorderSide(color: ArdhiColors.gray200),
                  foregroundColor: const Color(0xFF185FA5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          if (provider.heatmapError.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                provider.heatmapError,
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  color: const Color(0xFF992C2C),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTriagePanel(BuildContext context) {
    final triage = provider.triage;
    final loading = provider.triageLoading;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ArdhiColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ArdhiColors.gray100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🩻', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Text(
                'AI triage',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: ArdhiColors.gray900,
                ),
              ),
              if (loading) ...[
                const SizedBox(width: 10),
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF185FA5),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          if (triage.isNotEmpty)
            Text(
              triage,
              style: GoogleFonts.dmSans(
                fontSize: 13,
                color: ArdhiColors.gray800,
                height: 1.5,
              ),
            )
          else if (loading)
            Text(
              'Generating recommendations…',
              style: GoogleFonts.dmSans(
                fontSize: 12,
                color: ArdhiColors.gray400,
              ),
            )
          else
            Text(
              'No AI advice available. Set GEMINI_API_KEY in the backend .env to enable.',
              style: GoogleFonts.dmSans(
                fontSize: 12,
                color: ArdhiColors.gray400,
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

  List<Widget> _buildTopK() {
    return result.topK.map((item) {
      final pct = item.confidence * 100;
      final isTop = item.label == result.label;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isTop ? ArdhiColors.primary50 : ArdhiColors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isTop
                  ? ArdhiColors.primary600.withOpacity(0.3)
                  : ArdhiColors.gray100,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  item.label,
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: isTop ? FontWeight.w600 : FontWeight.w400,
                    color: ArdhiColors.gray900,
                  ),
                ),
              ),
              Text(
                '${pct.toStringAsFixed(1)}%',
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: ArdhiColors.gray700,
                ),
              ),
            ],
          ),
        ),
      );
    }).toList();
  }

  Widget _buildMetaRow() {
    final parts = <String>[
      'Inference: ${result.inferenceTimeMs} ms',
      if (result.modelUsed != null) 'Model: ${result.modelUsed}',
    ];
    return Text(
      parts.join('  ·  '),
      style: GoogleFonts.dmSans(
        fontSize: 12,
        color: ArdhiColors.gray400,
      ),
    );
  }

  Widget _buildShareButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton.icon(
        icon: const Text('💬', style: TextStyle(fontSize: 18)),
        label: Text(
          'Share via WhatsApp',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        onPressed: () => _openWhatsApp(context),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF25D366),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildChatbotButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        icon: const Icon(Icons.chat_bubble_outline),
        label: Text(
          'Ask follow-up questions',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const LivestockChatbotScreen(),
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF8E44AD),
          side: BorderSide(color: const Color(0xFF8E44AD).withOpacity(0.4)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildNewScanButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        onPressed: () {
          context.read<LivestockProvider>().reset();
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
        style: OutlinedButton.styleFrom(
          foregroundColor: ArdhiColors.gray800,
          side: const BorderSide(color: ArdhiColors.gray200),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          'Start a new scan',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildDisclaimer() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ArdhiColors.amber50,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('⚠️', style: TextStyle(fontSize: 14)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Decision support only. Always confirm with a licensed veterinarian.',
              style: GoogleFonts.dmSans(
                fontSize: 11,
                color: ArdhiColors.amber600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openWhatsApp(BuildContext context) async {
    final uri = Uri.parse(result.whatsappUrl);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open WhatsApp.')),
      );
    }
  }

  Color _severityColor(double pct) {
    if (pct >= 75) return ArdhiColors.primary600;
    if (pct >= 50) return ArdhiColors.amber400;
    return const Color(0xFFE24B4A);
  }
}
