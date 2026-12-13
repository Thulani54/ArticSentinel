import test from 'node:test';
import assert from 'node:assert/strict';
import { previewWeight, coefficientFromKnownWeight, validCoefficient } from '../src/lib/gas/scaleCalibration.js';
import { liveData } from '../src/lib/gas/gasLiveData.js';

test('calibration previews identity, zero and corrected weight', () => {
  assert.equal(previewWeight(20, 1), 20);
  assert.equal(previewWeight(20, 1.05), 21);
  assert.equal(previewWeight(0, 1.05), 0);
  assert.equal(previewWeight(null, 1), null);
});
test('known weights calculate a bounded factor without dividing by zero', () => {
  assert.equal(coefficientFromKnownWeight(21, 20), 1.05);
  for (const raw of [0, null, NaN, Infinity, -1]) assert.equal(coefficientFromKnownWeight(10, raw), null);
  for (const factor of [0, NaN, Infinity, -1, 10.1, '', null]) assert.equal(validCoefficient(factor), false);
});
test('server-calibrated history, latest and raw weight remain distinct without applying twice', () => {
  const row = { time: new Date().toISOString(), gross_kg: 21, raw_gross_kg: 20, net_kg: 9 };
  const data = liveData({ config: { gas_capacity_kg: 9, tare_kg: 12, price_per_kg: 30,
    calibration_coefficient: 1.05, low_threshold_pct: 20, warning_threshold_pct: 50 }, readings: [row], latest: row });
  assert.equal(data.currentNetKg, 9);
  assert.equal(data.currentLevelPct, 100);
  assert.equal(data.readings[0].weightKg, 21);
  assert.equal(data.latestRaw.raw_gross_kg, 20);
});
