double? parseSpeed(String text) {
  final n = double.tryParse(text.trim().replaceAll(',', '.'));
  return n != null && n.isFinite && n >= 0 ? n : null;
}

double convertSpeed(double value, bool fromMps) =>
    fromMps ? value * 3.6 : value / 3.6;
