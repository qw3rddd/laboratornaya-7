import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../cubits/weather_cubit.dart';
import '../cubits/weather_state.dart';
import '../cubits/wind_cubit.dart';
import '../models/weather.dart';
import '../shared/student.dart';
import 'developer_page.dart';
import 'wind_page.dart';

Future<void> _openMap(BuildContext context, Weather? weather) async {
  final uri = Uri.https('www.windy.com', '/', {
    'wind': '',
    'lat': '${weather?.lat ?? 52.03}',
    'lon': '${weather?.lon ?? 113.5}',
    'zoom': '7',
  });
  try {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw StateError('launch');
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось открыть карту ветров.')),
      );
    }
  }
}

class WeatherPage extends StatefulWidget {
  const WeatherPage({super.key});
  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> {
  final city = TextEditingController(text: 'Чита'),
      keyController = TextEditingController();
  @override
  void dispose() {
    city.dispose();
    keyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      toolbarHeight: 80,
      title: const Text(studentName, maxLines: 2),
      actions: [
        IconButton(
          tooltip: 'О разработчике',
          icon: const Icon(Icons.person_outline),
          onPressed: () => Navigator.push<void>(
            context,
            MaterialPageRoute(builder: (_) => const DeveloperPage()),
          ),
        ),
      ],
    ),
    body: BlocBuilder<WeatherCubit, WeatherState>(
      builder: (context, state) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('Лабораторная 7 · Вариант 3'),
          const SizedBox(height: 12),
          const Text(
            'Погода и ветер',
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: city,
            decoration: const InputDecoration(
              labelText: 'Город',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: keyController,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(
              labelText: 'Ключ AccuWeather',
              helperMaxLines: 2,
              helperText:
                  'Ключ используется только для запроса и не сохраняется.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: state.loading
                ? null
                : () => context.read<WeatherCubit>().load(
                    city.text,
                    keyController.text,
                  ),
            icon: const Icon(Icons.cloud_outlined),
            label: const Text('Получить погоду'),
          ),
          if (state.loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (state.error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                state.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (state.weather case final weather?)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    weather.city,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${weather.temperature.toStringAsFixed(1)} °C',
                    style: const TextStyle(fontSize: 40, color: Colors.blue),
                  ),
                  Text(
                    '${weather.description}\nВетер: ${weather.windKmh} км/ч (${(weather.windKmh / 3.6).toStringAsFixed(2)} м/с)\nВлажность: ${weather.humidity} %\nНаблюдение: ${weather.observed}',
                    style: const TextStyle(height: 1.8),
                  ),
                ],
              ),
            ),
          OutlinedButton.icon(
            onPressed: () => _openMap(context, state.weather),
            icon: const Icon(Icons.map_outlined),
            label: const Text('Открыть карту ветров'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => Navigator.push<void>(
              context,
              MaterialPageRoute(
                builder: (_) => BlocProvider.value(
                  value: context.read<WindCubit>(),
                  child: const WindPage(),
                ),
              ),
            ),
            icon: const Icon(Icons.swap_horiz),
            label: const Text('Конвертер скорости ветра'),
          ),
          const SizedBox(height: 28),
          const Text(
            'История погоды',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          if (state.history.isEmpty)
            const Text('Здесь появятся успешные запросы погоды.'),
          for (final weather in state.history)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.history),
              title: Text('${weather.city} · ${weather.temperature} °C'),
              subtitle: Text(
                '${weather.description}\nВетер: ${weather.windKmh} км/ч · ${weather.observed}',
              ),
            ),
        ],
      ),
    ),
  );
}
