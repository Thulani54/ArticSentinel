import test from 'node:test';
import assert from 'node:assert/strict';
import { reportNumber, maintenanceSummary, countMaintenance, buildMaintenancePdf } from '../src/lib/operations/maintenanceReports.js';

test('maintenance cost summaries preserve missing values and genuine zeroes', () => {
  for (const v of [null, undefined, '', 'NaN', Infinity, false, true]) assert.equal(reportNumber(v), null);
  assert.equal(reportNumber('0'), 0);
  assert.equal(maintenanceSummary([{status:'completed'},{}]).cost, null);
  assert.deepEqual(maintenanceSummary([{status:'completed',actual_cost:'0'},{actual_cost:100},{}]), {count:3,completed:1,cost:100,costCount:2});
  assert.deepEqual(countMaintenance([{status:'completed'},{status:'completed'},{}], 'status'), [['completed',2],['Not recorded',1]]);
});
test('maintenance exports support empty periods, long tables and zero estimates', () => {
  const rows = Array.from({length:100}, (_,i) => ({id:i,device:{name:`Test device ${i}`},scheduled_date:'2026-12-01',status:'completed'}));
  for (const input of [{year:2026,month:12,records:[]}, {year:2026,month:12,records:rows}, {record:{id:1,estimated_cost:0,actual_cost:100}}]) {
    const doc = buildMaintenancePdf(input);
    assert.ok(doc.output().startsWith('%PDF-'));
    assert.ok(!doc.output().includes('Infinity%'));
  }
});

test('snapshot analytics exclude closed and unknown work from overdue counts and compare matched costs only', async () => {
  const { maintenanceInsights, maintenanceFinding, maintenanceSeverity, maintenanceAttentionReason } = await import('../src/lib/operations/maintenanceReports.js');
  const at = new Date('2026-12-05T10:00:00Z');
  const rows = [
    {id:1,status:'scheduled',priority:'high',scheduled_date:'2026-12-04T10:00:00Z',actual_cost:80,estimated_cost:100,checklist_items:[{is_completed:false,is_critical:true}]},
    {id:2,status:'completed',scheduled_date:'2026-11-01T10:00:00Z',actual_cost:1000},
    {id:3,status:'cancelled',scheduled_date:'2026-11-01T10:00:00Z',estimated_cost:600},
    {id:4,status:'in_progress',scheduled_date:'2026-12-06T10:00:00Z',actual_cost:0,estimated_cost:0,assigned_to:{id:9}},
    {id:5,status:'pending',scheduled_date:'invalid'},
    {id:6,status:null,scheduled_date:'2026-11-01T10:00:00Z'},
  ];
  const s = maintenanceInsights(rows, at);
  assert.equal(s.open, 3); assert.equal(s.overdue, 1); assert.equal(s.cancelled, 1); assert.equal(s.unknownStatus, 1);
  assert.equal(s.pairedCount, 2); assert.equal(s.pairedEstimated, 100); assert.equal(s.pairedActual, 80); assert.equal(s.cost,1080);
  assert.equal(s.costCount,3); assert.equal(s.unassigned,2); assert.equal(s.unscheduledOpen,1); assert.equal(s.criticalPending,1);
  assert.deepEqual(s.ages, [['Under 1 day',0],['1-7 days',1],['8-30 days',0],['31+ days',0]]);
  assert.equal(maintenanceFinding({text:'Inspect sensor_020',description:'old'}),'Inspect sensor_020');
  assert.equal(maintenanceSeverity({is_critical:true}),'Critical');
  assert.equal(maintenanceSeverity({is_critical:false}),'Not flagged critical');
  assert.match(maintenanceAttentionReason(rows[0],at),/critical checklist/);
  const followup=maintenanceInsights([{id:7,status:'completed',outcome:'needs_follow_up'},{id:8,status:'completed',checklist_items:[{is_critical:true,is_completed:false}]}],at);
  assert.equal(followup.open,0); assert.equal(followup.attention.length,2);
});
