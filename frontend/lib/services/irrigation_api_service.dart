import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/irrigation_models.dart';

class IrrigationApiService {
  static const String _baseUrl = 'http://10.0.2.2:8000';

  static Future<IrrigationResult> predict(IrrigationInput input) async {
    final uri = Uri.parse('$_baseUrl/irrigation/predict');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(input.toJson()),
    ).timeout(const Duration(seconds: 30));

    if (response.statusCode == 200) {
      return IrrigationResult.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>);
    } else {
      throw Exception('Server error ${response.statusCode}: ${response.body}');
    }
  }
}
