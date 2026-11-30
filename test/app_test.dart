import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lab7/cubits/weather_cubit.dart';
import 'package:lab7/cubits/wind_cubit.dart';
import 'package:lab7/data/history_store.dart';
import 'package:lab7/data/weather_api.dart';
import 'package:lab7/shared/wind_speed.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('Скорость, валидация и восстановление истории', () async {
    final store = HistoryStore(await SharedPreferences.getInstance());
    final c = WindCubit(store);
    await c.calculate('10', true);
    expect(c.state.history.single['output'], 36);
    await c.calculate('36', false);
    expect(c.state.history.first['output'], 10);
    await c.calculate('-1', true);
    expect(c.state.error, isNotNull);
    expect(parseSpeed('NaN'), isNull);
    expect(parseSpeed('0,5'), 0.5);
    final restored = WindCubit(
      HistoryStore(await SharedPreferences.getInstance()),
    );
    expect(restored.state.history.length, 2);
    await restored.close();
    await c.close();
  });
  test('AccuWeather: два запроса, модель и история', () async {
    final api = WeatherApi(
      MockClient((req) async {
        expect(req.headers['Authorization'], 'Bearer test-key');
        if (req.url.path.contains('/locations/')) {
          return http.Response(
            jsonEncode([
              {
                'Key': '1',
                'LocalizedName': 'Чита',
                'Country': {'LocalizedName': 'Россия'},
                'GeoPosition': {'Latitude': 52.03, 'Longitude': 113.5},
              },
            ]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response(
          jsonEncode([
            {
              'WeatherText': 'Ясно',
              'Temperature': {
                'Metric': {'Value': -5},
              },
              'Wind': {
                'Speed': {
                  'Metric': {'Value': 18},
                },
              },
              'RelativeHumidity': 60,
              'LocalObservationDateTime': '2026-11-27T12:00:00+09:00',
            },
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    final store = HistoryStore(await SharedPreferences.getInstance());
    final c = WeatherCubit(api, store);
    await c.load('Чита', 'test-key');
    expect(c.state.weather!.windKmh, 18);
    expect(c.state.history.length, 1);
    expect(store.read('weather_history').length, 1);
    final restored = WeatherCubit(
      WeatherApi(MockClient((_) async => http.Response('', 500))),
      store,
    );
    expect(restored.state.history.single.city, 'Чита, Россия');
    await restored.load('Чита', 'key');
    expect(restored.state.error, isNotNull);
    expect(restored.state.history.length, 1);
    await c.close();
    await restored.close();
  });
  test('Отсутствующий ключ и запрет доступа', () async {
    final c = WeatherCubit(
      WeatherApi(MockClient((_) async => http.Response('', 401))),
      HistoryStore(await SharedPreferences.getInstance()),
    );
    await c.load('Чита', '');
    expect(c.state.error, isNotNull);
    await c.load('Чита', 'wrong');
    expect(c.state.error, contains('ключ'));
    expect(c.state.history, isEmpty);
    await c.close();
  });
}
