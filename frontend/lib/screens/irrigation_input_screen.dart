import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/irrigation_provider.dart';
import '../models/irrigation_models.dart';
import 'irrigation_result_screen.dart';

class IrrigationInputScreen extends StatefulWidget {
  const IrrigationInputScreen({super.key});

  @override
  State<IrrigationInputScreen> createState() => _IrrigationInputScreenState();
}

class _IrrigationInputScreenState extends State<IrrigationInputScreen> {
  final _formKey = GlobalKey<FormState>();

  final _stationCtrl       = TextEditingController(text: 'Tunis');
  final _tempCtrl          = TextEditingController(text: '28.0');
  final _precipCtrl        = TextEditingController(text: '2.0');
  final _et0Ctrl           = TextEditingController(text: '25.0');
  final _humidityCtrl      = TextEditingController(text: '45.0');
  final _awcCtrl           = TextEditingController(text: '0.30');
  final _deficitCtrl       = TextEditingController(text: '15.0');
  final _kcCtrl            = TextEditingController(text: '0.75');
  final _radiationCtrl     = TextEditingController(text: '18.0');
  final _dayofyearCtrl     = TextEditingController(text: '180');
  final _monthCtrl         = TextEditingController(text: '6');

  @override
  void dispose() {
    for (final c in [
      _stationCtrl, _tempCtrl, _precipCtrl, _et0Ctrl, _humidityCtrl,
      _awcCtrl, _deficitCtrl, _kcCtrl, _radiationCtrl, _dayofyearCtrl, _monthCtrl
    ]) { c.dispose(); }
    super.dispose();
  }

  Widget _field(String label, TextEditingController ctrl,
      {TextInputType type = TextInputType.number, String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: ctrl,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          filled: true,
          fillColor: Colors.white,
        ),
        validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final input = IrrigationInput(
      station:                 _stationCtrl.text.trim(),
      temperatureMean:         double.parse(_tempCtrl.text),
      precip7d:                double.parse(_precipCtrl.text),
      et07d:                   double.parse(_et0Ctrl.text),
      humidity:                double.parse(_humidityCtrl.text),
      availableWaterCapacity:  double.parse(_awcCtrl.text),
      cumWaterDeficit7d:       double.parse(_deficitCtrl.text),
      kc:                      double.parse(_kcCtrl.text),
      radiation:               double.parse(_radiationCtrl.text),
      dayofyear:               int.parse(_dayofyearCtrl.text),
      month:                   int.parse(_monthCtrl.text),
    );

    final provider = context.read<IrrigationProvider>();
    await provider.predict(input);

    if (!mounted) return;
    if (provider.state == IrrigationState.success) {
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => const IrrigationResultScreen()));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${provider.errorMessage}'),
            backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<IrrigationProvider>().state == IrrigationState.loading;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F7EE),
      appBar: AppBar(
        title: const Text('Irrigation Analysis',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF2E7D32),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2E7D32), Color(0xFF66BB6A)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.water_drop, color: Colors.white, size: 32),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Enter field conditions to get AI irrigation advice',
                        style: TextStyle(color: Colors.white, fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),

              _sectionTitle('📍 Location'),
              _field('Station / Location Name', _stationCtrl,
                  type: TextInputType.text, hint: 'e.g. Tunis, Sfax'),

              _sectionTitle('🌡 Weather (last 7 days)'),
              _field('Temperature Mean (°C)', _tempCtrl),
              _field('Precipitation 7d (mm)', _precipCtrl,
                  hint: '0 = no rain'),
              _field('ET0 7d — Evapotranspiration (mm)', _et0Ctrl,
                  hint: 'typically 15-40'),
              _field('Humidity (%)', _humidityCtrl, hint: '0–100'),
              _field('Radiation (MJ/m²)', _radiationCtrl, hint: 'typically 6–25'),

              _sectionTitle('🌱 Soil & Crop'),
              _field('Available Water Capacity (0.0–1.0)', _awcCtrl,
                  hint: '0.3 = medium'),
              _field('Cumulative Water Deficit 7d (mm)', _deficitCtrl),
              _field('Crop Coefficient Kc', _kcCtrl,
                  hint: 'olives = 0.75'),

              _sectionTitle('📅 Date'),
              _field('Day of Year (1–365)', _dayofyearCtrl,
                  hint: 'Jan=1, Jun=180, Dec=365'),
              _field('Month (1–12)', _monthCtrl),

              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Get Irrigation Advice',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 4),
        child: Text(title,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Color(0xFF2E7D32))),
      );
}
