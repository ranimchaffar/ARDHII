import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import 'field_setup_screen.dart';
import 'crop_soil_moisture_screen.dart';
import 'crop_ndvi_screen.dart';
import 'crop_map_screen.dart';

class CropHomeScreen extends StatelessWidget {
  const CropHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArdhiColors.surface,
      appBar: AppBar(title: const Text('Crop Planning'), leading: const BackButton()),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 8),
          _buildHero(),
          const SizedBox(height: 24),
          _label('FIELD ANALYSIS'),
          const SizedBox(height: 12),
          _tile(context, '🗺️', 'Farm Map & Segmentation',
              'Draw your farm on satellite map, divide into zones, get crop recommendations per zone.',
              const Color(0xFF1a7a4a), const Color(0xFFe8f5ee),
              () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CropMapScreen()))),
          const SizedBox(height: 10),
          _tile(context, '💧', 'Soil Moisture (NASA SMAP)',
              'Real-time soil moisture from NASA satellite. No sensor needed.',
              const Color(0xFF0077A8), const Color(0xFFE3F4FA),
              () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CropSoilMoistureScreen()))),
          const SizedBox(height: 10),
          _tile(context, '🌿', 'NDVI Vegetation AI',
              'LSTM model forecasts vegetation health and gives actionable recommendations.',
              const Color(0xFF2E7D32), const Color(0xFFE8F5E9),
              () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CropNdviScreen()))),
          const SizedBox(height: 24),
          _label('CROP RECOMMENDATION'),
          const SizedBox(height: 12),
          _tile(context, '🌾', 'Zone-based Recommendation',
              'Enter NPK, temperature, humidity per zone. RF + XGBoost ensemble recommends the best crop.',
              const Color(0xFF854F0B), ArdhiColors.amber50,
              () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FieldSetupScreen()))),
          const SizedBox(height: 24),
          _buildStats(),
        ]),
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B5E20), Color(0xFF388E3C)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
          child: Text('PILLAR 2', style: GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white, letterSpacing: 1)),
        ),
        const SizedBox(height: 14),
        Text('AgriSmart\nCrop Planning', style: GoogleFonts.dmSerifDisplay(fontSize: 26, color: Colors.white, height: 1.2)),
        const SizedBox(height: 10),
        Text('Satellite soil data · NDVI AI · Farm segmentation · RF + XGBoost recommendations',
            style: GoogleFonts.dmSans(fontSize: 12, color: Colors.white.withOpacity(0.85), height: 1.5)),
      ]),
    );
  }

  Widget _label(String text) => Text(text,
      style: GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1, color: ArdhiColors.gray400));

  Widget _tile(BuildContext context, String icon, String title, String subtitle, Color accent, Color bg, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: ArdhiColors.white, borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withOpacity(0.25)),
        ),
        child: Row(children: [
          Container(width: 48, height: 48,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
              alignment: Alignment.center,
              child: Text(icon, style: const TextStyle(fontSize: 22))),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w600, color: ArdhiColors.gray900)),
            const SizedBox(height: 3),
            Text(subtitle, style: GoogleFonts.dmSans(fontSize: 11, color: ArdhiColors.gray600, height: 1.4)),
          ])),
          const Icon(Icons.arrow_forward_ios, size: 14, color: ArdhiColors.gray400),
        ]),
      ),
    );
  }

  Widget _buildStats() {
    final stats = [('22', 'Crops'), ('RF+XGB', 'Ensemble'), ('NASA', 'SMAP'), ('LSTM', 'NDVI AI')];
    return Row(children: stats.asMap().entries.map((e) => Expanded(child: Container(
      margin: EdgeInsets.only(right: e.key < 3 ? 8.0 : 0.0),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: ArdhiColors.gray100)),
      child: Column(children: [
        Text(e.value.$1, style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w800, color: const Color(0xFF2E7D32))),
        Text(e.value.$2, style: GoogleFonts.dmSans(fontSize: 9, color: ArdhiColors.gray600), textAlign: TextAlign.center),
      ]),
    ))).toList());
  }
}
