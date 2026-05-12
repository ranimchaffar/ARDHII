import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/leaf_disease_models.dart';
import '../providers/leaf_disease_provider.dart';
import '../theme/app_theme.dart';
import 'leaf_disease_chat_screen.dart';

class LeafDiseaseResultScreen extends StatelessWidget {
  const LeafDiseaseResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LeafDiseaseProvider>();
    final result = provider.result;

    return Scaffold(
      backgroundColor: ArdhiColors.surface,
      appBar: AppBar(
        title: const Text('Analysis Result'),
        leading: const BackButton(),
      ),
      body: result == null
          ? const Center(child: Text('No result yet.'))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  _buildDiseaseCard(result),
                  const SizedBox(height: 18),
                  _buildMetricsRow(result),
                  const SizedBox(height: 18),
                  _buildResultImagePanel(provider),
                  const SizedBox(height: 18),
                  _buildTriagePanel(result),
                  const SizedBox(height: 24),
                  _buildChatButton(context),
                  const SizedBox(height: 12),
                  _buildNewScanButton(context),
                  const SizedBox(height: 24),
                  _buildDisclaimer(),
                ],
              ),
            ),
    );
  }

  Widget _buildDiseaseCard(LeafDiagnosis result) {
    final isHealthy = result.isHealthy;
    final color =
        isHealthy ? const Color(0xFF1a7a4a) : const Color(0xFFd32f2f);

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
            isHealthy ? '✅ HEALTHY' : '🔴 DISEASE DETECTED',
            style: GoogleFonts.dmSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            result.diseaseDisplay,
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 22,
              color: ArdhiColors.gray900,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                '${(result.confidence * 100).toStringAsFixed(1)}%',
                style: GoogleFonts.dmSans(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
              const SizedBox(width: 8),
              Text('confidence',
                  style: GoogleFonts.dmSans(
                      fontSize: 13, color: ArdhiColors.gray600)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: result.confidence.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: ArdhiColors.gray100,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsRow(LeafDiagnosis result) {
    return Row(
      children: [
        Expanded(
          child: _MetricCard(
            label: 'Infected area',
            value: '${result.infectionPct.toStringAsFixed(1)}%',
            icon: '🌿',
            color: result.infectionPct > 40
                ? const Color(0xFFd32f2f)
                : result.infectionPct > 15
                    ? ArdhiColors.amber400
                    : const Color(0xFF1a7a4a),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricCard(
            label: 'Severity',
            value: result.severityLabel,
            icon: '📊',
            color: ArdhiColors.gray700,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricCard(
            label: 'U-Net conf.',
            value: '${(result.unetConfidence * 100).toStringAsFixed(0)}%',
            icon: '🔬',
            color: ArdhiColors.gray700,
          ),
        ),
      ],
    );
  }

  Widget _buildResultImagePanel(LeafDiseaseProvider provider) {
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
          Row(children: [
            const Text('🖼️', style: TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Text('4-panel analysis',
                style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: ArdhiColors.gray900)),
            if (provider.resultImageLoading) ...[
              const SizedBox(width: 10),
              const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF1a7a4a))),
            ],
          ]),
          const SizedBox(height: 6),
          Text(
            'Original · Grad-CAM · U-Net mask · Infected contours',
            style: GoogleFonts.dmSans(
                fontSize: 12, color: ArdhiColors.gray600, height: 1.4),
          ),
          const SizedBox(height: 12),
          if (provider.resultImage != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(provider.resultImage!,
                  width: double.infinity, fit: BoxFit.contain),
            )
          else if (provider.resultImageLoading)
            Container(
              height: 120,
              alignment: Alignment.center,
              child: const CircularProgressIndicator(
                  color: Color(0xFF1a7a4a), strokeWidth: 2.6),
            )
          else
            Text('Image unavailable.',
                style: GoogleFonts.dmSans(
                    fontSize: 12, color: ArdhiColors.gray400)),
        ],
      ),
    );
  }

  Widget _buildTriagePanel(LeafDiagnosis result) {
    if (result.triage.isEmpty) return const SizedBox.shrink();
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
          Row(children: [
            const Text('🩺', style: TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Text('AI triage',
                style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: ArdhiColors.gray900)),
          ]),
          const SizedBox(height: 10),
          Text(result.triage,
              style: GoogleFonts.dmSans(
                  fontSize: 13, color: ArdhiColors.gray800, height: 1.5)),
        ],
      ),
    );
  }

  Widget _buildChatButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        icon: const Icon(Icons.chat_bubble_outline),
        label: Text('Ask AgroBot follow-up',
            style: GoogleFonts.dmSans(
                fontSize: 14, fontWeight: FontWeight.w600)),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => const LeafDiseaseChatScreen()),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF8E44AD),
          side:
              BorderSide(color: const Color(0xFF8E44AD).withOpacity(0.4)),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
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
          context.read<LeafDiseaseProvider>().reset();
          Navigator.of(context).popUntil((r) => r.isFirst);
        },
        style: OutlinedButton.styleFrom(
          foregroundColor: ArdhiColors.gray800,
          side: const BorderSide(color: ArdhiColors.gray200),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
        child: Text('New scan',
            style: GoogleFonts.dmSans(
                fontSize: 14, fontWeight: FontWeight.w600)),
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
              'Decision support only. Always confirm with a licensed agronomist.',
              style: GoogleFonts.dmSans(
                  fontSize: 11,
                  color: ArdhiColors.amber600,
                  height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String icon;
  final Color color;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ArdhiColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ArdhiColors.gray100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 6),
          Text(value,
              style: GoogleFonts.dmSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: color)),
          Text(label,
              style: GoogleFonts.dmSans(
                  fontSize: 11, color: ArdhiColors.gray600)),
        ],
      ),
    );
  }
}
