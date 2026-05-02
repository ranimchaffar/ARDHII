import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/crop_provider.dart';
import '../models/crop_models.dart';
import 'result_screen.dart';

class ZoneInputScreen extends StatefulWidget {
  const ZoneInputScreen({super.key});

  @override
  State<ZoneInputScreen> createState() => _ZoneInputScreenState();
}

class _ZoneInputScreenState extends State<ZoneInputScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    final provider = context.read<CropProvider>();
    _tabController = TabController(
      length: provider.zones.length,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CropProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          backgroundColor: ArdhiColors.surface,
          appBar: AppBar(
            title: Text(provider.fieldName),
            bottom: TabBar(
              controller: _tabController,
              labelColor: ArdhiColors.primary600,
              unselectedLabelColor: ArdhiColors.gray400,
              indicatorColor: ArdhiColors.primary600,
              indicatorWeight: 2.5,
              labelStyle: GoogleFonts.dmSans(
                  fontSize: 13, fontWeight: FontWeight.w600),
              tabs: provider.zones
                  .map((z) => Tab(text: 'Zone ${z.zoneId}'))
                  .toList(),
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: List.generate(
                    provider.zones.length,
                    (i) => _ZoneForm(
                      zoneIndex: i,
                      zone: provider.zones[i],
                      onUpdate: (updated) =>
                          provider.updateZone(i, updated),
                    ),
                  ),
                ),
              ),
              _buildBottomBar(context, provider),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBottomBar(BuildContext context, CropProvider provider) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      decoration: BoxDecoration(
        color: ArdhiColors.white,
        border: Border(top: BorderSide(color: ArdhiColors.gray100)),
        boxShadow: [
          BoxShadow(
            color: ArdhiColors.gray900.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildStepBadge('1', 'Setup', true),
              _buildStepLine(),
              _buildStepBadge('2', 'Inputs', true),
              _buildStepLine(),
              _buildStepBadge('3', 'Results', false),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: provider.isLoading
                  ? null
                  : () async {
                      await provider.getRecommendations();
                      if (provider.status == CropPlanningStatus.success &&
                          mounted) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const ResultScreen()),
                        );
                      } else if (provider.status == CropPlanningStatus.error &&
                          mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(provider.errorMessage),
                            backgroundColor: Colors.red.shade700,
                          ),
                        );
                      }
                    },
              child: provider.isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : const Text('Get Crop Recommendations'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepBadge(String number, String label, bool completed) {
    return Column(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: completed ? ArdhiColors.primary600 : ArdhiColors.gray100,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: completed
                ? const Icon(Icons.check, size: 14, color: Colors.white)
                : Text(
                    number,
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: ArdhiColors.gray400,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 10,
            color: completed ? ArdhiColors.primary600 : ArdhiColors.gray400,
          ),
        ),
      ],
    );
  }

  Widget _buildStepLine() {
    return Expanded(
      child: Container(
        height: 1.5,
        margin: const EdgeInsets.only(bottom: 18),
        color: ArdhiColors.gray100,
      ),
    );
  }
}

class _ZoneForm extends StatefulWidget {
  final int zoneIndex;
  final ZoneInput zone;
  final ValueChanged<ZoneInput> onUpdate;

  const _ZoneForm({
    required this.zoneIndex,
    required this.zone,
    required this.onUpdate,
  });

  @override
  State<_ZoneForm> createState() => _ZoneFormState();
}

class _ZoneFormState extends State<_ZoneForm> {
  late ZoneInput _zone;

  static const _zoneColors = [
    ArdhiColors.primary600,
    ArdhiColors.teal400,
    Color(0xFFBA7517),
    Color(0xFF185FA5),
    Color(0xFFAA4499),
  ];

  @override
  void initState() {
    super.initState();
    _zone = widget.zone;
  }

  void _update(ZoneInput updated) {
    setState(() => _zone = updated);
    widget.onUpdate(updated);
  }

  @override
  Widget build(BuildContext context) {
    final color = _zoneColors[widget.zoneIndex % _zoneColors.length];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildZoneHeader(color),
          const SizedBox(height: 20),
          _buildSection(
            title: 'SOIL NUTRIENTS',
            icon: '🧪',
            children: [
              _buildSliderRow(
                label: 'Nitrogen (N)',
                unit: 'kg/ha',
                value: _zone.nitrogen,
                min: 0,
                max: 140,
                color: color,
                onChanged: (v) => _update(_zone.copyWith(nitrogen: v)),
              ),
              _buildSliderRow(
                label: 'Phosphorus (P)',
                unit: 'kg/ha',
                value: _zone.phosphorus,
                min: 0,
                max: 145,
                color: color,
                onChanged: (v) => _update(_zone.copyWith(phosphorus: v)),
              ),
              _buildSliderRow(
                label: 'Potassium (K)',
                unit: 'kg/ha',
                value: _zone.potassium,
                min: 0,
                max: 205,
                color: color,
                onChanged: (v) => _update(_zone.copyWith(potassium: v)),
              ),
              _buildSliderRow(
                label: 'Soil pH',
                unit: '',
                value: _zone.ph,
                min: 0,
                max: 14,
                divisions: 140,
                color: color,
                onChanged: (v) => _update(_zone.copyWith(ph: v)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildSection(
            title: 'CLIMATE',
            icon: '🌤',
            children: [
              _buildSliderRow(
                label: 'Temperature',
                unit: '°C',
                value: _zone.temperature,
                min: 0,
                max: 50,
                color: color,
                onChanged: (v) => _update(_zone.copyWith(temperature: v)),
              ),
              _buildSliderRow(
                label: 'Humidity',
                unit: '%',
                value: _zone.humidity,
                min: 0,
                max: 100,
                color: color,
                onChanged: (v) => _update(_zone.copyWith(humidity: v)),
              ),
              _buildSliderRow(
                label: 'Rainfall',
                unit: 'mm',
                value: _zone.rainfall,
                min: 0,
                max: 300,
                color: color,
                onChanged: (v) => _update(_zone.copyWith(rainfall: v)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildSection(
            title: 'FIELD',
            icon: '📐',
            children: [
              _buildSliderRow(
                label: 'Area',
                unit: 'ha',
                value: _zone.areaHectares ?? 1.0,
                min: 0.1,
                max: 50,
                divisions: 499,
                color: color,
                onChanged: (v) => _update(_zone.copyWith(areaHectares: v)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildZoneHeader(Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                'Z${widget.zoneIndex + 1}',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Zone ${widget.zoneIndex + 1}',
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: ArdhiColors.gray900,
                ),
              ),
              Text(
                'Adjust soil and climate parameters',
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  color: ArdhiColors.gray400,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required String icon,
    required List<Widget> children,
  }) {
    return Container(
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
              Text(icon, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                  color: ArdhiColors.gray400,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  Widget _buildSliderRow({
    required String label,
    required String unit,
    required double value,
    required double min,
    required double max,
    required Color color,
    required ValueChanged<double> onChanged,
    int? divisions,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: ArdhiColors.gray700,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${value.toStringAsFixed(unit == '' ? 1 : 0)} $unit',
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: color,
              inactiveTrackColor: color.withOpacity(0.15),
              thumbColor: color,
              overlayColor: color.withOpacity(0.12),
              trackHeight: 3,
              thumbShape:
                  const RoundSliderThumbShape(enabledThumbRadius: 8),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions ?? (max - min).toInt(),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

