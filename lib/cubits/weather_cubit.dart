import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/history_store.dart';
import '../data/weather_api.dart';
import '../models/weather.dart';
import 'weather_state.dart';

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
