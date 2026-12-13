"""Insert company_access_denied() checks into the report and dashboard views.

Run from ~/exvr: python3 install.py <backup-suffix>. Every anchor must occur
exactly once or nothing is written."""
import shutil, sys

SUFFIX = sys.argv[1]
IMPORT = "from exvr.company_access import company_access_denied\n"
CHECK = "{i}denied = company_access_denied(request, {arg})\n{i}if denied:\n{i}    return denied\n"

PATCHES = {
    'dashboard/views.py': [
        ("    def get(self, request, business_uid):\n        try:\n            # Get all devices for the business (including inactive)\n",
         "    def get(self, request, business_uid):\n" + CHECK.format(i=' ' * 8, arg='business_uid') + "        try:\n            # Get all devices for the business (including inactive)\n"),
        ("            if not business_uid:\n                return JsonResponse({'error': 'business_uid is required'}, status=400)\n\n            # Get current/latest device data\n",
         "            if not business_uid:\n                return JsonResponse({'error': 'business_uid is required'}, status=400)\n" + CHECK.format(i=' ' * 12, arg='business_uid') + "\n            # Get current/latest device data\n"),
    ],
    'services/mqtt_data_service.py': [
        ("            }, status=status.HTTP_400_BAD_REQUEST)\n\n        try:\n            # Verify device belongs to company\n",
         "            }, status=status.HTTP_400_BAD_REQUEST)\n\n" + CHECK.format(i=' ' * 8, arg='company_id') + "        try:\n            # Verify device belongs to company\n", 2),  # DeviceMetricsView, DeviceTemperatureDistributionView
        ("            - end_date: End date (ISO format)\n        \"\"\"\n        try:\n            business_id = request.query_params.get('business_id')\n",
         "            - end_date: End date (ISO format)\n        \"\"\"\n        try:\n            business_id = request.query_params.get('business_id')\n" + CHECK.format(i=' ' * 12, arg='business_id')),
        ("            if not business_id:\n                return Response({\n                    'error': 'business_id parameter is required'\n                }, status=status.HTTP_400_BAD_REQUEST)\n\n            # Default to last 30 days if dates not provided\n",
         "            if not business_id:\n                return Response({\n                    'error': 'business_id parameter is required'\n                }, status=status.HTTP_400_BAD_REQUEST)\n" + CHECK.format(i=' ' * 12, arg='business_id') + "\n            # Default to last 30 days if dates not provided\n"),
    ],
    'reports/views.py': [
        ("        try:\n            data = request.data\n\n            # Generate unique report ID\n",
         "        try:\n            data = request.data\n" + CHECK.format(i=' ' * 12, arg="data.get('business_id')") + "\n            # Generate unique report ID\n"),
        ("            # Get query parameters\n            report_type = request.query_params.get('report_type')\n",
         CHECK.format(i=' ' * 12, arg='business_id') + "            # Get query parameters\n            report_type = request.query_params.get('report_type')\n"),
        ("            report = GeneratedReport.objects.get(report_id=report_id)\n            serializer = GeneratedReportSerializer(report)\n",
         "            report = GeneratedReport.objects.get(report_id=report_id)\n" + CHECK.format(i=' ' * 12, arg='report.business_id') + "            serializer = GeneratedReportSerializer(report)\n"),
        ("            report = GeneratedReport.objects.get(report_id=report_id)\n            report_name = report.report_name\n",
         "            report = GeneratedReport.objects.get(report_id=report_id)\n" + CHECK.format(i=' ' * 12, arg='report.business_id') + "            report_name = report.report_name\n"),
        ("            business_id = data.get('business_id', 1)\n            period_days = int(data.get('period_days', 3))\n",
         "            business_id = data.get('business_id', 1)\n" + CHECK.format(i=' ' * 12, arg='business_id') + "            period_days = int(data.get('period_days', 3))\n"),
    ],
}

out = {}
for path, edits in PATCHES.items():
    src = open(path).read()
    if IMPORT in src:
        sys.exit(f'{path}: already patched')
    for old, new, *expected in edits:
        n = src.count(old)
        if n != (expected[0] if expected else 1):
            sys.exit(f'{path}: anchor found {n} times:\n{old}')
        src = src.replace(old, new)
    out[path] = IMPORT + src
for path, src in out.items():
    shutil.copy2(path, f'{path}.bak.{SUFFIX}')
    open(path, 'w').write(src)
    print('patched', path)
