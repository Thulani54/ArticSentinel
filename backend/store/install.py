"""Install the store app's settings, background jobs and URL mount into the Django host.

Usage (from ~/exvr): python3 store/install.py exvr
Then: migrate store, reload gunicorn, restart the Celery worker and beat.
PAYSTACK_SECRET_KEY is read from the server environment (.env), never from code.
"""
import ast
import sys
from datetime import datetime, timezone
from pathlib import Path

MARKER = '# Company stores: products, orders, Paystack payments to each company, order emails.'
SETTINGS = MARKER + '''
INSTALLED_APPS += ['store.apps.StoreConfig']
STORE_COMPANY_MODEL = 'company.Company'
STORE_ACCESS_CHECK = 'exvr.company_access.can_access'
STORE_PUBLIC_URL = os.environ.get('STORE_PUBLIC_URL', 'https://uat.articsentinel.com')
STORE_MEDIA_BASE = 'https://api.articsentinel.com'
PAYSTACK_SECRET_KEY = os.environ.get('PAYSTACK_SECRET_KEY', '')
CELERY_BEAT_SCHEDULE['store-email-delivery'] = {'task': 'store.tasks.deliver_pending', 'schedule': 60.0}
CELERY_BEAT_SCHEDULE['store-expire-unpaid'] = {'task': 'store.tasks.expire_unpaid', 'schedule': 600.0}
'''


def write(path, content):
    original = path.read_text()
    if content == original:
        return
    ast.parse(content)
    stamp = datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%SZ')
    path.with_suffix(f'.py.before-store-{stamp}').write_text(original)
    path.write_text(content)


def install(project):
    settings_path = project / 'settings.py'
    settings = settings_path.read_text()
    if MARKER not in settings:
        if 'import os' not in settings:
            raise SystemExit('settings.py does not import os; inspect before installing.')
        write(settings_path, settings.rstrip('\n') + '\n\n' + SETTINGS)
    urls_path = project / 'urls.py'
    urls = urls_path.read_text()
    if "include('store.urls')" not in urls:
        if urls.count('urlpatterns = [') != 1:
            raise SystemExit('Inspect the URL configuration before installing.')
        write(urls_path, urls.replace('urlpatterns = [', "urlpatterns = [\n    path('api/store/', include('store.urls')),", 1))
    print('Store settings and URL mount installed. Next: migrate store, reload web, restart Celery worker and beat.')


if __name__ == '__main__':
    install(Path(sys.argv[1]))
