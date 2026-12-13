// Report exports for the gas dashboard — CSV + PDF, mirroring
// lib/gasmon/gas_report.dart's behaviour (PDF for print/sharing, CSV raw).

import { levelPercent, netGasKg } from './gasCore.js';
import { gasReportModel } from './gasReportModel.js';

function downloadBlob(blob, filename) {
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  a.remove();
  URL.revokeObjectURL(url);
}

const stamp = () => new Date().toISOString().slice(0, 10);

export function downloadGasCsv(device, data) {
  const rows = [['timestamp', 'weight_kg', 'net_kg', 'level_pct']];
  for (const r of data.readings) {
    rows.push([
      r.at.toISOString(),
      r.weightKg.toFixed(2),
      netGasKg(r.weightKg, data.spec.tareKg).toFixed(2),
      levelPercent(r.weightKg, data.spec.tareKg, data.spec.fullKg).toFixed(1),
    ]);
  }
  const csv = rows.map((r) => r.join(',')).join('\n');
  downloadBlob(new Blob([csv], { type: 'text/csv;charset=utf-8' }), `gas-report-${device.device_id}-${stamp()}.csv`);
}

export async function buildGasPdf(device, data, usage, rangeDays, now = new Date()) {
  const { jsPDF } = await import('jspdf');
  const tableModule = await import('jspdf-autotable');
  const autoTable = typeof tableModule.default === 'function' ? tableModule.default : tableModule.default.default;
  const m = gasReportModel(data, usage, rangeDays, now);
  const doc = new jsPDF({ unit: 'pt', format: 'a4' });
  const W = doc.internal.pageSize.getWidth(), H = doc.internal.pageSize.getHeight();
  const navy = [34,43,69], teal = [19,133,117], muted = [96,113,129];
  const date = d => d.toLocaleDateString('en-ZA', {day:'2-digit',month:'short',year:'numeric'});
  const decimal = (n,unit='') => Number.isFinite(n) ? `${n.toFixed(2)}${unit}` : 'Unavailable';
  const write = (text,x,y,size=10,color=navy,bold=false) => {
    doc.setFont('helvetica',bold?'bold':'normal'); doc.setFontSize(size); doc.setTextColor(...color); doc.text(String(text),x,y);
  };
  const wrap = (text,x,y,width,size=9,color=muted) => {
    doc.setFont('helvetica','normal'); doc.setFontSize(size); doc.setTextColor(...color);
    doc.text(doc.splitTextToSize(text,width),x,y);
  };
  const section = (title,subtitle,y) => {write(title,40,y,13,navy,true);write(subtitle,40,y+16,8,muted);};
  const chart = (title,subtitle,top,values,bars=false) => {
    section(title,subtitle,top);
    const x=74,y=top+34,w=W-120,h=102;
    const maximum=values.flat().reduce((largest,p)=>Math.max(largest,p.kg),1);
    const tx=t=> x+(Math.min(+m.end,Math.max(+m.start,+t))-m.start)/Math.max(86400000,m.end-m.start)*w;
    const ty=n=>y+h-(n/maximum)*h;
    for(let i=0;i<=4;i++) { const v=maximum*i/4; doc.setDrawColor(226,232,237);doc.setLineWidth(.5);doc.line(x,ty(v),x+w,ty(v));write(v.toFixed(maximum<10?1:0),40,ty(v)+3,8,muted); }
    if(!values.flat().length) {write('No readings available for this period',x+75,y+58,10,muted);}
    doc.setDrawColor(...teal);doc.setFillColor(...teal);doc.setLineWidth(1.5);
    for(const segment of values) {
      if(bars) {const bw=Math.max(1,Math.min(16,w/Math.max(rangeDays,1)*.7)); for(const p of segment) {
        const bx=Math.min(tx(p.day),x+w-bw);
        if(p.kg===0) doc.circle(bx+bw/2,ty(0),1.5,'F');
        else doc.rect(bx,ty(p.kg),bw,y+h-ty(p.kg),'F');
      }} else {for(let i=0;i<segment.length;i++) {const p=segment[i];if(i)doc.line(tx(segment[i-1].at),ty(segment[i-1].kg),tx(p.at),ty(p.kg));if(segment.length<30)doc.circle(tx(p.at),ty(p.kg),1.7,'F');}}
    }
    write(date(m.start),x,y+h+15,8,muted);
    doc.setFontSize(8);doc.text(date(m.end),x+w,y+h+15,{align:'right'});
  };
  doc.setProperties({title:`Gas monitoring report - ${device.name}`,author:'Artic Sentinel',subject:'Gas consumption and remaining-weight history'});
  doc.setFillColor(...navy);doc.rect(0,0,W,119,'F');
  write('Artic Sentinel',40,29,11,[255,255,255],true);
  write('Gas monitoring report',40,58,22,[255,255,255],true);
  doc.setFontSize(10);doc.setTextColor(215,226,235);
  doc.text(doc.splitTextToSize(`${device.name} / ${device.device_id}${device.location ? ' / '+device.location : ''}`,W-80).slice(0,2),40,79);
  write(`${date(m.start)} - ${date(m.end)}  |  Generated ${now.toLocaleString('en-ZA')}`,40,107,8,[215,226,235]);
  const cards=[['Consumption',m.daily.length?decimal(m.totalKg,' kg'):'Unavailable','Selected period'],
    ['Estimated cost',m.daily.length?'R'+decimal(m.totalCost):'Unavailable','At R'+decimal(data.pricePerKg)+'/kg'],
    ['Gas remaining',m.latestNetKg==null?'Unavailable':decimal(m.latestNetKg,' kg'),'Last selected reading'],
    ['Recorded-day avg.',m.average==null?'Unavailable':decimal(m.average,' kg'),m.recordedDays?'Total / '+m.recordedDays+' recorded days':'No recorded days']];
  cards.forEach(([label,value,note],i)=>{const x=40+i*131;doc.setFillColor(244,247,249);doc.roundedRect(x,137,123,76,5,5,'F');write(label,x+10,155,8,muted);write(value,x+10,178,14,navy,true);wrap(note,x+10,194,104,7);});
  const last=m.readings.at(-1)?.at;
  write(`Estimates available: ${m.recordedDays} of ${m.days} days. ${last ? 'Last reading: '+last.toLocaleString('en-ZA') : 'No latest reading available.'}`,40,234,8,muted);
  chart('Daily gas consumption','kg per day. Missing dates are not treated as zero consumption.',264,[m.daily],true);
  chart('Gas remaining over time','Net kg, excluding cylinder tare. Lines break at refills and gaps longer than 48 hours.',454,m.segments);
  section('Reading this report','Estimates use the same consumption series as the dashboard.',654);
  wrap('Small weight fluctuations cancel within each daily segment. Refills restart the baseline; long offline gaps remain unmeasured. Today is a partial day. Temperature drift and calibration can affect the estimate. Costs use the configured price and are not invoices.',40,686,W-80,9);
  if(m.peak) write(`Peak day: ${date(m.peak.day)} / ${decimal(m.peak.kg,' kg')}    Possible refill rises: ${m.refills}`,40,742,9,navy,true);
  if(m.daily.length) {
    doc.addPage();
    section('Consumption analysis',`${device.name} / ${device.device_id} / ${date(m.start)} - ${date(m.end)}`,52);
    const rows=[
      ['Prior recorded-day average', m.priorAverage==null?'Unavailable':decimal(m.priorAverage,' kg'), `${m.priorDayCount} recorded days, excluding today`],
      ['Days with estimates', `${m.recordedDays} / ${m.days}`, `${m.coveragePercent.toFixed(0)}% of selected dates`],
      ['Days without estimates', String(m.missingDays), 'No usage inferred for missing days'],
    ];
    rows.forEach(([label,value,note],i)=>{const x=40+i*175;doc.setFillColor(244,247,249);doc.roundedRect(x,88,166,83,5,5,'F');write(label,x+10,108,8,muted);write(value,x+10,131,16,navy,true);wrap(note,x+10,150,145,7);});
    section('Daily estimate availability','Availability describes daily estimates, not continuous sensor uptime.',204);
    const cw=(W-80)/m.days;
    m.coverage.forEach((d,i)=>{doc.setFillColor(...(d.recorded?(d.partial?[201,137,42]:teal):[230,235,239]));doc.rect(40+i*cw,239,Math.max(.2,cw-Math.min(2,cw*.15)),17,'F');});
    write('Recorded day',40,273,8,teal);write('Today: partial day',158,273,8,[159,103,21]);write('No estimate',300,273,8,muted);
    chart('Cumulative recorded consumption','kg from available daily estimates. Breaks mark dates without estimates.',310,m.cumulative);
    section('Highest recorded days','A partial day can appear here; no unmeasured consumption is added.',503);
    autoTable(doc,{startY:532,margin:{left:40,right:40},head:[['Date','Usage (kg)','Cost (R)','Share of recorded use']],
      body:m.topDays.length?m.topDays.map(p=>[date(p.day)+(p.day.toDateString()===now.toDateString()?' (partial)':''),p.kg.toFixed(2),p.cost.toFixed(2),`${(p.kg/m.totalKg*100).toFixed(1)}%`]):[['All recorded days show zero use','0.00','0.00','-']],
      styles:{fontSize:8,cellPadding:7},headStyles:{fillColor:navy},columnStyles:{1:{halign:'right'},2:{halign:'right'},3:{halign:'right'}},alternateRowStyles:{fillColor:[246,248,250]}});
    const noteY=Math.max(660,doc.lastAutoTable.finalY+25);
    wrap(`Data quality: ${m.readings.length} weight readings in the selected period; ${m.longGaps} gaps longer than 48 hours; ${m.refills} possible refill rises above 1.5 kg. A rise is not a confirmed cylinder replacement.`,40,noteY,W-80,9);
    wrap('Averages divide only by dates with an estimate. The prior recorded-day average excludes today, but a recorded day can still have gaps. Cumulative usage is the sum of recorded estimates, not a prediction of total use during missing periods.',40,noteY+43,W-80,9);
  }
  if(m.daily.length) {
  doc.addPage();
  section('Daily consumption ledger',`${device.name} / ${device.device_id}`,52);
  wrap(`Cylinder capacity: ${decimal(data.spec.fullKg-data.spec.tareKg,' kg')}  |  Tare: ${decimal(data.spec.tareKg,' kg')}  |  Assumed price: R${decimal(data.pricePerKg)}/kg. Local dates. * Today is partial; running totals exclude missing dates.`,40,87,W-80,9);
  autoTable(doc, {
    startY:119,margin:{left:40,right:40,top:45,bottom:52},
    head:[['Date','Consumption (kg)','Estimated cost (R)','Running total (kg)']],
    body:m.ledger.length?m.ledger.map(p=>[date(p.day)+(p.day.toDateString()===now.toDateString()?' *':''),p.kg.toFixed(2),p.cost.toFixed(2),p.cumulativeKg.toFixed(2)]):[['No measured daily consumption','-','-','-']],
    foot:m.daily.length?[['Total',m.totalKg.toFixed(2),m.totalCost.toFixed(2),m.totalKg.toFixed(2)]]:undefined,
    showFoot:'lastPage',styles:{fontSize:9,cellPadding:8,lineColor:[228,234,239],lineWidth:0.3},
    headStyles:{fillColor:navy},footStyles:{fillColor:[232,244,241],textColor:navy},
    columnStyles:{1:{halign:'right'},2:{halign:'right'},3:{halign:'right'}},alternateRowStyles:{fillColor:[246,248,250]},
  });
  } else {
    wrap('No daily estimates were returned. Try a longer period and check that the scale is reporting.',40,742,W-80,9);
  }
  const pageCount=doc.getNumberOfPages();
  for(let p=1;p<=pageCount;p++) {doc.setPage(p);doc.setDrawColor(219,227,232);doc.line(40,H-38,W-40,H-38);write('Artic Sentinel | Gas monitoring',40,H-23,8,muted);doc.text(`${p} / ${pageCount}`,W-40,H-23,{align:'right'});}
  return doc;
}

export async function downloadGasPdf(device, data, usage, rangeDays) {
  const doc = await buildGasPdf(device, data, usage, rangeDays);
  doc.save(`gas-report-${device.device_id}-${stamp()}.pdf`);
}
