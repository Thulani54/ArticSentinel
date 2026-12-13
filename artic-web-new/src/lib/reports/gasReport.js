// Gas cylinder (scale) report: one section per cylinder plus a comparison
// when several are chosen. Works from a platform-neutral payload that the web
// and mobile apps both save with the report, so either can re-open it:
//   { device_id, device_name, tare_kg, capacity_kg, price_per_kg,
//     readings: [[iso_time, net_kg], ...] }
// Usage uses the dashboard's estimator (dailySeries): drops summed per day,
// split at refills and at gaps over 48 h. Days without readings stay missing.
import { dailySeries, daysRemaining, levelPercent, netGasKg, trailingBurnPerDay } from '../gas/gasCore.js';

const REFILL_RISE_KG = 1.5;
const iso = d => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
const startOfDay = s => { const [y, m, d] = s.split('-').map(Number); return new Date(y, m - 1, d); };
const endOfDay = s => { const [y, m, d] = s.split('-').map(Number); return new Date(y, m - 1, d, 23, 59, 59, 999); };
const round = (v, n = 2) => v === null || v === undefined || !Number.isFinite(v) ? null : Math.round(v * 10 ** n) / 10 ** n;

// Builds the saved payload from a /gas/readings/ response (already parsed by liveData).
export function gasPayload(device, data) {
  return {
    device_id: device.device_id, device_name: device.name || device.device_id,
    tare_kg: data.spec.tareKg, capacity_kg: data.spec.capacityKg, price_per_kg: data.pricePerKg,
    readings: data.readings.map(r => [r.at.toISOString(), round(netGasKg(r.weightKg, data.spec.tareKg), 3)]),
  };
}

// The number of days of readings to request so the period (plus one day of
// baseline before it) is covered. The API serves at most 400 days.
export function gasHistoryDays(start, now = new Date()) {
  return Math.max(2, Math.ceil((now - startOfDay(start)) / 86400000) + 2);
}

export function analyseCylinder(p, { start, end, now = new Date() }) {
  const tare = Number(p.tare_kg) || 0, capacity = Number(p.capacity_kg) || 0, price = Number(p.price_per_kg) || 0;
  const from = startOfDay(start), to = endOfDay(end);
  const all = (p.readings || []).map(([t, net]) => ({ at: new Date(t), weightKg: Number(net) + tare }))
    .filter(r => Number.isFinite(+r.at) && Number.isFinite(r.weightKg)).sort((a, b) => a.at - b.at);
  const upToEnd = all.filter(r => r.at <= to);
  const inRange = upToEnd.filter(r => r.at >= from);
  const daily = dailySeries(upToEnd, price).filter(d => d.day >= from && d.day <= to);
  const byDay = new Map(daily.map(d => [iso(d.day), d]));
  const days = [];
  for (let d = new Date(from); d <= to; d.setDate(d.getDate() + 1)) days.push(iso(d));
  // Remaining gas at the last reading of each day; refills are rises over the threshold.
  const lastOfDay = new Map();
  const refills = [];
  inRange.forEach((r, i) => {
    lastOfDay.set(iso(r.at), r);
    const prev = i ? inRange[i - 1] : upToEnd[upToEnd.indexOf(r) - 1];
    if (prev && r.weightKg - prev.weightKg > REFILL_RISE_KG && r.at - prev.at <= 48 * 3600000) refills.push({ at: r.at, addedKg: r.weightKg - prev.weightKg });
  });
  const last = inRange.at(-1) || null;
  const totalKg = daily.reduce((a, d) => a + d.kg, 0), totalCost = daily.reduce((a, d) => a + d.cost, 0);
  const endsToday = iso(now) <= end;
  const burn = endsToday ? trailingBurnPerDay(all.filter(r => r.at <= now), 7, now) : 0;
  const remainingKg = last ? netGasKg(last.weightKg, tare) : null;
  const left = endsToday && remainingKg !== null ? daysRemaining(remainingKg, burn, now) : null;
  return {
    name: p.device_name || p.device_id, deviceId: p.device_id, price, days, daily, byDay, refills,
    remainingByDay: new Map([...lastOfDay].map(([d, r]) => [d, netGasKg(r.weightKg, tare)])),
    totalKg, totalCost, recordedDays: daily.length,
    average: daily.length ? totalKg / daily.length : null,
    peak: daily.reduce((a, d) => !a || d.kg > a.kg ? d : a, null),
    remainingKg, levelPct: last ? levelPercent(last.weightKg, tare, tare + capacity) : null, lastAt: last?.at || null,
    daysLeft: left && Number.isFinite(left.days) ? left.days : null, burn: endsToday && burn > 0 ? burn : null,
  };
}

