import test from 'node:test';
import assert from 'node:assert/strict';
import { analyseCylinder, gasHistoryDays, gasSections } from '../src/lib/reports/gasReport.js';
import { groupSavedReports, makeReport, reportTypeOf, storedReport } from '../src/lib/reports/reportModel.js';
import { buildReportPdf } from '../src/lib/reports/reportPdf.js';
import { buildReportXlsx } from '../src/lib/reports/reportXlsx.js';

const at = (d, h) => new Date(2026, 11, d, h).toISOString();
// Net kg: 10 -> 9 -> 8.5 on day 1, 8 -> 7 on day 2, refill to 19 on day 3 then 18.4, nothing on day 4.
const cylinder = (over = {}) => ({
  device_id: 'GAS-1', device_name: 'Kitchen 19 kg', tare_kg: 15, capacity_kg: 19, price_per_kg: 30,
  readings: [[at(1, 6), 10], [at(1, 12), 9], [at(1, 20), 8.5], [at(2, 9), 8], [at(2, 18), 7], [at(3, 8), 19], [at(3, 20), 18.4]],
  ...over,
});
const period = { start: '2026-12-01', end: '2026-12-04', now: new Date(2026, 11, 4, 12) };

test('daily gas use sums drops per day, ignores the refill and leaves days without readings missing', () => {
  const c = analyseCylinder(cylinder(), period);
  const kg = Object.fromEntries([...c.byDay].map(([d, p]) => [d, Math.round(p.kg * 100) / 100]));
  assert.deepEqual(kg, { '2026-12-01': 1.5, '2026-12-02': 1.5, '2026-12-03': 0.6 });
  assert.equal(c.days.length, 4);
  assert.equal(c.recordedDays, 3);
  assert.equal(c.refills.length, 1);
  assert.ok(Math.abs(c.refills[0].addedKg - 12) < 1e-9);
  assert.ok(Math.abs(c.totalCost - 3.6 * 30) < 1e-9);
  assert.ok(Math.abs(c.remainingKg - 18.4) < 1e-9);
  assert.equal(c.remainingByDay.get('2026-12-04'), undefined, 'no reading that day: no remaining value invented');
});

test('the period is honoured at both ends and the history request covers it', () => {
  const c = analyseCylinder(cylinder(), { start: '2026-12-02', end: '2026-12-02', now: new Date(2026, 11, 9) });
  assert.deepEqual([...c.byDay.keys()], ['2026-12-02']);
  assert.ok(Math.abs(c.totalKg - 1.5) < 1e-9, 'the first day uses the previous evening as its baseline');
  assert.equal(c.daysLeft, null, 'no runs-out estimate for a period that ended in the past');
  assert.equal(gasHistoryDays('2026-12-01', new Date(2026, 11, 13, 10)), 15);
});

test('several cylinders get a comparison section first; every section exports to PDF and Excel', () => {
  const sections = gasSections([cylinder(), cylinder({ device_id: 'GAS-2', device_name: 'Grill 9 kg', readings: [[at(1, 6), 5], [at(1, 18), 4]] })], period);
  assert.deepEqual(sections.map(s => s.title), ['All gas cylinders', 'Kitchen 19 kg', 'Grill 9 kg']);
  assert.deepEqual(sections[0].tables[0].rows.map(r => [r[0], r[1]]), [['Kitchen 19 kg', 3.6], ['Grill 9 kg', 1]]);
  const report = makeReport({ kind: 'gas_consumption', start: period.start, end: period.end, gas: [cylinder()], generatedAt: period.now.toISOString() });
  assert.equal(report.title, 'Gas cylinders');
  assert.ok(buildReportPdf(report).getNumberOfPages() >= 1);
  assert.ok(buildReportXlsx(report).length > 0);
});

test('a gas report saved by the mobile app (no web snapshot) re-opens from its shared data', () => {
  const record = { report_type: 'gas_consumption', start_date: '2026-12-01T00:00:00Z', end_date: '2026-12-04T23:59:59Z', report_data: { summary: { report_kind: 'gas_consumption' }, gas_report: { version: 1, start: '2026-12-01', end: '2026-12-04', cylinders: [cylinder()] } } };
  const report = storedReport(record);
  assert.equal(report.sections[0].title, 'Kitchen 19 kg');
  assert.equal(report.sections[0].metrics[0][1], 3.6);
});

test('saved reports are grouped by type in report-type order, including older and mobile type names', () => {
  const groups = groupSavedReports([
    { report_type: 'gas_consumption' }, { report_type: 'maintenance' }, { report_type: 'comprehensive_analytics' },
    { report_type: 'maintenance_report' }, { report_type: 'temperature_analytics' }, { report_type: 'mystery_kind' },
  ]);
  assert.deepEqual(groups.map(g => [g.title, g.reports.length]), [['Operations overview', 1], ['Maintenance review', 2], ['Gas cylinders', 1], ['Temperature analysis', 1], ['Mystery kind', 1]]);
  assert.equal(reportTypeOf('compliance_report').title, 'Operational review');
});

test('equipment-type reports cover only their equipment and keep their own title', async () => {
  const { equipmentFor, isReadingsKind, reportTypes } = await import('../src/lib/reports/reportModel.js');
  const devices = [{ device_id: 'R1', device_type: 'device1' }, { device_id: 'C1', device_type: 'device4' }, { device_id: 'G1', device_type: 'gas_cylinder' }, { device_id: 'I1', device_type: 'device3' }];
  assert.deepEqual(equipmentFor('refrigeration', devices).map(d => d.device_id), ['R1']);
  assert.deepEqual(equipmentFor('compressor', devices).map(d => d.device_id), ['C1']);
  assert.deepEqual(equipmentFor('device_performance', devices).map(d => d.device_id), ['R1', 'C1', 'I1']);
  assert.ok(isReadingsKind('pressure') && isReadingsKind('device_performance') && !isReadingsKind('gas_consumption') && !isReadingsKind('alerts_summary'));
  const data = { temperature_analytics: { labels: ['2026-12-01'], avg_air_temperature: [3.5] } };
  const report = makeReport({ kind: 'refrigeration', start: '2026-12-01', end: '2026-12-01', telemetry: [
    { device: { device_id: 'R1', name: 'Cold room', device_type: 'device1' }, data },
    { device: { device_id: 'C1', name: 'Compressor', device_type: 'device4' }, data: {} },
  ] });
  assert.equal(report.title, 'Refrigeration');
  assert.deepEqual(report.sections.map(s => s.title), ['Cold room']);
  assert.deepEqual(reportTypes.filter(t => t.group === 'equipment').map(t => t.title), ['Equipment performance', 'Refrigeration', 'Temperature zones', 'Ice production', 'Compressors', 'Pressure', 'Gas cylinders']);
  assert.equal(groupSavedReports([{ report_type: 'compressor' }, { report_type: 'refrigeration' }]).map(g => g.title).join(), 'Refrigeration,Compressors');
});
