"""Isolated test settings: in-memory database, local mail, a stand-in Company model."""
SECRET_KEY = 'test-only-store'
INSTALLED_APPS = ['django.contrib.auth', 'django.contrib.contenttypes', 'rest_framework', 'rest_framework.authtoken',
                  'store.testapp', 'store']
DATABASES = {'default': {'ENGINE': 'django.db.backends.sqlite3', 'NAME': ':memory:'}}
ROOT_URLCONF = 'store.test_urls'
USE_TZ = True
DEFAULT_AUTO_FIELD = 'django.db.models.BigAutoField'
EMAIL_BACKEND = 'django.core.mail.backends.locmem.EmailBackend'
DEFAULT_FROM_EMAIL = 'Artic Sentinel <noreply@example.com>'
STORE_COMPANY_MODEL = 'store_testapp.Company'
STORE_ACCESS_CHECK = 'store.tests.access_check'
STORE_PUBLIC_URL = 'https://shop.example.com'
STORE_MEDIA_BASE = 'https://api.example.com'
PAYSTACK_SECRET_KEY = 'sk_test_only'
MEDIA_ROOT = '/private/tmp/claude-501/s/030706145959/scratchpad/store-test-media'
MEDIA_URL = '/media/'
CACHES = {'default': {'BACKEND': 'django.core.cache.backends.locmem.LocMemCache'}}
REST_FRAMEWORK = {'DEFAULT_AUTHENTICATION_CLASSES': ['rest_framework.authentication.TokenAuthentication']}
