// Dart classes that mirror the backend's livestock schemas.
// Field names use snake_case in JSON to match the Pydantic models.

class SymptomCase {
  String animalType;
  String breed;
  String gender;
  double age;
  double weightKg;
  double bodyTemperature;
  int heartRate;
  String duration;

  String symptom1;
  String symptom2;
  String symptom3;
  String symptom4;

  bool appetiteLoss;
  bool vomiting;
  bool diarrhea;
  bool coughing;
  bool laboredBreathing;
  bool lameness;
  bool skinLesions;
  bool nasalDischarge;
  bool eyeDischarge;

  String language;
  String model;

  SymptomCase({
    this.animalType = 'Dog',
    this.breed = '',
    this.gender = 'Unknown',
    this.age = 2.0,
    this.weightKg = 10.0,
    this.bodyTemperature = 38.5,
    this.heartRate = 100,
    this.duration = '1-3 days',
    this.symptom1 = '',
    this.symptom2 = '',
    this.symptom3 = '',
    this.symptom4 = '',
    this.appetiteLoss = false,
    this.vomiting = false,
    this.diarrhea = false,
    this.coughing = false,
    this.laboredBreathing = false,
    this.lameness = false,
    this.skinLesions = false,
    this.nasalDischarge = false,
    this.eyeDischarge = false,
    this.language = 'English',
    this.model = 'ensemble',
  });

  Map<String, dynamic> toJson() => {
        'animal_type': animalType,
        'breed': breed,
        'gender': gender,
        'age': age,
        'weight_kg': weightKg,
        'body_temperature': bodyTemperature,
        'heart_rate': heartRate,
        'duration': duration,
        'symptom_1': symptom1,
        'symptom_2': symptom2,
        'symptom_3': symptom3,
        'symptom_4': symptom4,
        'appetite_loss': appetiteLoss,
        'vomiting': vomiting,
        'diarrhea': diarrhea,
        'coughing': coughing,
        'labored_breathing': laboredBreathing,
        'lameness': lameness,
        'skin_lesions': skinLesions,
        'nasal_discharge': nasalDischarge,
        'eye_discharge': eyeDischarge,
        'language': language,
        'model': model,
      };

  /// List of reported symptoms (omits empty strings). Used by triage.
  List<String> reportedSymptoms() => [
        symptom1, symptom2, symptom3, symptom4,
        if (appetiteLoss) 'Appetite loss',
        if (vomiting) 'Vomiting',
        if (diarrhea) 'Diarrhea',
        if (coughing) 'Coughing',
        if (laboredBreathing) 'Labored breathing',
        if (lameness) 'Lameness',
        if (skinLesions) 'Skin lesions',
        if (nasalDischarge) 'Nasal discharge',
        if (eyeDischarge) 'Eye discharge',
      ].where((s) => s.trim().isNotEmpty).toList();
}

class TopKItem {
  final String label;
  final double confidence;
  TopKItem({required this.label, required this.confidence});

  factory TopKItem.fromSymptom(Map<String, dynamic> j) => TopKItem(
        label: j['disease'] as String,
        confidence: (j['confidence'] as num).toDouble(),
      );

  factory TopKItem.fromImage(Map<String, dynamic> j) => TopKItem(
        label: j['disease_group'] as String,
        confidence: (j['confidence'] as num).toDouble(),
      );
}

/// Unified result for both symptom-based and image-based diagnosis.
class LivestockDiagnosis {
  final String label;
  final double confidence;
  final List<TopKItem> topK;
  final String whatsappUrl;
  final int inferenceTimeMs;
  final String mode;        // 'symptoms' | 'image'
  final String? modelUsed;

  LivestockDiagnosis({
    required this.label,
    required this.confidence,
    required this.topK,
    required this.whatsappUrl,
    required this.inferenceTimeMs,
    required this.mode,
    this.modelUsed,
  });

  factory LivestockDiagnosis.fromSymptomJson(Map<String, dynamic> j) =>
      LivestockDiagnosis(
        label: j['disease'] as String,
        confidence: (j['confidence'] as num).toDouble(),
        topK: (j['top_k'] as List)
            .map((e) => TopKItem.fromSymptom(e as Map<String, dynamic>))
            .toList(),
        whatsappUrl: j['whatsapp_url'] as String,
        inferenceTimeMs: (j['inference_time_ms'] as num).toInt(),
        mode: 'symptoms',
        modelUsed: j['model'] as String?,
      );

  factory LivestockDiagnosis.fromImageJson(Map<String, dynamic> j) =>
      LivestockDiagnosis(
        label: j['disease_group'] as String,
        confidence: (j['confidence'] as num).toDouble(),
        topK: (j['top_k'] as List)
            .map((e) => TopKItem.fromImage(e as Map<String, dynamic>))
            .toList(),
        whatsappUrl: j['whatsapp_url'] as String,
        inferenceTimeMs: (j['inference_time_ms'] as num).toInt(),
        mode: 'image',
      );
}

/// One message in the chatbot conversation.
class ChatMessage {
  final String role; // 'user' or 'assistant'
  final String content;
  ChatMessage({required this.role, required this.content});

  Map<String, dynamic> toJson() => {'role': role, 'content': content};

  factory ChatMessage.fromJson(Map<String, dynamic> j) =>
      ChatMessage(role: j['role'] as String, content: j['content'] as String);

  bool get isUser => role == 'user';
}
