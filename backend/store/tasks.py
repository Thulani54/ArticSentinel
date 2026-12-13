import logging
from datetime import timedelta

from celery import shared_task
from django.conf import settings
from django.core.mail import EmailMultiAlternatives, get_connection
from django.db import transaction
from django.utils import timezone

from .models import Order, StoreEmail

logger = logging.getLogger(__name__)
UNPAID_HOLD = timedelta(hours=2)


def send(email):
    message = EmailMultiAlternatives(
        subject=email.subject, body=email.body, from_email=settings.DEFAULT_FROM_EMAIL, to=[email.recipient],
        reply_to=[email.reply_to] if email.reply_to else None, connection=get_connection(timeout=20, fail_silently=False),
        headers={'Message-ID': f'<store-{email.order_id}-{email.pk}@articsentinel.com>'})
    if email.html:
        message.attach_alternative(email.html, 'text/html')
    if message.send(fail_silently=False) != 1:
        raise RuntimeError('Mail backend did not accept the message')


@shared_task(name='store.tasks.deliver_pending')
def deliver_pending():
    due = list(StoreEmail.objects.filter(sent_at__isnull=True, next_attempt_at__lte=timezone.now())
               .order_by('next_attempt_at').values_list('pk', flat=True)[:30])
    sent = 0
    for pk in due:
        with transaction.atomic():
            email = StoreEmail.objects.select_for_update(skip_locked=True).filter(
                pk=pk, sent_at__isnull=True, next_attempt_at__lte=timezone.now()).first()
            if email is None:
                continue
            email.attempts += 1
            try:
                send(email)
            except Exception as error:  # never log addresses or bodies
                email.last_error = type(error).__name__[:80]
                email.next_attempt_at = timezone.now() + timedelta(minutes=min(360, 2 ** min(email.attempts, 9)))
                logger.warning('Store email %s deferred (%s)', email.pk, email.last_error)
            else:
                email.sent_at, email.last_error = timezone.now(), ''
                sent += 1
            email.save(update_fields=['attempts', 'next_attempt_at', 'sent_at', 'last_error'])
    return {'sent': sent, 'checked': len(due)}


@shared_task(name='store.tasks.expire_unpaid')
def expire_unpaid():
    """Release stock held by online-payment orders that were never paid."""
    from .service import cancel
    cutoff = timezone.now() - UNPAID_HOLD
    expired = 0
    for pk in Order.objects.filter(status=Order.AWAITING_PAYMENT, created_at__lt=cutoff).values_list('pk', flat=True)[:100]:
        with transaction.atomic():
            order = Order.objects.select_for_update().filter(pk=pk, status=Order.AWAITING_PAYMENT).first()
            if order:
                cancel(order, 'Payment was not completed within 2 hours.', by_store=False, notify=False)
                expired += 1
    return {'expired': expired}
