import 'dart:convert';

import 'package:http/http.dart' as http;

class WeatherService {
  // Search for cities using Open-Meteo Geocoding API
  Future<List<Map<String, dynamic>>> searchCity(String city) async {
    final url = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': city,
      'count': '8',
      'language': 'en',
      'format': 'json',
    });

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final results = data['results'];

      if (results == null) {
        return [];
      }

      return List<Map<String, dynamic>>.from(results);
    } else {
      throw Exception('Failed to search cities');
    }
  }

  // Get current weather, daily forecast and hourly forecast
  Future<Map<String, dynamic>> getWeather({
    required double latitude,
    required double longitude,
  }) async {
    final url = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),

      'current': 'temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m',

      'hourly': 'temperature_2m,relative_humidity_2m,apparent_temperature,precipitation_probability,weather_code',

      'daily': 'temperature_2m_max,temperature_2m_min',

      'forecast_days': '2',
      'timezone': 'auto',
    });

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      return {
        'current': data['current'],
        'hourly': data['hourly'],
        'daily': data['daily'],
      };
    } else {
      throw Exception('Failed to load weather data');
    }
  }
}
