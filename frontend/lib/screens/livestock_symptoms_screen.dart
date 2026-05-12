import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/livestock_models.dart';
import '../providers/livestock_provider.dart';
import '../theme/app_theme.dart';
import 'livestock_result_screen.dart';

class LivestockSymptomsScreen extends StatefulWidget {
  const LivestockSymptomsScreen({super.key});

  @override
  State<LivestockSymptomsScreen> createState() =>
      _LivestockSymptomsScreenState();
}

class _LivestockSymptomsScreenState extends State<LivestockSymptomsScreen> {
  late SymptomCase _case;

  final _symptom1Ctrl = TextEditingController();
  final _symptom2Ctrl = TextEditingController();
  final _symptom3Ctrl = TextEditingController();
  final _symptom4Ctrl = TextEditingController();

  static const _animals = ['Dog', 'Cat', 'Cow', 'Chicken'];
  static const _genders = ['Unknown', 'Male', 'Female'];
  static const _durations = [
    '< 1 day',
    '1-3 days',
    '3-7 days',
    '> 1 week',
    'Chronic',
  ];

  @override
  void initState() {
    super.initState();
    _case = SymptomCase();
    _syncControllers();
  }

  void _syncControllers() {
    _symptom1Ctrl.text = _case.symptom1;
    _symptom2Ctrl.text = _case.symptom2;
    _symptom3Ctrl.text = _case.symptom3;
    _symptom4Ctrl.text = _case.symptom4;
  }

  @override
  void dispose() {
    _symptom1Ctrl.dispose();
    _symptom2Ctrl.dispose();
    _symptom3Ctrl.dispose();
    _symptom4Ctrl.dispose();
    super.dispose();
  }

