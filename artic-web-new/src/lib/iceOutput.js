export function parseIceFactor(value) {
  if (value == null || String(value).trim() === '') return null;
  const text = String(value).trim();
  const number = Number(text);
  if (!/^\d+(?:\.\d{1,3})?$/.test(text) || !Number.isFinite(number) || number < 0.001 || number > 10000) {
    throw new Error('Enter 0.001–10,000 kg per harvest, with up to 3 decimal places, or leave blank.');
  }
  return number;
}

export function estimatedIceKg(harvests, factor) {
  if (harvests == null || factor == null || !Number.isInteger(harvests) || harvests < 0) return null;
  const parsed = parseIceFactor(factor);
  return parsed == null ? null : Math.round(harvests * parsed * 1000) / 1000;
}

export const iceKg = value => value == null ? '—' : `${Number(value).toLocaleString(undefined, { maximumFractionDigits: 3 })} kg`;
