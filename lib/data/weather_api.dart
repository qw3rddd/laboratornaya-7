import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/weather.dart';

class WeatherApi {
  WeatherApi(this.client);
  final http.Client client;
  Future<dynamic> get(
    String path,
    Map<String, String> query,
    String key,
  ) async {
    final response = await client
        .get(
          Uri.https('dataservice.accuweather.com', path, query),
          headers: {'Authorization': 'Bearer ${key.trim()}'},
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw StateError('Проверьте ключ и доступ к API в кабинете AccuWeather.');
    }
    if (response.statusCode == 429) {
      throw StateError('Лимит запросов исчерпан. Повторите позже.');
    }
    if (response.statusCode != 200) {
      throw StateError('Сервис погоды недоступен (${response.statusCode}).');
    }
    return jsonDecode(response.body);
  }

  Future<Weather> load(String city, String key) async {
    final locations =
        await get('/locations/v1/cities/search', {
              'q': city.trim(),
              'language': 'ru-ru',
            }, key)
            as List;
    if (locations.isEmpty) {
      throw StateError('Город не найден. Уточните название.');
    }
    final location = locations.first as Map<String, dynamic>;
    final conditions =
        await get('/currentconditions/v1/${location['Key']}', {
              'details': 'true',
              'language': 'ru-ru',
            }, key)
            as List;
    if (conditions.isEmpty) {
      throw StateError('Нет наблюдений для этого города.');
    }
    final data = conditions.first as Map<String, dynamic>;
    return Weather(
      city:
          '${location['LocalizedName']}, ${location['Country']['LocalizedName']}',
      description: data['WeatherText'] as String,
      temperature: (data['Temperature']['Metric']['Value'] as num).toDouble(),
      windKmh: (data['Wind']['Speed']['Metric']['Value'] as num).toDouble(),
      humidity: data['RelativeHumidity'] as int,
      observed: data['LocalObservationDateTime'] as String,
      lat: (location['GeoPosition']['Latitude'] as num).toDouble(),
      lon: (location['GeoPosition']['Longitude'] as num).toDouble(),
    );
  }
}
