import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class OilPriceService {
  final String _baseUrl = 'https://api.chnwt.dev/thai-oil-api';
  static const Duration _timeout = Duration(seconds: 10);

  static const Map<String, List<String>> _keyMapping = {
    'ดีเซล ซูเปอร์พาวเวอร์': ['premium_diesel', 'superpower_diesel'],
    'ดีเซล B7': ['diesel_b7', 'diesel'],
    'เบนซิน': ['gasoline_95'],
    'แก๊สโซฮอล์ 95 (ซูเปอร์พาวเวอร์)': ['superpower_gasohol_95', 'premium_gasohol_95'],
    'แก๊สโซฮอล์ 95': ['gasohol_95'],
    'แก๊สโซฮอล์ 91': ['gasohol_91'],
    'แก๊สโซฮอล์ E20': ['gasohol_e20'],
    'แก๊สโซฮอล์ E85': ['gasohol_e85'],
  };

  static Map<String, double> extractPricesFromJson(Map<String, dynamic> jsonBody) {
    final response = jsonBody['response'];
    if (response is! Map) return {};
    final stations = response['stations'];
    if (stations is! Map) return {};
    final ptt = stations['ptt'];
    if (ptt is! Map) return {};

    final result = <String, double>{};
    for (final entry in _keyMapping.entries) {
      for (final apiKey in entry.value) {
        final item = ptt[apiKey];
        if (item is Map) {
          final parsed = double.tryParse(item['price']?.toString() ?? '');
          if (parsed != null && parsed > 0) {
            result[entry.key] = parsed;
            break;
          }
        }
      }
    }
    return result;
  }

  Future<Map<String, double>> getLatestPrices() async {
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/latest'))
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final dynamic decoded = json.decode(response.body);
        if (decoded is Map<String, dynamic>) {
          return extractPricesFromJson(decoded);
        }
      } else if (kDebugMode) {
        print('OilPriceService: API responded ${response.statusCode}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('OilPriceService: Failed to fetch prices – $e');
      }
    }
    return {};
  }
}
