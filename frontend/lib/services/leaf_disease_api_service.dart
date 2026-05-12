import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/leaf_disease_models.dart';
import 'api_service.dart' show ApiException;

class LeafDiseaseApiService {
  static const String baseUrl = 'http://10.0.2.2:8000';

  // ── Image diagnosis ─────────────────────────────────────────────
  static Future<LeafDiagnosis> predictImage(File imageFile) async {
    final uri = Uri.parse('$baseUrl/leaf/predict/image');
    try {
      final request = http.MultipartRequest('POST', uri)
        ..files.add(await http.MultipartFile.fromPath('image', imageFile.path));
      final streamed =
          await request.send().timeout(const Duration(seconds: 120));
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode == 200) {
        return LeafDiagnosis.fromJson(
            jsonDecode(response.body) as Map<String, dynamic>);
      }
      throw ApiException(_decodeError(response));
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
          'Could not reach ARDHI API at $baseUrl. Is the backend running?\n$e');
    }
  }

  // ── Fetch 4-panel result image ───────────────────────────────────
  static Future<Uint8List> fetchResultImage() async {
    final uri = Uri.parse('$baseUrl/leaf/predict/result');
    try {
      final response =
          await http.get(uri).timeout(const Duration(seconds: 30));
      if (response.statusCode == 200) return response.bodyBytes;
      throw ApiException('Result image not available: ${response.statusCode}');
    } catch (e) {
      throw ApiException('Failed to fetch result image: $e');
    }
  }

  // ── Chatbot ─────────────────────────────────────────────────────
  static Future<String> chat(List<LeafChatMessage> history) async {
    final uri = Uri.parse('$baseUrl/leaf/chat');
    final body = jsonEncode({
      'messages': history.map((m) => m.toJson()).toList(),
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
      throw ApiException('Chat failed: $e');
    }
  }

  // ── Health ───────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> health() async {
    final uri = Uri.parse('$baseUrl/leaf/health');
    final response =
        await http.get(uri).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) throw ApiException(_decodeError(response));
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  static String _decodeError(http.Response r) {
    try {
      final b = jsonDecode(r.body);
      if (b is Map && b['detail'] != null) return b['detail'].toString();
    } catch (_) {}
    return 'Server error ${r.statusCode}';
  }
}
