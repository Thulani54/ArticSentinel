double? parseIceFactor(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return null;
  final number = double.tryParse(trimmed);
  if (!RegExp(r'^\d+(?:\.\d{1,3})?$').hasMatch(trimmed) ||
      number == null ||
      !number.isFinite ||
      number < 0.001 ||
      number > 10000) {
    throw const FormatException(
        'Enter 0.001–10,000 kg per harvest, with up to 3 decimal places, or leave blank.');
  }
  return number;
}

double? estimatedIceKg(int? count, double? factor) {
  if (count == null ||
      factor == null ||
      count < 0 ||
      !factor.isFinite ||
      factor <= 0) return null;
  return (count * factor * 1000).round() / 1000;
}

String iceKg(double? value) => value == null
    ? '—'
    : '${value.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '')} kg';
