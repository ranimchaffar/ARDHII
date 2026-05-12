import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/crop_provider.dart';
import '../models/crop_models.dart';
import 'home_screen.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key});

  static const _zoneColors = [
    ArdhiColors.primary600,
    ArdhiColors.teal400,
    Color(0xFFBA7517),
    Color(0xFF185FA5),
    Color(0xFFAA4499),
  ];

  static const _cropEmojis = {
    'rice': '🌾',
    'maize': '🌽',
    'chickpea': '🫘',
    'kidneybeans': '🫘',
    'pigeonpeas': '🌿',
    'mothbeans': '🌱',
    'mungbean': '🫛',
    'blackgram': '⚫',
    'lentil': '🟤',
    'pomegranate': '🍎',
    'banana': '🍌',
    'mango': '🥭',
  };

  @override
  Widget build(BuildContext context) {
    return Consumer<CropProvider>(
      builder: (context, provider, _) {
        final result = provider.result;
        if (result == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return Scaffold(
          backgroundColor: ArdhiColors.surface,
          body: CustomScrollView(
            slivers: [
              _buildSliverHeader(context, result),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    const SizedBox(height: 24),
                    _buildSummaryBanner(result),
                    const SizedBox(height: 24),
                    _buildSectionLabel('ZONE RECOMMENDATIONS'),
                    const SizedBox(height: 14),
                    ...result.recommendations.asMap().entries.map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _ZoneResultCard(
                          rec: e.value,
                          color: _zoneColors[e.key % _zoneColors.length],
                          emoji: _cropEmojis[e.value.crop] ?? '🌿',
                        ),
                      ),
                    ),
                    if (result.recommendations.length > 1) ...[
                      const SizedBox(height: 10),
                      _buildSectionLabel('PROBABILITY COMPARISON'),
                      const SizedBox(height: 14),
                      _ConfidenceComparisonCard(
                        recommendations: result.recommendations,
                        colors: _zoneColors,
                      ),
                    ],
                  ]),
                ),
              ),
            ],
          ),
          bottomNavigationBar: _buildBottomBar(context, provider),
        );
      },
    );
  }

  SliverAppBar _buildSliverHeader(
      BuildContext context, CropPlanningResult result) {
    return SliverAppBar(
      expandedHeight: 180,
      pinned: true,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [ArdhiColors.primary800, ArdhiColors.primary600],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    result.fieldName,
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 28,
                      color: ArdhiColors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${result.totalZones} zone${result.totalZones > 1 ? 's' : ''} analysed',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: ArdhiColors.white.withOpacity(0.75),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        title: Text(
          'Results',
          style: GoogleFonts.dmSans(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: ArdhiColors.white,
          ),
        ),
        titlePadding: const EdgeInsets.only(left: 56, bottom: 16),
      ),
    );
  }

  Widget _buildSummaryBanner(CropPlanningResult result) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ArdhiColors.primary50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ArdhiColors.primary200),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: ArdhiColors.primary600,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Center(
              child: Text('✅', style: TextStyle(fontSize: 20)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Analysis Complete',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: ArdhiColors.primary800,
                  ),
                ),
                Text(
                  result.summary,
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    color: ArdhiColors.primary700,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Text(
      label,
      style: GoogleFonts.dmSans(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1,
        color: ArdhiColors.gray400,
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, CropProvider provider) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      decoration: BoxDecoration(
        color: ArdhiColors.white,
        border: Border(top: BorderSide(color: ArdhiColors.gray100)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Adjust Inputs'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                provider.reset();
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                  (route) => false,
                );
              },
              child: const Text('New Analysis'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ZoneResultCard extends StatefulWidget {
  final CropRecommendation rec;
  final Color color;
  final String emoji;

  const _ZoneResultCard({
    required this.rec,
    required this.color,
    required this.emoji,
  });

  @override
  State<_ZoneResultCard> createState() => _ZoneResultCardState();
}

class _ZoneResultCardState extends State<_ZoneResultCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final pct = (widget.rec.confidence * 100).toStringAsFixed(1);
    return Container(
      decoration: BoxDecoration(
        color: ArdhiColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: widget.color.withOpacity(0.25)),
      ),
      child: Column(
        children: [
          _buildHeader(pct),
          if (_expanded) ...[
            const Divider(height: 1),
            _buildDetail(),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader(String pct) {
    return InkWell(
      onTap: () => setState(() => _expanded = !_expanded),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: widget.color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: widget.color.withOpacity(0.3)),
              ),
              child: Center(
                child: Text(widget.emoji,
                    style: const TextStyle(fontSize: 24)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Zone ${widget.rec.zoneId}',
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          color: ArdhiColors.gray400,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: widget.color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '$pct% confidence',
                          style: GoogleFonts.dmSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: widget.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.rec.crop.toUpperCase(),
                    style: GoogleFonts.dmSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: ArdhiColors.gray900,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              color: ArdhiColors.gray400,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetail() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'WHY THIS CROP?',
            style: GoogleFonts.dmSans(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
              color: ArdhiColors.gray400,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.rec.rationale,
            style: GoogleFonts.dmSans(
              fontSize: 13,
              color: ArdhiColors.gray600,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'KEY FACTORS',
            style: GoogleFonts.dmSans(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
              color: ArdhiColors.gray400,
            ),
          ),
          const SizedBox(height: 8),
          ...widget.rec.topFactors.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 5),
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: widget.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      f,
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        color: ArdhiColors.gray600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'TOP ALTERNATIVES',
            style: GoogleFonts.dmSans(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
              color: ArdhiColors.gray400,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: widget.rec.probabilities.entries
                .skip(1)
                .take(3)
                .map(
                  (e) => Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: ArdhiColors.gray50,
                      borderRadius: BorderRadius.circular(8),
                      border:
                          Border.all(color: ArdhiColors.gray200),
                    ),
                    child: Text(
                      '${e.key}  ${(e.value * 100).toStringAsFixed(0)}%',
                      style: GoogleFonts.dmSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: ArdhiColors.gray600,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _ConfidenceComparisonCard extends StatelessWidget {
  final List<CropRecommendation> recommendations;
  final List<Color> colors;

  const _ConfidenceComparisonCard({
    required this.recommendations,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ArdhiColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ArdhiColors.gray100),
      ),
      child: Column(
        children: recommendations.asMap().entries.map((e) {
          final rec = e.value;
          final color = colors[e.key % colors.length];
          final pct = rec.confidence;
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Zone ${rec.zoneId} — ${rec.crop.toUpperCase()}',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: ArdhiColors.gray700,
                      ),
                    ),
                    Text(
                      '${(pct * 100).toStringAsFixed(1)}%',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 8,
                    backgroundColor: color.withOpacity(0.12),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

