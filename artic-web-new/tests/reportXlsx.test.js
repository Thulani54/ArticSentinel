import test from 'node:test';
import assert from 'node:assert/strict';
import { unzipSync, strFromU8 } from 'fflate';
import { makeReport, scopeToDevices } from '../src/lib/reports/reportModel.js';
import { buildReportXlsx, reportSheets } from '../src/lib/reports/reportXlsx.js';

const iceReport = () => makeReport({
  kind: 'ice_production', start: '2026-12-01', end: '2026-12-07', company: 'Test & Co <Ice>',
  devices: [{ device_id: 'ICE-1', name: 'Ice Machine 1', device_type: 'device3' }],
  telemetry: [{ device: { device_id: 'ICE-1', name: 'Ice Machine 1', device_type: 'device3' }, data: { temperature_analytics: { labels: ['d1', 'd2', 'd3'], hs_temp: [0, null, -4.5] } } }],
});

test('xlsx is a valid package with a summary sheet and one sheet per section', () => {
  const files = unzipSync(buildReportXlsx(iceReport()));
  for (const part of ['[Content_Types].xml', '_rels/.rels', 'xl/workbook.xml', 'xl/_rels/workbook.xml.rels', 'xl/styles.xml', 'xl/worksheets/sheet1.xml', 'xl/worksheets/sheet2.xml']) assert.ok(files[part], part);
  const workbook = strFromU8(files['xl/workbook.xml']);
  assert.match(workbook, /name="Summary"/);
  assert.match(workbook, /name="Ice Machine 1"/);
  assert.match(strFromU8(files['xl/worksheets/sheet1.xml']), /Test &amp; Co &lt;Ice&gt;/);
});

test('chart series keep zero and negative readings as numbers and missing readings as empty cells', () => {
  const sheet = reportSheets(iceReport())[1].rows;
  const title = sheet.findIndex(r => String(r[0]?.v || '').startsWith('Temperature trends'));
  const head = title + 1;
  assert.equal(sheet[head][0].v, 'Period');
  const rows = sheet.slice(head + 1, head + 4);
  assert.deepEqual(rows.map(r => r[0]), ['d1', 'd2', 'd3']);
  assert.deepEqual(rows.map(r => r[1]), [0, '', -4.5]);
  const xml = strFromU8(unzipSync(buildReportXlsx(iceReport()))['xl/worksheets/sheet2.xml']);
  assert.match(xml, /<v>-4.5<\/v>/);
  assert.match(xml, /<v>0<\/v>/);
});

test('sheet names are unique, at most 31 characters and free of forbidden characters', () => {
  const report = { title: 'T', company: 'C', start: 'a', end: 'b', generatedAt: new Date().toISOString(), devices: [], errors: [], sections: [
    { title: 'A very long equipment name: cold room [north] / bay 7', metrics: [], charts: [], tables: [] },
    { title: 'A very long equipment name: cold room [north] / bay 7', metrics: [], charts: [], tables: [] },
  ] };
  const names = [...strFromU8(unzipSync(buildReportXlsx(report))['xl/workbook.xml']).matchAll(/name="([^"]+)"/g)].map(m => m[1]);
  assert.equal(new Set(names.map(n => n.toLowerCase())).size, names.length);
  for (const n of names) { assert.ok(n.length <= 31, n); assert.doesNotMatch(n, /[[\]:*?/\\]/); }
});

test('equipment selection limits per-equipment rows but keeps company totals', () => {
  const alerts = { overall_statistics: { total_alerts: 9 }, daily_trend: [{ date: 'd', total_alerts: 9 }], alerts_by_device: [{ device_id: 'A', total_alerts: 4 }, { device_id: 'B', total_alerts: 5 }], recent_active_alerts: [{ device_id: 'B' }] };
  const scoped = scopeToDevices(alerts, ['A']);
  assert.deepEqual(scoped.alerts_by_device, [{ device_id: 'A', total_alerts: 4 }]);
  assert.deepEqual(scoped.recent_active_alerts, []);
  assert.equal(scoped.overall_statistics.total_alerts, 9);
  assert.equal(scoped.daily_trend.length, 1);
  assert.equal(scopeToDevices(alerts, null), alerts);
  const maintenance = scopeToDevices({ maintenance_by_device: [{ device_id: 'A' }, { device_id: 'B' }], overdue_maintenance: [{ device_id: 'B' }], upcoming_maintenance: [{ device_id: 'A' }] }, ['A']);
  assert.deepEqual([maintenance.maintenance_by_device.length, maintenance.overdue_maintenance.length, maintenance.upcoming_maintenance.length], [1, 0, 1]);
});
