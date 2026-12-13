"""Company scoping for business-scoped read endpoints (dashboards, reports).

Deployed as exvr/company_access.py. A signed-in caller may only use a company
they belong to (primary or secondary business) unless they are a superuser.

Mobile builds up to 1.0.0+3 call these endpoints without a token. Those
unauthenticated calls are still answered (and logged) so the app under review
and installed apps keep working; once a release that sends the token is out,
set REQUIRE_AUTH = True to refuse them.
"""
import logging

from django.http import JsonResponse
from rest_framework.authtoken.models import Token

log = logging.getLogger('company_access')

REQUIRE_AUTH = False


def caller(request):
    """The signed-in user for a DRF or plain Django request, or None."""
    user = getattr(request, 'user', None)
    if user is not None and user.is_authenticated:
        return user
    parts = request.META.get('HTTP_AUTHORIZATION', '').split()
    if len(parts) == 2 and parts[0] in ('Token', 'Bearer'):
        token = Token.objects.select_related('user').filter(key=parts[1]).first()
        if token and token.user.is_active:
            return token.user
    return None


def can_access(user, company_id):
    if user.is_superuser:
        return True
    profile = getattr(user, 'profile', None)
    if profile is None:
        return False
    try:
        company_id = int(company_id)
    except (TypeError, ValueError):
        return False
    return profile.business_id == company_id or profile.secondary_businesses.filter(id=company_id).exists()


def company_access_denied(request, company_id):
    """None when the request may read company_id, otherwise the error response."""
    if company_id in (None, ''):
        return JsonResponse({'error': 'business_id is required'}, status=400)
    user = caller(request)
    if user is None:
        if REQUIRE_AUTH:
            return JsonResponse({'error': 'Authentication required'}, status=401)
        log.info('unauthenticated company read: %s company=%s', request.path, company_id)
        return None
    if not can_access(user, company_id):
        log.warning('company access denied: user=%s company=%s path=%s', user.pk, company_id, request.path)
        return JsonResponse({'error': 'Access denied to this business'}, status=403)
    return None