const chart = (title, unit, type, rows, fields) => ({ title, unit, type, rows, fields: fields.map(([key, name]) => ({ key, name })) });
const fmtDate = d => d.toLocaleString('en-ZA', { day: '2-digit', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit' });

export function gasSections(payloads, period) {
  const cylinders = payloads.map(p => analyseCylinder(p, period));
  const sections = [];
  if (cylinders.length > 1) {
    const total = cylinders.reduce((a, c) => a + c.totalKg, 0), cost = cylinders.reduce((a, c) => a + c.totalCost, 0);
    const top = [...cylinders].sort((a, b) => b.totalKg - a.totalKg)[0];
    sections.push({ title: 'All gas cylinders', note: 'Gas used is measured from scale readings: weight drops added up per day, not counting refills or gaps over 48 hours. Days without readings are not counted as zero use.',
      insights: total > 0 ? [`${top.name} used the most gas: ${round(top.totalKg, 1)} kg of ${round(total, 1)} kg.`] : ['No gas use was measured in this period.'],
      metrics: [['Cylinders', cylinders.length], ['Gas used (kg)', round(total)], ['Gas cost (R)', round(cost)], ['Refills detected', cylinders.reduce((a, c) => a + c.refills.length, 0)]],
      charts: [chart('Gas used by cylinder', 'kg', 'bar', cylinders.map(c => ({ label: c.name, kg: round(c.totalKg) })), [['kg', 'Gas used']])],
      tables: [{ title: 'Cylinder summary', heads: ['Cylinder', 'Gas used (kg)', 'Cost (R)', 'Days with readings', 'Refills', 'Remaining (kg)', 'Level (%)'],
        rows: cylinders.map(c => [c.name, round(c.totalKg), round(c.totalCost), `${c.recordedDays} of ${c.days.length}`, c.refills.length, round(c.remainingKg), round(c.levelPct, 0)]) }] });
  }
  for (const c of cylinders) {
    const insights = [];
    if (c.peak && c.peak.kg > 0) insights.push(`Highest use: ${round(c.peak.kg, 2)} kg on ${iso(c.peak.day)}.`);
    if (c.daysLeft !== null) insights.push(`At the last 7 days' rate (${round(c.burn, 2)} kg a day), the remaining ${round(c.remainingKg, 1)} kg lasts about ${Math.round(c.daysLeft)} more days.`);
    if (c.recordedDays < c.days.length) insights.push(`${c.days.length - c.recordedDays} of ${c.days.length} days have no measured use (no readings, or only a refill or gap that day).`);
    if (c.levelPct !== null && c.levelPct < 20) insights.push(`Gas level was ${Math.round(c.levelPct)}% at the last reading: plan a refill.`);
    sections.push({
      title: c.name,
      note: `${c.deviceId} · Gas cylinder. ${c.lastAt ? `Last reading in this period: ${fmtDate(c.lastAt)}.` : 'No readings in this period.'} Cost uses R${round(c.price, 2)} per kg.`,
      insights,
      metrics: [['Gas used (kg)', round(c.totalKg)], ['Gas cost (R)', round(c.totalCost)], ['Average per day with use (kg)', round(c.average)], ['Refills detected', c.refills.length],
        ['Remaining (kg)', round(c.remainingKg)], ['Level (%)', round(c.levelPct, 0)], ...(c.daysLeft !== null ? [['Days of gas left (est.)', Math.round(c.daysLeft)]] : [])],
      charts: [
        chart('Daily gas use', 'kg', 'bar', c.days.map(d => ({ label: d, kg: c.byDay.has(d) ? round(c.byDay.get(d).kg) : null })), [['kg', 'Gas used']]),
        chart('Gas remaining at end of day', 'kg', 'line', c.days.map(d => ({ label: d, kg: c.remainingByDay.has(d) ? round(c.remainingByDay.get(d)) : null })), [['kg', 'Remaining']]),
      ],
      tables: [
        { title: 'Daily usage', heads: ['Date', 'Gas used (kg)', 'Cost (R)'], rows: c.daily.map(d => [iso(d.day), round(d.kg), round(d.cost)]) },
        { title: 'Refills', heads: ['When', 'Gas added (kg)'], rows: c.refills.map(r => [fmtDate(r.at), round(r.addedKg)]) },
      ],
    });
  }
  return sections;
}
