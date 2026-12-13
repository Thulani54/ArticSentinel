import { jsPDF } from 'jspdf';
import autoTableModule from 'jspdf-autotable';
const autoTable = typeof autoTableModule === 'function' ? autoTableModule : autoTableModule.default;
import { chartStatistics, chartCoverage, fmt, number } from './reportModel.js';

const palette = ['#2a78d6', '#eb6834', '#1b8b6b', '#bd8300', '#ae4d7b', '#008300', '#4a3aa7', '#d03b3b'];
// Standard PDF fonts cover Latin-1. Normalize punctuation used by UI copy.
const clean = s => String(s ?? 'Not available').replace(/[–—]/g, '-').replace(/→/g, 'to').replace(/[’‘]/g, "'").replace(/[“”]/g, '"').replace(/[^\x20-\xff\n]/g, '');
// A long series is split across charts of 31 buckets. Title each part with the
// period it covers (source labels, not bucket positions) and "part n of N".
const MONTHS = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
export function bucketLabel(value) {
  const m = /^(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2}))?/.exec(String(value || ''));
  if (!m) return String(value ?? '');
  return `${m[3]} ${MONTHS[Number(m[2]) - 1] || m[2]} ${m[1]}${m[4] ? ` ${m[4]}:${m[5]}` : ''}`;
}
export function chartPartSubtitle(rows, part, parts) {
  const first = bucketLabel(rows[0]?.label), last = bucketLabel(rows.at(-1)?.label);
  const span = first && last ? (first === last ? first : `${first} to ${last}`) : '';
  return `${span ? `${span} · ` : ''}part ${part} of ${parts}`;
}

// Counts, and estimated kilograms, get whole-number axis steps.
const COUNT_UNITS = new Set(['cycles', 'readings', 'alerts', 'work orders', 'devices', 'kg']);
// Units that can be added up across the hours of a day.
const DAY_TOTALS = { cycles: n => `Total harvests this day: ${fmt(n)}`, kg: n => `Total estimated output this day: ${fmt(n)} kg` };
// The total under an hourly chart of a summable unit. Hours without data are
// not counted as zero: the total says how many hours it covers.
export function dayTotal(c) {
  const label = DAY_TOTALS[c.unit];
  if (!label || c.fields.length !== 1) return null;
  const values = c.rows.map(r => number(r[c.fields[0].key])).filter(v => v !== null);
  if (!values.length) return null;
  const sum = values.reduce((a, b) => a + b, 0);
  let total = label(sum);
  if (c.unit === 'cycles' && number(c.kgPerHarvest) > 0) total += ` · Estimated ice output: ${fmt(sum * number(c.kgPerHarvest))} kg`;
  return values.length === c.rows.length ? total : `${total} (${values.length} of ${c.rows.length} hours reported)`;
}

// Hourly series are drawn one calendar day per chart on a fixed 00-23 axis so
// every bar or point sits above its own hour. Hours the source did not return
// stay empty (a gap), never zero. Returns null when the series is not hourly
// (daily buckets, or sub-hourly buckets that would need aggregating).
const DAYS = ['Sunday','Monday','Tuesday','Wednesday','Thursday','Friday','Saturday'];
export function hourlyDays(c) {
  const byHour = new Map();
  for (const r of c.rows) {
    const m = /^(\d{4}-\d{2}-\d{2})[T ](\d{2}):(\d{2})/.exec(String(r.label || ''));
    if (!m || m[3] !== '00') return null;
    const key = `${m[1]}T${m[2]}`;
    if (byHour.has(key)) return null;
    byHour.set(key, r);
  }
  if (!byHour.size) return null;
  const dates = [...new Set([...byHour.keys()].map(k => k.slice(0, 10)))].sort();
  return dates.map(date => {
    const [yy, mm, dd] = date.split('-').map(Number);
    return { date, weekday: DAYS[new Date(Date.UTC(yy, mm - 1, dd)).getUTCDay()],
      rows: Array.from({ length: 24 }, (_, h) => {
        const hour = String(h).padStart(2, '0'), source = byHour.get(`${date}T${hour}`);
        return { ...Object.fromEntries(c.fields.map(f => [f.key, null])), ...source, label: `${date}T${hour}:00`, hour };
      }) };
  });
}

