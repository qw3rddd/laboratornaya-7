import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/history_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final store = HistoryStore(await SharedPreferences.getInstance());
    runApp(WeatherApp(store: store));
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(
              'Не удалось открыть локальное хранилище. Перезапустите приложение.',
            ),
          ),
        ),
      ),
    );
  }
}
