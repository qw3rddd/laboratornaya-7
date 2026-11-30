import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/history_store.dart';
import '../shared/wind_speed.dart';
import 'wind_state.dart';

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
