import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class OilPriceService {
  final String _baseUrl = 'https://api.chnwt.dev/thai-oil-api';
  static const Duration _timeout = Duration(seconds: 10);

  Future<Map<String, double>> getLatestPrices() async {
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/latest'))
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonBody = json.decode(response.body);
        final Map<String, dynamic> resp =
            jsonBody['response'] as Map<String, dynamic>;
        final stations = resp['stations'] as Map<String, dynamic>;
        // เราเลือกจากสถานี 'ptt' หรือสถานีใดสถานีหนึ่ง
        final ptt = stations['ptt'] as Map<String, dynamic>;

        return {
          'เบนซิน 95':
              double.tryParse(ptt['gasoline_95']['price'] as String) ?? 0,
          'แก๊สโซฮอล์ 95':
              double.tryParse(ptt['gasohol_95']['price'] as String) ?? 0,
          'ดีเซล': double.tryParse(ptt['diesel']['price'] as String) ?? 0,
        };
      } else {
        if (kDebugMode) {
          print('OilPriceService: API responded ${response.statusCode}');
        }
        return {'เบนซิน 95': 0, 'แก๊สโซฮอล์ 95': 0, 'ดีเซล': 0};
      }
    } catch (e) {
      if (kDebugMode) {
        print('OilPriceService: Failed to fetch prices – $e');
      }
      return {'เบนซิน 95': 0, 'แก๊สโซฮอล์ 95': 0, 'ดีเซล': 0};
    }
  }
}
