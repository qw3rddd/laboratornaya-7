import '../models/weather.dart';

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
