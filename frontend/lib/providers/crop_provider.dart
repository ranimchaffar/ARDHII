import 'package:flutter/material.dart';
import '../models/crop_models.dart';
import '../services/api_service.dart';

enum CropPlanningStatus { idle, loading, success, error }

class CropProvider extends ChangeNotifier {
  String _fieldName = 'My Field';
  int _zoneCount = 2;
  List<ZoneInput> _zones = [];
  CropPlanningResult? _result;
  CropPlanningStatus _status = CropPlanningStatus.idle;
  String _errorMessage = '';

  String get fieldName => _fieldName;
  int get zoneCount => _zoneCount;
  List<ZoneInput> get zones => _zones;
  CropPlanningResult? get result => _result;
  CropPlanningStatus get status => _status;
  String get errorMessage => _errorMessage;
  bool get isLoading => _status == CropPlanningStatus.loading;

  void setFieldName(String name) {
    _fieldName = name;
    notifyListeners();
  }

  void initZones(int count) {
    _zoneCount = count;
    _zones = List.generate(
      count,
      (i) => ZoneInput(zoneId: i + 1),
    );
    notifyListeners();
  }

  void updateZone(int index, ZoneInput updated) {
    if (index >= 0 && index < _zones.length) {
      _zones[index] = updated;
      notifyListeners();
    }
  }

  Future<void> getRecommendations() async {
    if (_zones.isEmpty) return;
    _status = CropPlanningStatus.loading;
    _errorMessage = '';
    notifyListeners();

    try {
      final result = await ApiService.recommendCrops(
        fieldName: _fieldName,
        zones: _zones,
      );
      _result = result;
      _status = CropPlanningStatus.success;
    } catch (e) {
      _errorMessage = e.toString();
      _status = CropPlanningStatus.error;
    }
    notifyListeners();
  }

  void reset() {
    _fieldName = 'My Field';
    _zoneCount = 2;
    _zones = [];
    _result = null;
    _status = CropPlanningStatus.idle;
    _errorMessage = '';
    notifyListeners();
  }
}