  Future<void> _diagnose() async {
    // Persist controller text into the case object
    _case.symptom1 = _symptom1Ctrl.text.trim();
    _case.symptom2 = _symptom2Ctrl.text.trim();
    _case.symptom3 = _symptom3Ctrl.text.trim();
    _case.symptom4 = _symptom4Ctrl.text.trim();

    final provider = context.read<LivestockProvider>();
    provider.updateCase(_case);
    await provider.diagnoseSymptoms();

    if (!mounted) return;
    if (provider.status == LivestockStatus.success) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LivestockResultScreen()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading =
        context.watch<LivestockProvider>().status == LivestockStatus.loading;

    return Scaffold(
      backgroundColor: ArdhiColors.surface,
      appBar: AppBar(
        title: const Text('Symptom Diagnosis'),
        leading: const BackButton(),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildAnimalDropdown(),
                    const SizedBox(height: 18),
                    _buildBasicGrid(),
                    const SizedBox(height: 18),
                    _buildVitalsSection(),
                    const SizedBox(height: 18),
                    _buildSymptomsSection(),
                    const SizedBox(height: 18),
                    _buildBinaryFlags(),
                    const SizedBox(height: 18),
                    _buildDurationDropdown(),
                  ],
                ),
              ),
            ),
            _buildSubmitBar(loading),
          ],
        ),
      ),
    );
  }

  // ── UI building blocks ───────────────────────────────────────────

  Widget _sectionLabel(String txt) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          txt.toUpperCase(),
          style: GoogleFonts.dmSans(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
            color: ArdhiColors.gray400,
          ),
        ),
      );

  Widget _buildAnimalDropdown() {
    return _Card(
      child: DropdownButtonFormField<String>(
        value: _case.animalType,
        decoration: const InputDecoration(
          labelText: 'Animal type',
          border: InputBorder.none,
        ),
        items: _animals
            .map((a) => DropdownMenuItem(value: a, child: Text(a)))
            .toList(),
        onChanged: (v) => setState(() => _case.animalType = v ?? 'Dog'),
      ),
    );
  }

  Widget _buildBasicGrid() {
    return Row(
      children: [
        Expanded(
          child: _Card(
            child: DropdownButtonFormField<String>(
              value: _case.gender,
              decoration: const InputDecoration(
                labelText: 'Gender',
                border: InputBorder.none,
              ),
              items: _genders
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (v) =>
                  setState(() => _case.gender = v ?? 'Unknown'),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _Card(
            child: TextFormField(
              initialValue: _case.age.toString(),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Age (yrs)',
                border: InputBorder.none,
              ),
              onChanged: (v) =>
                  _case.age = double.tryParse(v) ?? _case.age,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _Card(
            child: TextFormField(
              initialValue: _case.weightKg.toString(),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Weight (kg)',
                border: InputBorder.none,
              ),
              onChanged: (v) =>
                  _case.weightKg = double.tryParse(v) ?? _case.weightKg,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVitalsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Vitals'),
        Row(
          children: [
            Expanded(
              child: _Card(
                child: TextFormField(
                  initialValue: _case.bodyTemperature.toString(),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Body temp (°C)',
                    border: InputBorder.none,
                  ),
                  onChanged: (v) => _case.bodyTemperature =
                      double.tryParse(v) ?? _case.bodyTemperature,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Card(
                child: TextFormField(
                  initialValue: _case.heartRate.toString(),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Heart rate (bpm)',
                    border: InputBorder.none,
                  ),
                  onChanged: (v) =>
                      _case.heartRate = int.tryParse(v) ?? _case.heartRate,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSymptomsSection() {
    Widget field(TextEditingController c, String label) => _Card(
          child: TextField(
            controller: c,
            decoration: InputDecoration(
              labelText: label,
              border: InputBorder.none,
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Reported symptoms'),
        field(_symptom1Ctrl, 'Symptom 1'),
        const SizedBox(height: 8),
        field(_symptom2Ctrl, 'Symptom 2'),
        const SizedBox(height: 8),
        field(_symptom3Ctrl, 'Symptom 3 (optional)'),
        const SizedBox(height: 8),
        field(_symptom4Ctrl, 'Symptom 4 (optional)'),
      ],
    );
  }

  Widget _buildBinaryFlags() {
    final flags = <(String, bool, ValueChanged<bool>)>[
      ('Appetite loss', _case.appetiteLoss, (v) => _case.appetiteLoss = v),
      ('Vomiting', _case.vomiting, (v) => _case.vomiting = v),
      ('Diarrhea', _case.diarrhea, (v) => _case.diarrhea = v),
      ('Coughing', _case.coughing, (v) => _case.coughing = v),
      ('Labored breathing', _case.laboredBreathing,
          (v) => _case.laboredBreathing = v),
      ('Lameness', _case.lameness, (v) => _case.lameness = v),
      ('Skin lesions', _case.skinLesions, (v) => _case.skinLesions = v),
      ('Nasal discharge', _case.nasalDischarge,
          (v) => _case.nasalDischarge = v),
      ('Eye discharge', _case.eyeDischarge, (v) => _case.eyeDischarge = v),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Quick flags'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: flags.map((f) {
            final (label, value, setter) = f;
            return FilterChip(
              label: Text(label),
              selected: value,
              onSelected: (v) {
                setter(v);
                setState(() {});
              },
              selectedColor: ArdhiColors.primary100,
              checkmarkColor: ArdhiColors.primary700,
              backgroundColor: ArdhiColors.white,
              shape: RoundedRectangleBorder(
                side: BorderSide(
                  color: value
                      ? ArdhiColors.primary600
                      : ArdhiColors.gray200,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildDurationDropdown() {
    return _Card(
      child: DropdownButtonFormField<String>(
        value: _case.duration,
        decoration: const InputDecoration(
          labelText: 'Duration',
          border: InputBorder.none,
        ),
        items: _durations
            .map((d) => DropdownMenuItem(value: d, child: Text(d)))
            .toList(),
        onChanged: (v) => setState(() => _case.duration = v ?? '1-3 days'),
      ),
    );
  }

  Widget _buildSubmitBar(bool loading) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: ArdhiColors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: loading ? null : _diagnose,
            style: ElevatedButton.styleFrom(
              backgroundColor: ArdhiColors.primary600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.6,
                    ),
                  )
                : Text(
                    'Diagnose',
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: ArdhiColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ArdhiColors.gray200),
      ),
      child: child,
    );
  }
}
