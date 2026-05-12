import 'package:flutter/foundation.dart';
import '../models/irrigation_models.dart';
import '../services/irrigation_api_service.dart';

enum IrrigationState { idle, loading, success, error }

class IrrigationProvider extends ChangeNotifier {
  IrrigationState _state = IrrigationState.idle;
  IrrigationResult? _result;
  String _errorMessage = '';

  IrrigationState get state => _state;
  IrrigationResult? get result => _result;
  String get errorMessage => _errorMessage;

  Future<void> predict(IrrigationInput input) async {
    _state = IrrigationState.loading;
    _errorMessage = '';
    notifyListeners();
    try {
      _result = await IrrigationApiService.predict(input);
      _state = IrrigationState.success;
    } catch (e) {
      _errorMessage = e.toString();
      _state = IrrigationState.error;
    }
    notifyListeners();
  }

  void reset() {
    _state = IrrigationState.idle;
    _result = null;
    _errorMessage = '';
    notifyListeners();
  }
}
