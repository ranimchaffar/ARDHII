import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../theme/app_theme.dart';

class CropSoilMoistureScreen extends StatefulWidget {
  const CropSoilMoistureScreen({super.key});
  @override
  State<CropSoilMoistureScreen> createState() => _CropSoilMoistureScreenState();
}

class _CropSoilMoistureScreenState extends State<CropSoilMoistureScreen> {
  static const String _base = 'http://10.0.2.2:8000';
  bool _loading = false;
  Map<String, dynamic>? _data;
  String _error = '';

  // Tunisia default location
  double _lat = 34.0;
  double _lon = 9.5;
  final _latCtrl = TextEditingController(text: '34.0');
  final _lonCtrl = TextEditingController(text: '9.5');

  @override
  void dispose() { _latCtrl.dispose(); _lonCtrl.dispose(); super.dispose(); }

  Future<void> _fetch() async {
    setState(() { _loading = true; _error = ''; _data = null; });
    try {
      final uri = Uri.parse('$_base/crop/soil-moisture?lat=$_lat&lon=$_lon');
      final res = await http.get(uri).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        setState(() => _data = jsonDecode(res.body) as Map<String, dynamic>);
      } else {
        setState(() => _error = 'Server error ${res.statusCode}');
      }
    } catch (e) {
      setState(() => _error = 'Failed: $e');
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArdhiColors.surface,
      appBar: AppBar(title: const Text('Soil Moisture'), leading: const BackButton()),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 8),
          _buildHeader(),
          const SizedBox(height: 20),
          _buildLocationInput(),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity, height: 48,
            child: ElevatedButton.icon(
              onPressed: _loading ? null : _fetch,
              icon: _loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)) : const Icon(Icons.satellite_alt),
              label: Text(_loading ? 'Fetching...' : '📡 Fetch Soil Moisture Now',
                  style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0077A8), foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFFEEFEE), borderRadius: BorderRadius.circular(10)),
              child: Text('⚠️ $_error', style: GoogleFonts.dmSans(fontSize: 13, color: const Color(0xFF992C2C)))),
          ],
          if (_data != null) ...[
            const SizedBox(height: 20),
            _buildResults(),
          ],
        ]),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF0077A8), Color(0xFF00A8CC)]),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('💧 Soil Moisture Sensor', style: GoogleFonts.dmSerifDisplay(fontSize: 20, color: Colors.white)),
        const SizedBox(height: 6),
        Text('Real-time data from NASA SMAP satellite via OpenMeteo.\nNo API key or sensor required.',
            style: GoogleFonts.dmSans(fontSize: 12, color: Colors.white70, height: 1.4)),
      ]),
    );
  }

  Widget _buildLocationInput() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray200)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Location', style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: ArdhiColors.gray800)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextField(
            controller: _latCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            decoration: const InputDecoration(labelText: 'Latitude', border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
            onChanged: (v) => _lat = double.tryParse(v) ?? _lat,
          )),
          const SizedBox(width: 10),
          Expanded(child: TextField(
            controller: _lonCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            decoration: const InputDecoration(labelText: 'Longitude', border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
            onChanged: (v) => _lon = double.tryParse(v) ?? _lon,
          )),
        ]),
        const SizedBox(height: 8),
        Text('Tunisia default: 34.0, 9.5 · Tunis: 36.8, 10.18 · Sfax: 34.74, 10.76',
            style: GoogleFonts.dmSans(fontSize: 10, color: ArdhiColors.gray400)),
      ]),
    );
  }

  Widget _buildResults() {
    final surfacePct = (_data!['surface_pct'] as num).toDouble();
    final deepPct = (_data!['deep_pct'] as num).toDouble();
    final surfaceStatus = _data!['surface_status'] as Map<String, dynamic>;
    final deepStatus = _data!['deep_status'] as Map<String, dynamic>;
    final source = _data!['source'] as String;
    final isLive = _data!['status'] == 'live';

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: isLive ? const Color(0xFF2E7D32) : ArdhiColors.amber400, borderRadius: BorderRadius.circular(8)),
          child: Text(isLive ? '🟢 Live' : '⚠️ Fallback',
              style: GoogleFonts.dmSans(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600))),
        const SizedBox(width: 8),
        Expanded(child: Text(source, style: GoogleFonts.dmSans(fontSize: 11, color: ArdhiColors.gray400))),
      ]),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: _moistureCard('Surface (0–7cm)', surfacePct, surfaceStatus)),
        const SizedBox(width: 12),
        Expanded(child: _moistureCard('Deep (7–28cm)', deepPct, deepStatus)),
      ]),
      const SizedBox(height: 16),
      _buildAlert(surfacePct),
      const SizedBox(height: 16),
      _buildBars(surfacePct, deepPct, surfaceStatus, deepStatus),
    ]);
  }

  Widget _moistureCard(String label, double pct, Map<String, dynamic> status) {
    final color = Color(int.parse(status['color'].toString().replaceFirst('#', '0xFF')));
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray100)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: GoogleFonts.dmSans(fontSize: 11, color: ArdhiColors.gray600)),
        const SizedBox(height: 6),
        Text('${pct.toStringAsFixed(1)}%',
            style: GoogleFonts.dmSans(fontSize: 24, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 6),
        Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(6)),
          child: Text(status['label'] as String,
              style: GoogleFonts.dmSans(fontSize: 10, color: color, fontWeight: FontWeight.w600))),
      ]),
    );
  }

  Widget _buildAlert(double pct) {
    if (pct < 20) {
      return _alertBox('⚠️ Critical: Surface soil is very dry. Irrigate immediately — crops risk water stress within 24 hours.', const Color(0xFFE53935));
    } else if (pct < 35) {
      return _alertBox('⚡ Attention: Moisture is below optimal. Consider irrigation in the next 1–2 days.', ArdhiColors.amber400);
    } else if (pct > 65) {
      return _alertBox('💧 High moisture detected. Avoid irrigation — waterlogging can damage roots.', const Color(0xFF1565C0));
    } else {
      return _alertBox('✅ Soil moisture is in the optimal range. No irrigation needed right now.', const Color(0xFF2E7D32));
    }
  }

  Widget _alertBox(String msg, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(10), border: Border(left: BorderSide(color: color, width: 4))),
      child: Text(msg, style: GoogleFonts.dmSans(fontSize: 13, color: color, height: 1.4, fontWeight: FontWeight.w500)),
    );
  }

  Widget _buildBars(double surf, double deep, Map surfStatus, Map deepStatus) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray100)),
      child: Column(children: [
        _bar('Surface (0–7cm)', surf, surfStatus),
        const SizedBox(height: 12),
        _bar('Deep (7–28cm)', deep, deepStatus),
      ]),
    );
  }

  Widget _bar(String label, double pct, Map status) {
    final color = Color(int.parse(status['color'].toString().replaceFirst('#', '0xFF')));
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: GoogleFonts.dmSans(fontSize: 12, color: ArdhiColors.gray700)),
        Text('${pct.toStringAsFixed(1)}%', style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
      ]),
      const SizedBox(height: 6),
      ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(
        value: (pct / 100).clamp(0.0, 1.0), minHeight: 10,
        backgroundColor: ArdhiColors.gray100,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      )),
    ]);
  }
}
