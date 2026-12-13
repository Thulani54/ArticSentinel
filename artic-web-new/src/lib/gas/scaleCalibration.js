// Preview helpers only. Saved coefficients are applied once, by the server.
export const validCoefficient = (value) =>
  typeof value === 'number' && Number.isFinite(value) && value >= 0.1 && value <= 10;

export function previewWeight(rawKg, coefficient) {
  return typeof rawKg === 'number' && Number.isFinite(rawKg) && validCoefficient(coefficient)
    ? rawKg * coefficient : null;
}

export function coefficientFromKnownWeight(knownKg, rawKg) {
  if (!Number.isFinite(knownKg) || knownKg <= 0 || !Number.isFinite(rawKg) || rawKg <= 0) return null;
  const value = knownKg / rawKg;
  return validCoefficient(value) ? value : null;
}
