import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../theme/app_theme.dart';

class CropMapScreen extends StatefulWidget {
  const CropMapScreen({super.key});
  @override
  State<CropMapScreen> createState() => _CropMapScreenState();
}

class _CropMapScreenState extends State<CropMapScreen> {
  static const String _base = 'http://10.0.2.2:8000';

  // Farm location
  double _lat = 34.0, _lon = 9.5;
  final _latCtrl = TextEditingController(text: '34.0');
  final _lonCtrl = TextEditingController(text: '9.5');

  // Farm size (degrees)
  double _sizeKm = 1.0;

  // Segments
  int _numSegments = 3;

  // NPK per segment
  late List<Map<String, double>> _npk;

  // Results
  bool _loading = false;
  Map<String, dynamic>? _weather;
  Map<String, dynamic>? _moisture;
  List<Map<String, dynamic>>? _results;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _npk = List.generate(6, (_) => {'n': 78.0, 'p': 48.0, 'k': 20.0});
  }

  @override
  void dispose() { _latCtrl.dispose(); _lonCtrl.dispose(); super.dispose(); }

  Future<void> _analyze() async {
    setState(() { _loading = true; _error = ''; _results = null; });
    try {
      // Fetch weather
      final wRes = await http.get(Uri.parse('$_base/crop/weather?lat=$_lat&lon=$_lon')).timeout(const Duration(seconds: 10));
      final weather = wRes.statusCode == 200 ? jsonDecode(wRes.body) as Map<String, dynamic> : {'temperature': 23.5, 'humidity': 62, 'precipitation': 78.0, 'ph': 6.5};

      // Fetch soil moisture
      final mRes = await http.get(Uri.parse('$_base/crop/soil-moisture?lat=$_lat&lon=$_lon')).timeout(const Duration(seconds: 10));
      final moisture = mRes.statusCode == 200 ? jsonDecode(mRes.body) as Map<String, dynamic> : {'surface_pct': 38.0, 'surface_raw': 0.38};

      // Build zones
      final surfaceRaw = (moisture['surface_raw'] as num).toDouble();
      final rainfall = ((weather['precipitation'] as num).toDouble() + surfaceRaw * 250) / 2;
      final rainfallClamped = rainfall.clamp(0.0, 299.0);
      final ph = (weather['ph'] as num).toDouble();
      final temp = (weather['temperature'] as num).toDouble();
      final humidity = (weather['humidity'] as num).toDouble();

      final zones = List.generate(_numSegments, (i) => {
        'zone_id': i + 1,
        'nitrogen': _npk[i]['n']!,
        'phosphorus': _npk[i]['p']!,
        'potassium': _npk[i]['k']!,
        'temperature': temp,
        'humidity': humidity,
        'ph': ph,
        'rainfall': rainfallClamped,
      });

      final recRes = await http.post(
        Uri.parse('$_base/crop/recommend'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'field_name': 'My Farm', 'zones': zones}),
      ).timeout(const Duration(seconds: 30));

      if (recRes.statusCode != 200) {
        setState(() => _error = 'Recommendation error ${recRes.statusCode}');
        setState(() => _loading = false);
        return;
      }

      final recData = jsonDecode(recRes.body) as Map<String, dynamic>;
      final recs = (recData['recommendations'] as List).cast<Map<String, dynamic>>();

      setState(() {
        _weather = weather;
        _moisture = moisture;
        _results = recs;
      });
    } catch (e) {
      setState(() => _error = 'Failed: $e');
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArdhiColors.surface,
      appBar: AppBar(title: const Text('Farm Segmentation'), leading: const BackButton()),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 8),
          _buildHeader(),
          const SizedBox(height: 20),
          _section('1. Farm Location'),
          _buildLocationInput(),
          const SizedBox(height: 16),
          _section('2. Number of Zones'),
          _buildZoneSlider(),
          const SizedBox(height: 16),
          _section('3. NPK per Zone'),
          _buildNpkInputs(),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity, height: 52,
            child: ElevatedButton.icon(
              onPressed: _loading ? null : _analyze,
              icon: _loading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : const Icon(Icons.agriculture),
              label: Text(_loading ? 'Analyzing farm...' : '🚀 Analyze & Recommend',
                  style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1B5E20), foregroundColor: Colors.white,
                disabledBackgroundColor: ArdhiColors.gray200,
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
          if (_weather != null) ...[
            const SizedBox(height: 20),
            _buildWeatherBand(),
          ],
          if (_results != null) ...[
            const SizedBox(height: 20),
            _buildSegmentMap(),
            const SizedBox(height: 16),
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
        Text('🗺️ Farm Segmentation', style: GoogleFonts.dmSerifDisplay(fontSize: 20, color: Colors.white)),
        const SizedBox(height: 6),
        Text('Divide your farm into zones, fetch live weather & soil data,\nget AI crop recommendations per zone.',
            style: GoogleFonts.dmSans(fontSize: 12, color: Colors.white70, height: 1.4)),
      ]),
    );
  }

  Widget _section(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(label, style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: ArdhiColors.gray800)),
  );

  Widget _buildLocationInput() {
    final locations = [('Tunis', 36.8, 10.18), ('Sfax', 34.74, 10.76), ('Kairouan', 35.68, 10.10), ('Gafsa', 34.43, 8.78)];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray200)),
      child: Column(children: [
        Row(children: [
          Expanded(child: TextField(controller: _latCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            decoration: const InputDecoration(labelText: 'Latitude', border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
            onChanged: (v) => _lat = double.tryParse(v) ?? _lat)),
          const SizedBox(width: 10),
          Expanded(child: TextField(controller: _lonCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            decoration: const InputDecoration(labelText: 'Longitude', border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
            onChanged: (v) => _lon = double.tryParse(v) ?? _lon)),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 4, children: locations.map((l) => GestureDetector(
          onTap: () => setState(() {
            _lat = l.$2; _lon = l.$3;
            _latCtrl.text = l.$2.toString(); _lonCtrl.text = l.$3.toString();
          }),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(12)),
            child: Text(l.$1, style: GoogleFonts.dmSans(fontSize: 11, color: const Color(0xFF2E7D32), fontWeight: FontWeight.w600)),
          ),
        )).toList()),
      ]),
    );
  }

  Widget _buildZoneSlider() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray200)),
      child: Row(children: [
        Expanded(child: Slider(value: _numSegments.toDouble(), min: 2, max: 6, divisions: 4,
          activeColor: const Color(0xFF1B5E20),
          onChanged: (v) => setState(() => _numSegments = v.toInt()))),
        Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: const Color(0xFF1B5E20), borderRadius: BorderRadius.circular(8)),
          child: Text('$_numSegments zones', style: GoogleFonts.dmSans(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600))),
      ]),
    );
  }

  Widget _buildNpkInputs() {
    return Column(children: List.generate(_numSegments, (i) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: ArdhiColors.gray200)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Zone ${i + 1}', style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: ArdhiColors.gray800)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _npkSlider('N', _npk[i]['n']!, 0, 140, (v) => setState(() => _npk[i]['n'] = v))),
            const SizedBox(width: 8),
            Expanded(child: _npkSlider('P', _npk[i]['p']!, 0, 145, (v) => setState(() => _npk[i]['p'] = v))),
            const SizedBox(width: 8),
            Expanded(child: _npkSlider('K', _npk[i]['k']!, 0, 205, (v) => setState(() => _npk[i]['k'] = v))),
          ]),
        ]),
      );
    }));
  }

  Widget _npkSlider(String label, double value, double min, double max, void Function(double) onChanged) {
    return Column(children: [
      Text('$label: ${value.toInt()}', style: GoogleFonts.dmSans(fontSize: 11, color: ArdhiColors.gray700)),
      Slider(value: value, min: min, max: max, divisions: ((max - min) / 5).toInt(),
        activeColor: const Color(0xFF1B5E20), onChanged: onChanged),
    ]);
  }

  Widget _buildWeatherBand() {
    final t = _weather!['temperature'];
    final h = _weather!['humidity'];
    final r = _weather!['precipitation'];
    final ph = _weather!['ph'];
    final surfPct = (_moisture?['surface_pct'] as num?)?.toDouble() ?? 38.0;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFFE3F2FD), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFF1565C0).withOpacity(0.3))),
      child: Text('🌤️ Weather: ${t}°C | ${h}% humidity | Rain ~${r}mm | pH: $ph | Soil moisture: ${surfPct.toStringAsFixed(1)}%',
          style: GoogleFonts.dmSans(fontSize: 12, color: const Color(0xFF1565C0), height: 1.4)),
    );
  }

  Widget _buildSegmentMap() {
    final colors = ['#2E7D32', '#FBC02D', '#E65100', '#1565C0', '#6A1B9A', '#880E4F'];
    return Container(
      height: 120,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray200)),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: List.generate(_numSegments, (i) {
          final color = Color(int.parse(colors[i % colors.length].replaceFirst('#', '0xFF')));
          final crop = _results != null && i < _results!.length ? _results![i]['crop'] as String : '?';
          return Expanded(child: Container(
            color: color.withOpacity(0.7),
            alignment: Alignment.center,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('Zone ${i+1}', style: GoogleFonts.dmSans(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w700)),
              Text(crop, style: GoogleFonts.dmSans(fontSize: 9, color: Colors.white), textAlign: TextAlign.center),
            ]),
          ));
        }),
      ),
    );
  }

  Widget _buildResults() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Recommended Crop per Zone', style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600, color: ArdhiColors.gray900)),
      const SizedBox(height: 10),
      ..._results!.asMap().entries.map((e) {
        final i = e.key;
        final r = e.value;
        final conf = ((r['confidence'] as num).toDouble() * 100);
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: ArdhiColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: ArdhiColors.gray100)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 10, height: 10, decoration: const BoxDecoration(color: Color(0xFF2E7D32), shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Text('Zone ${i+1}', style: GoogleFonts.dmSans(fontSize: 12, color: ArdhiColors.gray600)),
              const Spacer(),
              Text('${conf.toStringAsFixed(1)}%', style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF2E7D32))),
            ]),
            const SizedBox(height: 6),
            Text(r['crop'] as String, style: GoogleFonts.dmSans(fontSize: 18, fontWeight: FontWeight.w700, color: ArdhiColors.gray900)),
            const SizedBox(height: 6),
            ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(
              value: conf / 100, minHeight: 6,
              backgroundColor: ArdhiColors.gray100,
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF2E7D32)),
            )),
            if ((r['rationale'] as String?)?.isNotEmpty == true) ...[
              const SizedBox(height: 8),
              Text(r['rationale'] as String, style: GoogleFonts.dmSans(fontSize: 12, color: ArdhiColors.gray600, height: 1.4)),
            ],
          ]),
        );
      }),
    ]);
  }
}
