import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'data.dart';

const studentName = 'Шмаков Владислав Ярославович';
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

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key, required this.store});
  final HistoryStore store;
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) => WeatherCubit(WeatherApi(http.Client()), store),
      ),
      BlocProvider(create: (_) => WindCubit(store)),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'LabRoboto',
        colorSchemeSeed: Colors.blue,
        scaffoldBackgroundColor: const Color(0xfff3f7fb),
      ),
      home: const WeatherPage(),
    ),
  );
}

Future<void> openMap(BuildContext context, Weather? weather) async {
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
            onPressed: () => openMap(context, state.weather),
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

class WindPage extends StatefulWidget {
  const WindPage({super.key});
  @override
  State<WindPage> createState() => _WindPageState();
}

class _WindPageState extends State<WindPage> {
  final input = TextEditingController();
  bool fromMps = true;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Скорость ветра')),
    body: BlocBuilder<WindCubit, WindState>(
      builder: (context, state) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Перевод скорости',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const Text('1 м/с = 3,6 км/ч'),
          const SizedBox(height: 24),
          DropdownButtonFormField<bool>(
            initialValue: fromMps,
            decoration: const InputDecoration(labelText: 'Направление'),
            items: const [
              DropdownMenuItem(value: true, child: Text('м/с в км/ч')),
              DropdownMenuItem(value: false, child: Text('км/ч в м/с')),
            ],
            onChanged: (value) => setState(() => fromMps = value ?? true),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: input,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: InputDecoration(
              labelText: 'Скорость, ${fromMps ? 'м/с' : 'км/ч'}',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: state.busy
                ? null
                : () =>
                      context.read<WindCubit>().calculate(input.text, fromMps),
            child: const Text('Перевести'),
          ),
          if (state.error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                state.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (state.result != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                state.result!,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          const SizedBox(height: 24),
          const Text(
            'История расчётов',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          if (state.history.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Text('Расчётов пока нет.'),
            ),
          for (final row in state.history)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${row['result']}'),
              subtitle: Text('${row['created']}'),
            ),
        ],
      ),
    ),
  );
}

class DeveloperPage extends StatelessWidget {
  const DeveloperPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('О разработчике')),
    body: const Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.school_outlined, size: 56, color: Colors.blue),
          SizedBox(height: 24),
          Text(
            studentName,
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 20),
          Text('Группа ИСТУ 23', style: TextStyle(fontSize: 20)),
          SizedBox(height: 16),
          SelectableText('vladislav05.shmak@gmail.com'),
          SizedBox(height: 24),
          Text(
            'Лабораторная работа 7\nВариант 3\nПогода AccuWeather и расчёт скорости ветра',
            style: TextStyle(height: 1.8),
          ),
        ],
      ),
    ),
  );
}
