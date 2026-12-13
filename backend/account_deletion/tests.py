from django.contrib.auth import get_user_model
from rest_framework.authtoken.models import Token
from rest_framework.test import APITestCase


class DeleteAccountTests(APITestCase):
    url = "/api/account/delete/"

    def setUp(self):
        self.user = get_user_model().objects.create_user("a@example.com", "a@example.com", "pw-123456")
        self.token = Token.objects.create(user=self.user)

    def test_requires_auth(self):
        self.assertIn(self.client.post(self.url, {"confirm": "DELETE"}, format="json").status_code, (401, 403))

    def test_requires_confirm(self):
        self.client.credentials(HTTP_AUTHORIZATION=f"Token {self.token.key}")
        self.assertEqual(self.client.post(self.url, {}, format="json").status_code, 400)
        self.assertTrue(get_user_model().objects.filter(pk=self.user.pk).exists())

    def test_deletes_user_and_token(self):
        self.client.credentials(HTTP_AUTHORIZATION=f"Token {self.token.key}")
        self.assertEqual(self.client.post(self.url, {"confirm": "DELETE"}, format="json").status_code, 200)
        self.assertFalse(get_user_model().objects.filter(pk=self.user.pk).exists())
        self.assertFalse(Token.objects.filter(key=self.token.key).exists())
