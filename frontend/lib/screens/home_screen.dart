import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import 'crop_home_screen.dart';
import 'field_setup_screen.dart';
import 'livestock_home_screen.dart';
import 'leaf_disease_home_screen.dart';
import 'irrigation_home_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArdhiColors.surface,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(context),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const SizedBox(height: 24),
                _buildGreeting(),
                const SizedBox(height: 8),
                _buildSubtitle(),
                const SizedBox(height: 32),
                _buildActivePillarCard(context),
                const SizedBox(height: 28),
                _buildSectionLabel('All Pillars'),
                const SizedBox(height: 14),
                _buildPillarGrid(context),
                const SizedBox(height: 28),
                _buildSectionLabel('Quick Stats'),
                const SizedBox(height: 14),
                _buildStatsRow(),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  SliverAppBar _buildAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 0,
      floating: true,
      snap: true,
      backgroundColor: ArdhiColors.white,
      elevation: 0,
      title: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: ArdhiColors.primary600,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Center(
              child: Text('🌱', style: TextStyle(fontSize: 16)),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'ARDHI',
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 20,
              color: ArdhiColors.gray900,
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.notifications_outlined, color: ArdhiColors.gray600),
          onPressed: () {},
        ),
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: CircleAvatar(
            radius: 16,
            backgroundColor: ArdhiColors.primary50,
            child: Text(
              'F',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: ArdhiColors.primary700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGreeting() {
    return Text(
      'Good morning, Farmer 👋',
      style: GoogleFonts.dmSerifDisplay(
        fontSize: 26,
        color: ArdhiColors.gray900,
      ),
    );
  }

  Widget _buildSubtitle() {
    return Text(
      'Your fields are ready for analysis.',
      style: GoogleFonts.dmSans(
        fontSize: 14,
        color: ArdhiColors.gray400,
      ),
    );
  }

  Widget _buildActivePillarCard(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const FieldSetupScreen()),
      ),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [ArdhiColors.primary700, ArdhiColors.primary500],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: ArdhiColors.primary600.withOpacity(0.35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Background decoration circles
            Positioned(
              right: -20,
              top: -20,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: ArdhiColors.white.withOpacity(0.07),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              right: 30,
              bottom: -30,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: ArdhiColors.white.withOpacity(0.07),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: ArdhiColors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'PILLAR 2',
                          style: GoogleFonts.dmSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: ArdhiColors.white,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: ArdhiColors.teal400.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'ACTIVE',
                          style: GoogleFonts.dmSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: ArdhiColors.white,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Crop & Land\nPlanning',
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 28,
                      color: ArdhiColors.white,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Draw your field, split into zones, get crop\nrecommendations with AI confidence scores.',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: ArdhiColors.white.withOpacity(0.8),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 10),
                        decoration: BoxDecoration(
                          color: ArdhiColors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Start Analysis',
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: ArdhiColors.primary700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '96.11% accuracy',
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          color: ArdhiColors.white.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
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

  Widget _buildPillarGrid(BuildContext context) {
    final pillars = [
      _PillarInfo(
        icon: '💧',
        title: 'Irrigation',
        subtitle: 'Water prediction',
        color: ArdhiColors.teal400,
        bg: ArdhiColors.teal50,
        isAvailable: true,
      ),
      _PillarInfo(
        icon: '🌿',
        title: 'Crop Planning',
        subtitle: '96.11% accuracy',
        color: ArdhiColors.primary600,
        bg: ArdhiColors.primary50,
        isAvailable: true,
      ),
      _PillarInfo(
        icon: '🔬',
        title: 'Disease',
        subtitle: 'Leaf detection',
        color: const Color(0xFF854F0B),
        bg: ArdhiColors.amber50,
        isAvailable: true,
      ),
      _PillarInfo(
        icon: '🐄',
        title: 'Livestock',
        subtitle: 'Disease detection',
        color: const Color(0xFF185FA5),
        bg: const Color(0xFFE6F1FB),
        isAvailable: true,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.5,
      ),
      itemCount: pillars.length,
      itemBuilder: (context, i) => _PillarCard(
        info: pillars[i],
        onTap: pillars[i].isAvailable
            ? () => _openPillar(context, pillars[i].title)
            : null,
      ),
    );
  }

  void _openPillar(BuildContext context, String title) {
    Widget? destination;
    switch (title) {
      case 'Crop Planning':
        destination = const CropHomeScreen();
        break;
      case 'Livestock':
        destination = const LivestockHomeScreen();
        break;
      case 'Disease':
        destination = const LeafDiseaseHomeScreen();
        break;
      case 'Irrigation':
        destination = const IrrigationHomeScreen();
        break;
    }
    if (destination != null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => destination!),
      );
    }
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        _StatCard(value: '12', label: 'Crops\nSupported', icon: '🌾'),
        const SizedBox(width: 12),
        _StatCard(value: '96%', label: 'Model\nAccuracy', icon: '📊'),
        const SizedBox(width: 12),
        _StatCard(value: '7', label: 'Soil\nFeatures', icon: '🧪'),
      ],
    );
  }
}

class _PillarInfo {
  final String icon;
  final String title;
  final String subtitle;
  final Color color;
  final Color bg;
  final bool isAvailable;

  _PillarInfo({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.bg,
    required this.isAvailable,
  });
}

class _PillarCard extends StatelessWidget {
  final _PillarInfo info;
  final VoidCallback? onTap;

  const _PillarCard({required this.info, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: info.isAvailable ? 1.0 : 0.55,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ArdhiColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: info.isAvailable
                  ? info.color.withOpacity(0.3)
                  : ArdhiColors.gray100,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: info.bg,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Center(
                      child: Text(info.icon,
                          style: const TextStyle(fontSize: 18)),
                    ),
                  ),
                  if (!info.isAvailable)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: ArdhiColors.gray100,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Soon',
                        style: GoogleFonts.dmSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: ArdhiColors.gray400,
                        ),
                      ),
                    ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    info.title,
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: ArdhiColors.gray900,
                    ),
                  ),
                  Text(
                    info.subtitle,
                    style: GoogleFonts.dmSans(
                      fontSize: 11,
                      color: info.color,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final String icon;

  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: ArdhiColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ArdhiColors.gray100),
        ),
        child: Column(
          children: [
            Text(icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 6),
            Text(
              value,
              style: GoogleFonts.dmSerifDisplay(
                fontSize: 22,
                color: ArdhiColors.primary700,
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                fontSize: 10,
                color: ArdhiColors.gray400,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
