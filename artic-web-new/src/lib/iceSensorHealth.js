const fields = [['hs_temp', 'hsTemp', 'High side'], ['ls_temp', 'lsTemp', 'Low side'], ['ice_temp', 'iceTemp', 'Ice'], ['air_temp', 'airTemp', 'Air']];
export function missingIceSensors(latest) {
  return fields.filter(([snake, camel]) => {
    const v = Object.hasOwn(latest || {}, snake) ? latest[snake] : latest?.[camel];
    return typeof v !== 'number' || !Number.isFinite(v);
  }).map(([, , label]) => label);
}
export function iceSensorMessage(latest) {
  const missing = missingIceSensors(latest);
  return missing.length ? `${missing.length === 4 ? 'The latest device message has no valid temperature readings.' : `Missing temperature readings: ${missing.join(', ')}.`} Check the probes, ADC supply and wiring on this device. Missing values are not zero degrees.` : null;
}
