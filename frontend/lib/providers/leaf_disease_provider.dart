import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/leaf_disease_models.dart';
import '../services/leaf_disease_api_service.dart';

enum LeafStatus { idle, loading, success, error }

class LeafDiseaseProvider extends ChangeNotifier {
  // ── Image ─────────────────────────────────────────────────────
  File? _imageFile;
  File? get imageFile => _imageFile;

  // ── Result ────────────────────────────────────────────────────
  LeafDiagnosis? _result;
  LeafStatus _status = LeafStatus.idle;
  String _errorMessage = '';

  LeafDiagnosis? get result => _result;
  LeafStatus get status => _status;
  String get errorMessage => _errorMessage;
  bool get isLoading => _status == LeafStatus.loading;

  // ── Result image ──────────────────────────────────────────────
  Uint8List? _resultImage;
  bool _resultImageLoading = false;
  Uint8List? get resultImage => _resultImage;
  bool get resultImageLoading => _resultImageLoading;

  // ── Chat ─────────────────────────────────────────────────────
  final List<LeafChatMessage> _chatHistory = [];
  bool _chatLoading = false;
  String _chatError = '';
  List<LeafChatMessage> get chatHistory => List.unmodifiable(_chatHistory);
  bool get chatLoading => _chatLoading;
  String get chatError => _chatError;

  // ── Mutations ─────────────────────────────────────────────────
  void setImage(File? file) {
    _imageFile = file;
    _resultImage = null;
    notifyListeners();
  }

  Future<void> analyze() async {
    if (_imageFile == null) {
      _errorMessage = 'Please pick an image first.';
      _status = LeafStatus.error;
      notifyListeners();
      return;
    }
    _status = LeafStatus.loading;
    _errorMessage = '';
    _resultImage = null;
    notifyListeners();

    try {
      _result = await LeafDiseaseApiService.predictImage(_imageFile!);
      _status = LeafStatus.success;
      notifyListeners();
      _fetchResultImageInBackground();
    } catch (e) {
      _errorMessage = e.toString();
      _status = LeafStatus.error;
      notifyListeners();
    }
  }

  Future<void> _fetchResultImageInBackground() async {
    _resultImageLoading = true;
    notifyListeners();
    try {
      _resultImage = await LeafDiseaseApiService.fetchResultImage();
    } catch (e) {
      print('[leaf] result image fetch failed: $e');
    }
    _resultImageLoading = false;
    notifyListeners();
  }

  // ── Chat ─────────────────────────────────────────────────────
  Future<void> sendMessage(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    _chatHistory.add(LeafChatMessage(role: 'user', content: clean));
    _chatLoading = true;
    _chatError = '';
    notifyListeners();
    try {
      final reply =
          await LeafDiseaseApiService.chat(_chatHistory);
      _chatHistory
          .add(LeafChatMessage(role: 'assistant', content: reply));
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
    _imageFile = null;
    _result = null;
    _status = LeafStatus.idle;
    _errorMessage = '';
    _resultImage = null;
    _resultImageLoading = false;
    notifyListeners();
  }
}