export function buildReportPdf(report, { includeData = false } = {}) {
  const doc = new jsPDF({ unit: 'pt', format: 'a4', compress: true });
  const width = doc.internal.pageSize.getWidth(), height = doc.internal.pageSize.getHeight(), left = 40, usable = width - 80;
  let y = 122;
  const text = (s, x, top, size = 10, bold = false, color = '#173648', options = {}) => {
    doc.setFont('helvetica', bold ? 'bold' : 'normal'); doc.setFontSize(size); doc.setTextColor(color); doc.text(clean(s), x, top, options);
  };
  const header = () => {
    doc.setFillColor('#173648'); doc.rect(0, 0, width, 92, 'F');
    text('Artic Sentinel', left, 31, 15, true, '#ffffff');
    text(report.title, left, 58, 21, true, '#ffffff');
    text(`${report.start} to ${report.end}`, left, 78, 9, false, '#dce7ed');
    text(clean(report.company).slice(0, 45), width - left, 31, 9, false, '#dce7ed', { align: 'right' });
  };
  const page = () => { doc.addPage(); y = 122; };
  const room = size => { if (y + size > height - 65) page(); };
  const paragraph = (s, color = '#607686') => {
    doc.setFont('helvetica', 'normal'); doc.setFontSize(9);
    const lines = doc.splitTextToSize(clean(s), usable);
    for (const line of lines) { room(16); text(line, left, y, 9, false, color); y += 13; }
    y += 8;
  };
  const heading = title => { doc.setFont('helvetica', 'bold'); doc.setFontSize(15); const lines = doc.splitTextToSize(clean(title), usable); room(lines.length * 19 + 20); text(lines.join('\n'), left, y, 15, true); y += lines.length * 19 + 6; };
  const table = (title, heads, rows) => {
    room(rows.length ? 85 : 42); text(title, left, y, 11, true); y += 13;
    if (!rows.length) { paragraph('No recorded entries for this period.'); return; }
    autoTable(doc, { startY: y, margin: { top: 115, bottom: 56, left, right: left }, head: [heads.map(clean)], body: rows.map(r => r.map(clean)), styles: { fontSize: 8, cellPadding: 6, overflow: 'linebreak', textColor: '#173648' }, headStyles: { fillColor: '#173648', textColor: '#ffffff' }, alternateRowStyles: { fillColor: '#f1f6f9' } });
    y = doc.lastAutoTable.finalY + 25;
  };
  function drawChart(c) {
    const values = c.rows.flatMap(r => c.fields.map(f => number(r[f.key]))).filter(v => v !== null);
    if (!values.length) { room(50); text(c.title, left, y, 11, true); y += 17; paragraph('No recorded measurements were returned for this section.'); return; }
    const legendRows = Math.ceil((c.fields.length + (c.hourAxis ? 1 : 0)) / 3);
    const block = 220 + legendRows * 14;
    room(block + (c.hourAxis ? 10 : 65 + c.fields.length * 21) + (c.subtitle ? 13 : 0));
    text(c.title, left, y, 12, true);
    text(c.unit || 'Recorded values', width - left, y, 9, false, '#607686', { align: 'right' });
    if (c.subtitle) { text(c.subtitle, left, y + 13, 8.5, false, '#607686'); y += 13; }
    const top = y + 25, bottom = top + 130, x0 = left + 42, x1 = width - left - 8, plotW = x1 - x0;
    if (!values.length) {
      doc.setFillColor('#f1f6f9'); doc.roundedRect(left, top, usable, 165, 8, 8, 'F');
      text('No recorded measurements in this period', width / 2, top + 80, 11, false, '#607686', { align: 'center' });
    } else {
      let lo = Math.min(0, ...values), hi = Math.max(0, ...values);
      if (hi === lo) hi = lo + 1;
      // Counts (and kg with whole values or a wide range) get whole-number gridlines; small
      // fractional amounts such as daily gas use keep fractional steps so bars stay readable.
      if (COUNT_UNITS.has(c.unit) && (c.unit !== 'kg' || values.every(Number.isInteger) || hi - lo >= 8)) {
        const step = Math.max(1, Math.ceil((hi - lo) / 4));
        lo = Math.floor(lo / step) * step; hi = lo + step * 4;
      }
      const py = v => bottom - (v - lo) / (hi - lo) * 130;
      const px = i => c.type === 'bar' ? x0 + (i + .5) * plotW / c.rows.length : x0 + i * plotW / Math.max(1, c.rows.length - 1);
      if (c.hourAxis) c.rows.forEach((r, i) => {
        if (c.fields.some(f => number(r[f.key]) !== null)) return;
        const slot = c.type === 'bar' ? plotW / c.rows.length : plotW / Math.max(1, c.rows.length - 1);
        const from = c.type === 'bar' ? x0 + i * slot : Math.max(x0, px(i) - slot / 2), to = c.type === 'bar' ? from + slot : Math.min(x1, px(i) + slot / 2);
        doc.setFillColor('#eef2f5'); doc.rect(from, top - 4, to - from + .3, bottom - top + 4, 'F');
      });
      for (let i = 0; i <= 4; i++) {
        const v = lo + (hi - lo) * i / 4, yy = py(v);
        doc.setDrawColor('#e4edf2'); doc.setLineWidth(.5); doc.line(x0, yy, x1, yy);
        text(fmt(v), x0 - 7, yy + 3, 8, false, '#607686', { align: 'right' });
      }
      c.fields.forEach((f, j) => {
        doc.setDrawColor(palette[j % 8]); doc.setFillColor(palette[j % 8]); doc.setLineWidth(1.4);
        let prior = null;
        c.rows.forEach((r, i) => {
          const v = number(r[f.key]);
          if (v === null) { prior = null; return; }
          const x = px(i), yy = py(v);
          if (c.type === 'bar') {
            const group = plotW / Math.max(1, c.rows.length) * .75, w = group / c.fields.length;
            // Print the recorded value on single-series bars (a 0 sits on the baseline).
            if (v !== 0) { // The axis is the zero baseline; never invent a visible bar.
              doc.setFillColor(palette[j % 8]);
              doc.rect(x - group / 2 + j * w, Math.min(yy, py(0)), Math.max(.4, w - 1), Math.abs(py(0) - yy), 'F');
            }
            if (c.fields.length === 1 && c.rows.length <= 31) text(fmt(v), x, v < 0 ? yy + 8 : yy - 3, 6.5, false, '#173648', { align: 'center' });
          } else {
            if (prior) doc.line(prior[0], prior[1], x, yy);
            if (c.rows.length < 35 || !prior) doc.circle(x, yy, 1.7, 'F');
            prior = [x, yy];
          }
        });
      });
      // Preserve the service's source date/time: parsing through Date would
      // silently shift hourly buckets into the browser's local timezone.
      if (c.hourAxis) {
        c.rows.forEach((r, i) => text(r.hour, px(i), bottom + 13, 7, false, '#607686', { align: 'center' }));
        text('Hour of day', x1, bottom + 26, 7, false, '#607686', { align: 'right' });
        const total = dayTotal(c);
        if (total) text(total, left, bottom + 27, 9, true);
      }
      const dateParts = value => /^(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2}))?/.exec(String(value || ''));
      const temporal = c.rows.some(r => dateParts(r.label));
      const sparse = [...new Set([0, Math.floor((c.rows.length - 1) / 2), c.rows.length - 1])];
      const indices = temporal || c.rows.length > 7 ? sparse : c.rows.map((_, i) => i);
      if (!c.hourAxis) indices.forEach((i, tick) => {
        const raw = String(c.rows[i]?.label || '');
        const parts = dateParts(raw);
        const align = indices.length === 1 && c.type === 'bar' ? 'center' : tick === 0 ? 'left' : tick === indices.length - 1 ? 'right' : 'center';
        const previousX = tick > 0 ? px(indices[tick - 1]) : x0;
        const nextX = tick + 1 < indices.length ? px(indices[tick + 1]) : x1;
        const slot = Math.max(20, indices.length === 1 ? plotW :
          tick === 0 ? nextX - px(i) - 10 : tick === indices.length - 1 ? px(i) - previousX - 10 :
          Math.min(px(i) - previousX, nextX - px(i)) - 10);
        let lines;
        if (parts) {
          const month = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][Number(parts[2]) - 1] || parts[2];
          lines = [`${parts[3]} ${month} ${parts[1]}`, ...(parts[4] ? [`${parts[4]}:${parts[5]}`] : [])];
        } else {
          doc.setFont('helvetica', 'normal'); doc.setFontSize(8);
          const wrapped = doc.splitTextToSize(clean(raw), slot);
          lines = wrapped.slice(0, 2);
          if (wrapped.length > 2) {
            let last = lines[1];
            while (last && doc.getTextWidth(`${last}...`) > slot) last = last.slice(0, -1);
            lines[1] = `${last}...`;
          }
        }
        text(lines.join('\n'), px(i), bottom + 16, 8, false, '#607686', { align });
      });
    }
    c.fields.forEach((f, i) => {
      const x = left + (i % 3) * usable / 3, yy = bottom + 40 + Math.floor(i / 3) * 14;
      doc.setFillColor(palette[i % 8]); doc.circle(x + 3, yy - 3, 3, 'F'); text(f.name.slice(0, 25), x + 12, yy, 8);
    });
    if (c.hourAxis && c.rows.some(r => c.fields.every(f => number(r[f.key]) === null))) {
      const i = c.fields.length, x = left + (i % 3) * usable / 3, yy = bottom + 40 + Math.floor(i / 3) * 14;
      doc.setFillColor('#dfe6eb'); doc.rect(x, yy - 6, 7, 7, 'F'); text('No data returned for that hour', x + 12, yy, 8);
    }
    y += block;
  }
  paragraph(`Generated ${new Date(report.generatedAt).toLocaleString('en-ZA')} by ${report.generatedBy || 'Artic Sentinel'}. Dates follow the selected calendar range; chart labels retain the source time buckets.`);
  if (report.errors.length) {
    heading('Data availability');
    report.errors.forEach(error => paragraph(error, '#a33b28'));
  }
  for (const [index, section] of report.sections.entries()) {
    if (index) page();
    heading(section.title); paragraph(section.note);
    if (section.insights?.length) {
      room(35); text('Report findings', left, y, 11, true); y += 19;
      section.insights.forEach(insight => paragraph(insight, '#236657'));
    }
    const metrics = section.metrics || [];
    for (let i = 0; i < metrics.length; i += 4) {
      room(68);
      metrics.slice(i, i + 4).forEach(([name, value], n) => {
        const x = left + n * usable / 4;
        text(fmt(value), x, y + 12, number(value) === null ? 12 : 19, true);
        const lines = doc.splitTextToSize(clean(name), usable / 4 - 10);
        text(lines.join('\n'), x, y + 30, 8, false, '#607686');
      }); y += 67;
    }
    const sectionCharts = section.charts || [];
    const hasChartData = sectionCharts.some(c => c.rows.some(r => c.fields.some(f => number(r[f.key]) !== null)));
    if (sectionCharts.length && !hasChartData) paragraph('No recorded measurements are available for the charts in this section. Choose another period or check that the equipment is reporting. Missing measurements are not zero readings.');
    for (const c of hasChartData ? sectionCharts : []) {
      const days = hourlyDays(c);
      if (days) {
        days.forEach(d => drawChart({ ...c, rows: d.rows, hourAxis: true, subtitle: `${d.weekday} ${bucketLabel(d.date)} · hourly${days.length > 1 ? ` · day ${days.indexOf(d) + 1} of ${days.length}` : ''}` }));
      } else if (c.rows.length > 31) {
        const parts = Math.ceil(c.rows.length / 31);
        for (let offset = 0, part = 1; offset < c.rows.length; offset += 31, part++) {
          const rows = c.rows.slice(offset, offset + 31);
          drawChart({ ...c, subtitle: chartPartSubtitle(rows, part, parts), rows });
        }
      } else drawChart(c);
      const stats = chartStatistics(c).filter(s => s.count);
      if (stats.length) table('Chart summary (recorded buckets)', ['Series', 'Available buckets', `Min (${c.unit})`, `Mean (${c.unit})`, `Max (${c.unit})`, `Last bucket (${c.unit})`], stats.map(s => [s.name, `${s.count} / ${c.rows.length}`, fmt(s.min), fmt(s.mean), fmt(s.max), fmt(chartCoverage(c).find(x => x.name === s.name)?.latest)]));
      if (includeData) table(`${c.title}: source buckets`, ['Period', ...c.fields.map(f => `${f.name} (${c.unit})`)], c.rows.map(r => [r.label, ...c.fields.map(f => fmt(r[f.key]))]));
    }
    for (const t of section.tables || []) table(t.title, t.heads, t.rows);
  }
  if (!report.sections.length) paragraph('No report data is available. Refresh the report or choose another period.');
  const count = doc.getNumberOfPages();
  for (let n = 1; n <= count; n++) {
    doc.setPage(n); header(); doc.setDrawColor('#e4edf2'); doc.line(left, height - 40, width - left, height - 40);
    text(`Artic Sentinel | ${report.start} to ${report.end}`, left, height - 25, 8, false, '#607686');
    text(`${n} / ${count}`, width - left, height - 25, 8, false, '#607686', { align: 'right' });
  }
  return doc;
}
