import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;

import 'cubits/weather_cubit.dart';
import 'cubits/wind_cubit.dart';
import 'data/history_store.dart';
import 'data/weather_api.dart';
import 'screens/weather_page.dart';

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
