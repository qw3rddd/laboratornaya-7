import 'package:flutter/material.dart';

import '../shared/student.dart';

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
