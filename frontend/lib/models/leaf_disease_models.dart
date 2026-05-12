/// Dart classes mirroring the leaf disease backend schemas.

class LeafDiagnosis {
  final String disease;
  final String diseaseDisplay;
  final double confidence;
  final double infectionPct;
  final double unetConfidence;
  final String triage;
  final int inferenceTimeMs;

  LeafDiagnosis({
    required this.disease,
    required this.diseaseDisplay,
    required this.confidence,
    required this.infectionPct,
    required this.unetConfidence,
    required this.triage,
    required this.inferenceTimeMs,
  });

  factory LeafDiagnosis.fromJson(Map<String, dynamic> j) => LeafDiagnosis(
        disease: j['disease'] as String,
        diseaseDisplay: j['disease_display'] as String,
        confidence: (j['confidence'] as num).toDouble(),
        infectionPct: (j['infection_pct'] as num).toDouble(),
        unetConfidence: (j['unet_confidence'] as num).toDouble(),
        triage: (j['triage'] as String?) ?? '',
        inferenceTimeMs: (j['inference_time_ms'] as num).toInt(),
      );

  bool get isHealthy =>
      disease.toLowerCase().contains('healthy');

  String get severityLabel {
    if (isHealthy) return 'Healthy';
    if (infectionPct > 40) return 'Severe';
    if (infectionPct > 15) return 'Moderate';
    return 'Mild';
  }
}

class LeafChatMessage {
  final String role;
  final String content;
  LeafChatMessage({required this.role, required this.content});
  bool get isUser => role == 'user';
  Map<String, dynamic> toJson() => {'role': role, 'content': content};
}
