import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../theme/app_theme.dart';

class CropNdviScreen extends StatefulWidget {
  const CropNdviScreen({super.key});
  @override
  State<CropNdviScreen> createState() => _CropNdviScreenState();
}

class _CropNdviScreenState extends State<CropNdviScreen> {
  static const String _base = 'http://10.0.2.2:8000';
  bool _loading = false;
  Map<String, dynamic>? _data;
  String _error = '';
  double _lat = 34.0, _lon = 9.5;
  final _latCtrl = TextEditingController(text: '34.0');
  final _lonCtrl = TextEditingController(text: '9.5');

  @override
  void dispose() { _latCtrl.dispose(); _lonCtrl.dispose(); super.dispose(); }

  Future<void> _fetch() async {
    setState(() { _loading = true; _error = ''; _data = null; });
    try {
      final uri = Uri.parse('$_base/crop/ndvi?lat=$_lat&lon=$_lon');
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
      appBar: AppBar(title: const Text('NDVI Vegetation AI'), leading: const BackButton()),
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
              icon: _loading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : const Icon(Icons.eco),
              label: Text(_loading ? 'Analyzing...' : '🌿 Get NDVI Forecast',
                  style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32), foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFFEEFEE), borderRadius: BorderRadius.circular(10)),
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
        gradient: const LinearGradient(colors: [Color(0xFF1B5E20), Color(0xFF388E3C)]),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('🌿 NDVI Vegetation AI', style: GoogleFonts.dmSerifDisplay(fontSize: 20, color: Colors.white)),
        const SizedBox(height: 6),
        Text('LSTM neural network forecasts vegetation health\nfrom satellite data for any location in Tunisia.',
            style: GoogleFonts.dmSans(fontSize: 12, color: Colors.white70, height: 1.4)),
      ]),
    );
  }

  Widget _buildLocationInput() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray200)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Farm Location', style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: ArdhiColors.gray800)),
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
        const SizedBox(height: 6),
        Wrap(spacing: 8, children: [
          _quickLoc('Tunis', 36.8, 10.18),
          _quickLoc('Sfax', 34.74, 10.76),
          _quickLoc('Kairouan', 35.68, 10.10),
          _quickLoc('Gafsa', 34.43, 8.78),
        ]),
      ]),
    );
  }

  Widget _quickLoc(String name, double lat, double lon) {
    return GestureDetector(
      onTap: () {
        setState(() { _lat = lat; _lon = lon; _latCtrl.text = lat.toString(); _lonCtrl.text = lon.toString(); });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF2E7D32).withOpacity(0.3))),
        child: Text(name, style: GoogleFonts.dmSans(fontSize: 11, color: const Color(0xFF2E7D32), fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _buildResults() {
    final ndvi = (_data!['ndvi'] as num).toDouble();
    final rec = _data!['recommendation'] as Map<String, dynamic>;
    final actions = (rec['actions'] as List).cast<String>();
    final nearLat = (_data!['nearest_lat'] as num).toDouble();
    final nearLon = (_data!['nearest_lon'] as num).toDouble();
    final distKm = (_data!['distance_km'] as num).toDouble();
    final lastDate = _data!['last_date'] as String;
    final color = Color(int.parse(rec['color'].toString().replaceFirst('#', '0xFF')));

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // NDVI value card
      Container(
        width: double.infinity, padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray100)),
        child: Row(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Predicted NDVI', style: GoogleFonts.dmSans(fontSize: 12, color: ArdhiColors.gray600)),
            Text(ndvi.toStringAsFixed(3), style: GoogleFonts.dmSerifDisplay(fontSize: 36, color: color)),
          ]),
          const Spacer(),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('Grid point', style: GoogleFonts.dmSans(fontSize: 11, color: ArdhiColors.gray400)),
            Text('($nearLat, $nearLon)', style: GoogleFonts.dmSans(fontSize: 12, color: ArdhiColors.gray700)),
            Text('${distKm.toStringAsFixed(1)} km away', style: GoogleFonts.dmSans(fontSize: 11, color: ArdhiColors.gray400)),
            Text('Last: $lastDate', style: GoogleFonts.dmSans(fontSize: 10, color: ArdhiColors.gray400)),
          ]),
        ]),
      ),
      const SizedBox(height: 12),
      // NDVI gauge
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray100)),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('0.0 Bare', style: GoogleFonts.dmSans(fontSize: 10, color: ArdhiColors.gray400)),
            Text('0.5 Healthy', style: GoogleFonts.dmSans(fontSize: 10, color: ArdhiColors.gray400)),
            Text('1.0 Dense', style: GoogleFonts.dmSans(fontSize: 10, color: ArdhiColors.gray400)),
          ]),
          const SizedBox(height: 4),
          ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(
            value: ndvi.clamp(0.0, 1.0), minHeight: 16,
            backgroundColor: ArdhiColors.gray100,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          )),
        ]),
      ),
      const SizedBox(height: 12),
      // Recommendation panel
      Container(
        width: double.infinity, padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.06), borderRadius: BorderRadius.circular(12),
          border: Border(left: BorderSide(color: color, width: 5)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${rec['icon']} ${rec['status']}',
              style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w700, color: color)),
          const SizedBox(height: 10),
          ...actions.map((a) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('• ', style: TextStyle(color: Colors.grey)),
              Expanded(child: Text(a, style: GoogleFonts.dmSans(fontSize: 13, color: ArdhiColors.gray800, height: 1.4))),
            ]),
          )),
        ]),
      ),
    ]);
  }
}
