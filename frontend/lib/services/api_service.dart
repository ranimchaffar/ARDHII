import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/crop_models.dart';

class ApiService {
  static const String baseUrl = 'http://10.0.2.2:8000'; // Android emulator
  // Use 'http://localhost:8000' for iOS simulator
  // Use your machine's local IP for physical devices e.g. 'http://192.168.1.x:8000'

  static Future<CropPlanningResult> recommendCrops({
    required String fieldName,
    required List<ZoneInput> zones,
  }) async {
    final uri = Uri.parse('$baseUrl/crop/recommend');
    final body = jsonEncode({
      'field_name': fieldName,
      'zones': zones.map((z) => z.toJson()).toList(),
    });

    try {
      final response = await http
          .post(uri, headers: {'Content-Type': 'application/json'}, body: body)
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return CropPlanningResult.fromJson(data);
      } else {
        final error = jsonDecode(response.body);
        throw ApiException(error['detail'] ?? 'Server error ${response.statusCode}');
      }
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Could not reach server. Is the backend running?\n$e');
    }
  }

  static Future<List<String>> getSupportedCrops() async {
    final uri = Uri.parse('$baseUrl/crop/crops');
    try {
      final response = await http
          .get(uri)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<String>.from(data['crops']);
      }
      return [];
    } catch (_) {
      return [];
    }
  }
}

class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}
