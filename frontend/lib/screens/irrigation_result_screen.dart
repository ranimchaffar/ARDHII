import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/irrigation_provider.dart';
import '../models/irrigation_models.dart';

class IrrigationResultScreen extends StatelessWidget {
  const IrrigationResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final result = context.watch<IrrigationProvider>().result;
    if (result == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final irrigate = result.ml.consensusIrrigate;
    final urgency  = result.ml.consensusUrgency;

    final Color headerColor = irrigate
        ? (urgency == 'critical'
            ? const Color(0xFFB71C1C)
            : urgency == 'moderate'
                ? const Color(0xFFE65100)
                : const Color(0xFF2E7D32))
        : const Color(0xFF1565C0);

    final String headerIcon  = irrigate ? '💧' : '✅';
    final String headerTitle = irrigate ? 'IRRIGATE' : 'NO IRRIGATION NEEDED';
    final String urgencyLabel = irrigate
        ? urgency[0].toUpperCase() + urgency.substring(1)
        : 'None';

    return Scaffold(
      backgroundColor: const Color(0xFFF0F7EE),
      appBar: AppBar(
        title: const Text('Irrigation Result',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF2E7D32),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Decision banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: headerColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(headerIcon, style: const TextStyle(fontSize: 48)),
                  const SizedBox(height: 8),
                  Text(headerTitle,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold)),
                  if (irrigate && result.ml.consensusLiters.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(result.ml.consensusLiters,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 14)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // AI Advice card
            _card(
              title: '🤖 AI Advice (Tunisian)',
              child: Text(
                result.decision,
                style: const TextStyle(fontSize: 15, height: 1.5),
              ),
            ),
            const SizedBox(height: 12),

            // Stats card
            _card(
              title: '📊 Analysis Details',
              child: Column(
                children: [
                  _statRow('Station', result.station),
                  _statRow('ML Probability',
                      '${(result.ml.prob * 100).toStringAsFixed(1)}%'),
                  _statRow('Water Deficit',
                      '${result.ml.deficit.toStringAsFixed(1)} mm'),
                  _statRow('Soil Water (AWC)',
                      '${(result.ml.awc * 100).toStringAsFixed(0)}%'),
                  _statRow('Precipitation 7d',
                      '${result.ml.precip.toStringAsFixed(1)} mm'),
                  _statRow('Urgency', urgencyLabel),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Back button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  context.read<IrrigationProvider>().reset();
                  Navigator.popUntil(context, (r) => r.isFirst || 
                      r.settings.name == '/irrigation');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('New Analysis',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _card({required String title, required Widget child}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.07),
                blurRadius: 8,
                offset: const Offset(0, 3))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Color(0xFF2E7D32))),
            const Divider(height: 16),
            child,
          ],
        ),
      );

  Widget _statRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(color: Colors.black54, fontSize: 13)),
            Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        ),
      );
}
