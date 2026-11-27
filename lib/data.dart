import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class Weather {
  const Weather({
    required this.city,
    required this.description,
    required this.temperature,
    required this.windKmh,
    required this.humidity,
    required this.observed,
    required this.lat,
    required this.lon,
  });
  final String city, description, observed;
  final double temperature, windKmh, lat, lon;
  final int humidity;
  Map<String, dynamic> toJson() => {
    'city': city,
    'description': description,
    'temperature': temperature,
    'windKmh': windKmh,
    'humidity': humidity,
    'observed': observed,
    'lat': lat,
    'lon': lon,
  };
  factory Weather.fromJson(Map<String, dynamic> j) => Weather(
    city: j['city'] as String,
    description: j['description'] as String,
    temperature: (j['temperature'] as num).toDouble(),
    windKmh: (j['windKmh'] as num).toDouble(),
    humidity: j['humidity'] as int,
    observed: j['observed'] as String,
    lat: (j['lat'] as num).toDouble(),
    lon: (j['lon'] as num).toDouble(),
  );
}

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

class HistoryStore {
  HistoryStore(this.prefs);
  final SharedPreferences prefs;
  List<Map<String, dynamic>> read(String key) {
    final raw = prefs.getString(key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> append(String key, Map<String, dynamic> row) async {
    final rows = [row, ...read(key)].take(100).toList();
    if (!await prefs.setString(key, jsonEncode(rows))) {
      throw StateError('Не удалось сохранить историю.');
    }
  }
}

class WeatherState {
  const WeatherState({
    this.loading = false,
    this.weather,
    this.history = const [],
    this.error,
  });
  final bool loading;
  final Weather? weather;
  final List<Weather> history;
  final String? error;
}

class WeatherCubit extends Cubit<WeatherState> {
  WeatherCubit(this.api, this.store) : super(const WeatherState()) {
    final history = <Weather>[];
    for (final row in store.read('weather_history')) {
      try {
        history.add(Weather.fromJson(row));
      } catch (_) {
        /* Пропускаем повреждённую запись. */
      }
    }
    emit(WeatherState(history: history));
  }
  final WeatherApi api;
  final HistoryStore store;
  Future<void> load(String city, String key) async {
    if (state.loading) return;
    if (city.trim().isEmpty || key.trim().isEmpty) {
      emit(
        WeatherState(
          weather: state.weather,
          history: state.history,
          error: 'Введите город и ключ AccuWeather.',
        ),
      );
      return;
    }
    final history = state.history;
    emit(WeatherState(loading: true, weather: state.weather, history: history));
    try {
      final weather = await api.load(city, key);
      await store.append('weather_history', weather.toJson());
      if (!isClosed) {
        emit(
          WeatherState(
            weather: weather,
            history: [weather, ...history].take(100).toList(),
          ),
        );
      }
    } catch (e) {
      if (!isClosed) {
        emit(
          WeatherState(
            history: history,
            weather: state.weather,
            error: e is StateError
                ? e.message
                : 'Не удалось получить погоду. Проверьте интернет и повторите запрос.',
          ),
        );
      }
    }
  }

  @override
  Future<void> close() {
    api.client.close();
    return super.close();
  }
}

double? parseSpeed(String text) {
  final n = double.tryParse(text.trim().replaceAll(',', '.'));
  return n != null && n.isFinite && n >= 0 ? n : null;
}

double convertSpeed(double value, bool fromMps) =>
    fromMps ? value * 3.6 : value / 3.6;

class WindState {
  const WindState({
    this.history = const [],
    this.result,
    this.error,
    this.busy = false,
  });
  final List<Map<String, dynamic>> history;
  final String? result, error;
  final bool busy;
}

class WindCubit extends Cubit<WindState> {
  WindCubit(this.store) : super(WindState(history: store.read('wind_history')));
  final HistoryStore store;
  Future<void> calculate(String text, bool fromMps) async {
    if (state.busy) return;
    final value = parseSpeed(text);
    if (value == null) {
      emit(
        WindState(
          history: state.history,
          error: 'Введите неотрицательную конечную скорость.',
        ),
      );
      return;
    }
    final converted = convertSpeed(value, fromMps);
    if (!converted.isFinite) {
      emit(
        WindState(history: state.history, error: 'Слишком большое значение.'),
      );
      return;
    }
    final result =
        '$value ${fromMps ? 'м/с' : 'км/ч'} = ${converted.toStringAsFixed(3)} ${fromMps ? 'км/ч' : 'м/с'}';
    final row = {
      'result': result,
      'input': value,
      'output': converted,
      'fromMps': fromMps,
      'created': DateTime.now().toIso8601String(),
    };
    emit(WindState(history: state.history, busy: true));
    try {
      await store.append('wind_history', row);
      if (!isClosed) {
        emit(
          WindState(
            history: [row, ...state.history].take(100).toList(),
            result: result,
          ),
        );
      }
    } catch (_) {
      if (!isClosed) {
        emit(
          WindState(
            history: state.history,
            error: 'Не удалось сохранить расчёт.',
          ),
        );
      }
    }
  }
}
