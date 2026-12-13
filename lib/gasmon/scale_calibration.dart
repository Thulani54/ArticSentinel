/// App preview only: the server applies the saved coefficient to telemetry.
library;

bool validCalibrationCoefficient(double? value) =>
    value != null && value.isFinite && value >= 0.1 && value <= 10;

double? previewCalibratedWeight(double? rawKg, double? coefficient) =>
    rawKg != null && rawKg.isFinite && validCalibrationCoefficient(coefficient)
        ? rawKg * coefficient!
        : null;

double? coefficientFromKnownWeight(double? knownKg, double? rawKg) {
  if (knownKg == null ||
      !knownKg.isFinite ||
      knownKg <= 0 ||
      rawKg == null ||
      !rawKg.isFinite ||
      rawKg <= 0) {
    return null;
  }
  final value = knownKg / rawKg;
  return validCalibrationCoefficient(value) ? value : null;
}
