import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/livestock_models.dart';
import 'api_service.dart' show ApiException;

class LivestockApiService {
  // Same base URL convention as api_service.dart:
  //   Android emulator → 10.0.2.2:8000
  //   iOS simulator    → localhost:8000
  //   Physical device  → your machine LAN IP
  static const String baseUrl = 'http://10.0.2.2:8000';

  // ── Symptom-based diagnosis ─────────────────────────────────────
  static Future<LivestockDiagnosis> predictSymptoms(SymptomCase case_) async {
    final uri = Uri.parse('$baseUrl/livestock/predict/symptoms');
    final body = jsonEncode(case_.toJson());

    try {
      final response = await http
          .post(uri, headers: {'Content-Type': 'application/json'}, body: body)
          .timeout(const Duration(seconds: 60));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return LivestockDiagnosis.fromSymptomJson(data);
      } else {
        throw ApiException(_decodeError(response));
      }
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(_networkError(e));
    }
  }

  // ── Image-based diagnosis ───────────────────────────────────────
  static Future<LivestockDiagnosis> predictImage({
    required File imageFile,
    String language = 'English',
  }) async {
    final uri = Uri.parse('$baseUrl/livestock/predict/image');
    try {
      final request = http.MultipartRequest('POST', uri)
        ..fields['language'] = language
        ..files.add(await http.MultipartFile.fromPath('image', imageFile.path));
      final streamed =
          await request.send().timeout(const Duration(seconds: 90));
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return LivestockDiagnosis.fromImageJson(data);
      } else {
        throw ApiException(_decodeError(response));
      }
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(_networkError(e));
    }
  }

  // ── Heatmap (Grad-CAM JPEG) ─────────────────────────────────────
  /// Returns the JPEG bytes of the heatmap overlay.
  /// Throws ApiException if the heatmap can't be generated.
  static Future<Uint8List> heatmapJpeg(File imageFile) async {
    final uri = Uri.parse('$baseUrl/livestock/predict/image/heatmap');
    try {
      final request = http.MultipartRequest('POST', uri)
        ..files.add(await http.MultipartFile.fromPath('image', imageFile.path));
      final streamed =
          await request.send().timeout(const Duration(seconds: 90));
      if (streamed.statusCode == 200) {
        return await streamed.stream.toBytes();
      }
      final body = await streamed.stream.bytesToString();
      throw ApiException('Heatmap failed (${streamed.statusCode}): $body');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(_networkError(e));
    }
  }

  // ── Triage (single-shot LLM advice) ─────────────────────────────
  static Future<String> triage({
    required String disease,
    required double confidence,
    String? animalType,
    List<String> symptoms = const [],
    double? bodyTemperature,
    int? heartRate,
    String language = 'English',
  }) async {
    final uri = Uri.parse('$baseUrl/livestock/triage');
    final body = jsonEncode({
      'disease': disease,
      'confidence': confidence,
      if (animalType != null) 'animal_type': animalType,
      'symptoms': symptoms,
      if (bodyTemperature != null) 'body_temperature': bodyTemperature,
      if (heartRate != null) 'heart_rate': heartRate,
      'language': language,
    });
    try {
      final response = await http
          .post(uri, headers: {'Content-Type': 'application/json'}, body: body)
          .timeout(const Duration(seconds: 60));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['triage'] as String;
      }
      throw ApiException(_decodeError(response));
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(_networkError(e));
    }
  }

  // ── Chatbot ─────────────────────────────────────────────────────
  static Future<String> chat({
    required List<ChatMessage> history,
    String language = 'English',
  }) async {
    final uri = Uri.parse('$baseUrl/livestock/chat');
    final body = jsonEncode({
      'messages': history.map((m) => m.toJson()).toList(),
      'language': language,
    });
    try {
      final response = await http
          .post(uri, headers: {'Content-Type': 'application/json'}, body: body)
          .timeout(const Duration(seconds: 60));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['reply'] as String;
      }
      throw ApiException(_decodeError(response));
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(_networkError(e));
    }
  }

  // ── Summarisation ───────────────────────────────────────────────
  static Future<String> summarize({
    required String text,
    String language = 'English',
    int maxBullets = 3,
  }) async {
    final uri = Uri.parse('$baseUrl/livestock/summarize');
    final body = jsonEncode({
      'text': text,
      'language': language,
      'max_bullets': maxBullets,
    });
    try {
      final response = await http
          .post(uri, headers: {'Content-Type': 'application/json'}, body: body)
          .timeout(const Duration(seconds: 30));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['summary'] as String;
      }
      throw ApiException(_decodeError(response));
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(_networkError(e));
    }
  }

  // ── Pillar discovery ────────────────────────────────────────────
  static Future<Map<String, dynamic>> health() async {
    final uri = Uri.parse('$baseUrl/livestock/health');
    final response =
        await http.get(uri).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw ApiException(_decodeError(response));
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  // ── Error helpers ───────────────────────────────────────────────
  static String _decodeError(http.Response r) {
    try {
      final body = jsonDecode(r.body);
      if (body is Map && body['detail'] != null) {
        return body['detail'].toString();
      }
    } catch (_) {}
    return 'Server error ${r.statusCode}: ${r.body}';
  }

  static String _networkError(Object e) =>
      'Could not reach the ARDHI API. Is the backend running on $baseUrl?\n$e';
}
