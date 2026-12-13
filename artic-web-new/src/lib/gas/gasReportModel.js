import { netGasKg } from './gasCore.js';

const dayNumber = d => Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) / 86400000;
// Presentation only: consumption is supplied by the dashboard's shared estimator.
// Missing days remain absent, and level lines stop at offline gaps or refills.
export function gasReportModel(data, usage, rangeDays, now = new Date()) {
  const days = Number.isFinite(rangeDays) ? Math.max(1, Math.floor(rangeDays)) : 1;
  const start = new Date(now.getFullYear(), now.getMonth(), now.getDate());
  start.setDate(start.getDate() - days + 1);
  const daily = (usage?.daily ?? []).filter(p => p.day instanceof Date && Number.isFinite(+p.day)
    && p.day >= start && p.day <= now && Number.isFinite(p.kg) && Number.isFinite(p.cost)).sort((a,b) => a.day-b.day);
  const readings = (data.readings ?? []).filter(r => r.at instanceof Date && Number.isFinite(+r.at)
    && r.at >= start && r.at <= now && Number.isFinite(r.weightKg)).sort((a,b) => a.at-b.at);
  const segments = [];
  let segment = [];
  let previous;
  let refills = 0;
  let longGaps = 0;
  for (const r of readings) {
    const gap = previous && r.at-previous.at > 48*3600000;
    const refill = previous && r.weightKg-previous.weightKg > 1.5;
    if (gap || refill) {
      if (segment.length) segments.push(segment);
      segment = [];
      if (gap) longGaps++;
      if (refill && !gap) refills++;
    }
    segment.push({at:r.at, kg:netGasKg(r.weightKg, data.spec.tareKg)});
    previous = r;
  }
  if (segment.length) segments.push(segment);
  let runningKg=0;
  const ledger=daily.map(p=>({...p,cumulativeKg:(runningKg+=p.kg)}));
  const cumulative=[];
  let run=[];
  for (const p of ledger) {
    if (run.length && dayNumber(p.day)-dayNumber(run.at(-1).at)>1) {
      cumulative.push(run);run=[];
    }
    run.push({at:p.day,kg:p.cumulativeKg});
  }
  if(run.length)cumulative.push(run);
  const measuredDays = new Set(daily.map(p=>dayNumber(p.day)));
  const coverage = Array.from({length:days},(_,i)=> {
    const at=new Date(start);at.setDate(at.getDate()+i);
    return {at,recorded:measuredDays.has(dayNumber(at)),partial:dayNumber(at)===dayNumber(now)};
  });
  const priorDays = daily.filter(p=>dayNumber(p.day)<dayNumber(now));
  const priorDayCount = new Set(priorDays.map(p=>dayNumber(p.day))).size;
  const totalKg = daily.reduce((a,p) => a+p.kg,0);
  const totalCost = daily.reduce((a,p) => a+p.cost,0);
  return {start,end:now,days,daily,readings,segments,refills,longGaps,totalKg,totalCost,ledger,cumulative,coverage,
    recordedDays:measuredDays.size,missingDays:days-measuredDays.size,
    coveragePercent:measuredDays.size/days*100,
    priorAverage:priorDayCount ? priorDays.reduce((sum,p)=>sum+p.kg,0)/priorDayCount:null,
    priorDayCount,
    latestNetKg:readings.length ? netGasKg(readings.at(-1).weightKg,data.spec.tareKg):null,
    topDays:[...daily].filter(p=>p.kg>0).sort((a,b)=>b.kg-a.kg || a.day-b.day).slice(0,3),
    peak:daily.reduce((a,p) => !a || p.kg>a.kg ? p : a,null),
    average:measuredDays.size ? totalKg/measuredDays.size : null};
}
