class IrrigationInput {
  final String station;
  final double temperatureMean;
  final double precip7d;
  final double et07d;
  final double humidity;
  final double availableWaterCapacity;
  final double cumWaterDeficit7d;
  final double kc;
  final double radiation;
  final int dayofyear;
  final double soilPlantRatio;
  final double tempMeanLag1;
  final double precipLag1;
  final double kcLag1;
  final int cropOlives;
  final int month;

  IrrigationInput({
    required this.station,
    required this.temperatureMean,
    required this.precip7d,
    required this.et07d,
    required this.humidity,
    required this.availableWaterCapacity,
    required this.cumWaterDeficit7d,
    this.kc = 0.75,
    this.radiation = 12.0,
    this.dayofyear = 180,
    this.soilPlantRatio = 0.42,
    this.tempMeanLag1 = 0.0,
    this.precipLag1 = 0.0,
    this.kcLag1 = 0.75,
    this.cropOlives = 1,
    this.month = 6,
  });

  Map<String, dynamic> toJson() => {
        'station': station,
        'temperature_mean': temperatureMean,
        'precip_7d': precip7d,
        'ET0_7d': et07d,
        'humidity': humidity,
        'available_water_capacity': availableWaterCapacity,
        'cum_water_deficit_7d': cumWaterDeficit7d,
        'Kc': kc,
        'radiation': radiation,
        'dayofyear': dayofyear,
        'soil_plant_ratio': soilPlantRatio,
        'temp_mean_lag1': tempMeanLag1,
        'precip_lag1': precipLag1,
        'Kc_lag1': kcLag1,
        'crop_olives': cropOlives,
        'month': month,
      };
}

class IrrigationMLResult {
  final double prob;
  final double deficit;
  final double awc;
  final double precip;
  final bool consensusIrrigate;
  final String consensusUrgency;
  final String consensusLiters;

  IrrigationMLResult({
    required this.prob,
    required this.deficit,
    required this.awc,
    required this.precip,
    required this.consensusIrrigate,
    required this.consensusUrgency,
    required this.consensusLiters,
  });

  factory IrrigationMLResult.fromJson(Map<String, dynamic> json) =>
      IrrigationMLResult(
        prob: (json['prob'] as num).toDouble(),
        deficit: (json['deficit'] as num).toDouble(),
        awc: (json['awc'] as num).toDouble(),
        precip: (json['precip'] as num).toDouble(),
        consensusIrrigate: json['consensus_irrigate'] as bool,
        consensusUrgency: json['consensus_urgency'] as String,
        consensusLiters: json['consensus_liters'] as String,
      );
}

class IrrigationResult {
  final String status;
  final String station;
  final String timestamp;
  final IrrigationMLResult ml;
  final String decision;

  IrrigationResult({
    required this.status,
    required this.station,
    required this.timestamp,
    required this.ml,
    required this.decision,
  });

  factory IrrigationResult.fromJson(Map<String, dynamic> json) =>
      IrrigationResult(
        status: json['status'] as String,
        station: json['station'] as String,
        timestamp: json['timestamp'] as String,
        ml: IrrigationMLResult.fromJson(json['ml'] as Map<String, dynamic>),
        decision: json['decision'] as String,
      );
}
