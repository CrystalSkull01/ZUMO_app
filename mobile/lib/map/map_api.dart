import 'dart:convert';

import 'package:http/http.dart' as http;

import 'map_location.dart';

/// Backend address. Defaults to the host machine as seen from the Android
/// emulator. Override with:
/// `flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8080`
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8080',
);

class MapApi {
  MapApi({http.Client? client, this.baseUrl = apiBaseUrl})
      : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  Future<List<MapLocation>> fetchLocations() async {
    final response = await _client
        .get(Uri.parse('$baseUrl/api/map/locations'))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw MapApiException('Server returned ${response.statusCode}');
    }

    final data = jsonDecode(response.body) as List<dynamic>;
    return data
        .map((e) => MapLocation.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

class MapApiException implements Exception {
  MapApiException(this.message);
  final String message;

  @override
  String toString() => message;
}
