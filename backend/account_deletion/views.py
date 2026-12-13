"""Self-service account deletion (App Store Review Guideline 5.1.1(v)).

POST /api/account/delete/  {"confirm": "DELETE"}

Deletes the signed-in user's login and everything that cascades from it
(profile, auth tokens, roles/permissions, push installations, OTP codes,
technician record, API keys). Business records the user touched (devices,
alerts, maintenance, schedules) are kept: those foreign keys are SET_NULL,
and the user's company is never deleted because other members may rely on it.
"""
import hashlib
import logging

from django.db import transaction
from rest_framework import status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

logger = logging.getLogger(__name__)

CONFIRM_WORD = "DELETE"


@api_view(["POST"])
@permission_classes([IsAuthenticated])
def delete_account(request):
    if str(request.data.get("confirm", "")).strip().upper() != CONFIRM_WORD:
        return Response(
            {"error": f'Send {{"confirm": "{CONFIRM_WORD}"}} to delete this account.'},
            status=status.HTTP_400_BAD_REQUEST,
        )

    user = request.user
    if user.is_superuser or user.is_staff:
        return Response(
            {"error": "Staff accounts must be removed by a platform administrator."},
            status=status.HTTP_403_FORBIDDEN,
        )

    user_id = user.pk
    email_hash = hashlib.sha256((user.email or "").lower().encode()).hexdigest()[:16]
    with transaction.atomic():
        user.delete()
    logger.info("account_deletion: deleted user id=%s email_sha=%s", user_id, email_hash)
    return Response({"message": "Your account has been deleted."}, status=status.HTTP_200_OK)
