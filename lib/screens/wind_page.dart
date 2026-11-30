import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/wind_cubit.dart';
import '../cubits/wind_state.dart';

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
