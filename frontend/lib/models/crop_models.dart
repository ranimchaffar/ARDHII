class ZoneInput {
  final int zoneId;
  double nitrogen;
  double phosphorus;
  double potassium;
  double temperature;
  double humidity;
  double ph;
  double rainfall;
  double? areaHectares;

  ZoneInput({
    required this.zoneId,
    this.nitrogen = 60,
    this.phosphorus = 50,
    this.potassium = 40,
    this.temperature = 25,
    this.humidity = 65,
    this.ph = 6.5,
    this.rainfall = 100,
    this.areaHectares,
  });

  Map<String, dynamic> toJson() => {
        'zone_id': zoneId,
        'nitrogen': nitrogen,
        'phosphorus': phosphorus,
        'potassium': potassium,
        'temperature': temperature,
        'humidity': humidity,
        'ph': ph,
        'rainfall': rainfall,
        if (areaHectares != null) 'area_hectares': areaHectares,
      };

  ZoneInput copyWith({
    double? nitrogen,
    double? phosphorus,
    double? potassium,
    double? temperature,
    double? humidity,
    double? ph,
    double? rainfall,
    double? areaHectares,
  }) {
    return ZoneInput(
      zoneId: zoneId,
      nitrogen: nitrogen ?? this.nitrogen,
      phosphorus: phosphorus ?? this.phosphorus,
      potassium: potassium ?? this.potassium,
      temperature: temperature ?? this.temperature,
      humidity: humidity ?? this.humidity,
      ph: ph ?? this.ph,
      rainfall: rainfall ?? this.rainfall,
      areaHectares: areaHectares ?? this.areaHectares,
    );
  }
}

class CropRecommendation {
  final int zoneId;
  final String crop;
  final double confidence;
  final Map<String, double> probabilities;
  final String rationale;
  final List<String> topFactors;

  CropRecommendation({
    required this.zoneId,
    required this.crop,
    required this.confidence,
    required this.probabilities,
    required this.rationale,
    required this.topFactors,
  });

  factory CropRecommendation.fromJson(Map<String, dynamic> json) {
    return CropRecommendation(
      zoneId: json['zone_id'],
      crop: json['crop'],
      confidence: (json['confidence'] as num).toDouble(),
      probabilities: Map<String, double>.from(
        (json['probabilities'] as Map).map(
          (k, v) => MapEntry(k as String, (v as num).toDouble()),
        ),
      ),
      rationale: json['rationale'],
      topFactors: List<String>.from(json['top_factors']),
    );
  }
}

class CropPlanningResult {
  final String fieldName;
  final int totalZones;
  final List<CropRecommendation> recommendations;
  final String summary;

  CropPlanningResult({
    required this.fieldName,
    required this.totalZones,
    required this.recommendations,
    required this.summary,
  });

  factory CropPlanningResult.fromJson(Map<String, dynamic> json) {
    return CropPlanningResult(
      fieldName: json['field_name'],
      totalZones: json['total_zones'],
      recommendations: (json['recommendations'] as List)
          .map((r) => CropRecommendation.fromJson(r))
          .toList(),
      summary: json['summary'],
    );
  }
}
