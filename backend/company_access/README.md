# Company access checks (deployed 2026-12-13)

`company_access.py` is deployed as `~/exvr/exvr/company_access.py`; `install.py`
inserted `company_access_denied(request, <company id>)` into:

| Endpoint | View |
| --- | --- |
| `get_devices_by_client/<id>/` | `dashboard.views.GetDevicesByClientView` |
| `dashboard-data/?business_uid=` | `dashboard.views.DashboardDataView` |
| `api/device-metrics/?company_id=` | `services.mqtt_data_service.DeviceMetricsView` |
| temperature distribution (`company_id`) | `services.mqtt_data_service.DeviceTemperatureDistributionView` |
| `api/alerts/summary/?business_id=` | `services.mqtt_data_service.AlertsSummaryView` |
| `api/maintenance/report/?business_id=` | `services.mqtt_data_service.MaintenanceReportView` |
| `api/reports/generate/`, `history/<id>/`, `<report_id>/`, `<report_id>/delete/`, `analytics/generate/` | `reports.views` |

A signed-in caller (Token or Bearer) gets 403 for a company they do not belong
to (primary or secondary business; superusers excepted). A missing company id
is a 400.

## Still open: unauthenticated calls

Mobile builds up to 1.0.0+3 call these endpoints without a token, so requests
with no token are still answered and logged (`company_access` logger). The app
now sends the token on all of them (`lib/services/api_auth.dart`). Once a build
with that change is released and most users have updated, set
`REQUIRE_AUTH = True` in `exvr/company_access.py` and reload gunicorn
(`docker exec exvr_web sh -c "kill -HUP 1"`).

## Rollback

Backups: `dashboard/views.py`, `services/mqtt_data_service.py` and
`reports/views.py` each have a `.bak.20261213-163825-company-access` copy.
Restore them and reload gunicorn.
