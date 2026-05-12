import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/livestock_models.dart';
import '../services/livestock_api_service.dart';

enum LivestockStatus { idle, loading, success, error }

class LivestockProvider extends ChangeNotifier {
  // ── Form state ─────────────────────────────────────────────────
  SymptomCase _case = SymptomCase();
  SymptomCase get case_ => _case;

  File? _imageFile;
  File? get imageFile => _imageFile;

  // ── Diagnosis result + status ─────────────────────────────────
  LivestockDiagnosis? _result;
  LivestockStatus _status = LivestockStatus.idle;
  String _errorMessage = '';

  LivestockDiagnosis? get result => _result;
  LivestockStatus get status => _status;
  String get errorMessage => _errorMessage;
  bool get isLoading => _status == LivestockStatus.loading;

  // ── Triage state ──────────────────────────────────────────────
  String _triage = '';
  bool _triageLoading = false;
  String get triage => _triage;
  bool get triageLoading => _triageLoading;

  // ── Heatmap state ─────────────────────────────────────────────
  Uint8List? _heatmapJpeg;
  bool _heatmapLoading = false;
  String _heatmapError = '';
  Uint8List? get heatmapJpeg => _heatmapJpeg;
  bool get heatmapLoading => _heatmapLoading;
  String get heatmapError => _heatmapError;

  // ── Chat state ────────────────────────────────────────────────
  final List<ChatMessage> _chatHistory = [];
  bool _chatLoading = false;
  String _chatError = '';
  List<ChatMessage> get chatHistory => List.unmodifiable(_chatHistory);
  bool get chatLoading => _chatLoading;
  String get chatError => _chatError;

  // ── Mutations ─────────────────────────────────────────────────
  void updateCase(SymptomCase next) {
    _case = next;
    notifyListeners();
  }

  void setImage(File? file) {
    _imageFile = file;
    _heatmapJpeg = null;
    _heatmapError = '';
    notifyListeners();
  }

  Future<void> diagnoseSymptoms() async {
    _status = LivestockStatus.loading;
    _errorMessage = '';
    _triage = '';
    notifyListeners();
    try {
      _result = await LivestockApiService.predictSymptoms(_case);
      _status = LivestockStatus.success;
      notifyListeners();
      _fetchTriageInBackground();
    } catch (e) {
      _errorMessage = e.toString();
      _status = LivestockStatus.error;
      notifyListeners();
    }
  }

  Future<void> diagnoseImage() async {
    if (_imageFile == null) {
      _errorMessage = 'Please pick an image first.';
      _status = LivestockStatus.error;
      notifyListeners();
      return;
    }
    _status = LivestockStatus.loading;
    _errorMessage = '';
    _triage = '';
    _heatmapJpeg = null;
    notifyListeners();
    try {
      _result = await LivestockApiService.predictImage(
        imageFile: _imageFile!,
        language: _case.language,
      );
      _status = LivestockStatus.success;
      notifyListeners();
      _fetchTriageInBackground();
    } catch (e) {
      _errorMessage = e.toString();
      _status = LivestockStatus.error;
      notifyListeners();
    }
  }

  /// Triage runs in the background after a successful diagnosis. The
  /// result screen renders immediately and the triage panel gets
  /// populated when this finishes.
  Future<void> _fetchTriageInBackground() async {
    if (_result == null) return;
    _triageLoading = true;
    notifyListeners();
    try {
      _triage = await LivestockApiService.triage(
        disease: _result!.label,
        confidence: _result!.confidence,
        animalType: _case.animalType,
        symptoms: _case.reportedSymptoms(),
        bodyTemperature: _case.bodyTemperature,
        heartRate: _case.heartRate,
        language: _case.language,
      );
    } catch (e) {
      _triage = '';   // fall back to nothing — UI shows a hint instead
      print('[livestock] triage fetch failed: $e');
    }
    _triageLoading = false;
    notifyListeners();
  }

  /// Generate the Grad-CAM heatmap for the currently loaded image.
  /// Only meaningful when the user came in via the image flow.
  Future<void> generateHeatmap() async {
    if (_imageFile == null) return;
    _heatmapLoading = true;
    _heatmapError = '';
    notifyListeners();
    try {
      _heatmapJpeg = await LivestockApiService.heatmapJpeg(_imageFile!);
    } catch (e) {
      _heatmapError = e.toString();
      _heatmapJpeg = null;
    }
    _heatmapLoading = false;
    notifyListeners();
  }

  // ── Chatbot ────────────────────────────────────────────────────
  Future<void> sendChatMessage(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    _chatHistory.add(ChatMessage(role: 'user', content: clean));
    _chatLoading = true;
    _chatError = '';
    notifyListeners();
    try {
      final reply = await LivestockApiService.chat(
        history: _chatHistory,
        language: _case.language,
      );
      _chatHistory.add(ChatMessage(role: 'assistant', content: reply));
    } catch (e) {
      _chatError = e.toString();
    }
    _chatLoading = false;
    notifyListeners();
  }

  void clearChat() {
    _chatHistory.clear();
    _chatError = '';
    notifyListeners();
  }

  // ── Reset ─────────────────────────────────────────────────────
  void reset() {
    _case = SymptomCase();
    _imageFile = null;
    _result = null;
    _status = LivestockStatus.idle;
    _errorMessage = '';
    _triage = '';
    _triageLoading = false;
    _heatmapJpeg = null;
    _heatmapLoading = false;
    _heatmapError = '';
    notifyListeners();
  }
}
