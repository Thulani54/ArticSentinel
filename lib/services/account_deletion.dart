/// Self-service account deletion (App Store Review Guideline 5.1.1(v)).
///
/// Confirms with the user, calls POST /api/account/delete/, then clears the
/// local session exactly like a normal sign-out and returns to /login.
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;

import '../constants/Constants.dart';
import 'auth_session.dart';
import 'shared_preferences.dart';

class AccountDeletion {
  AccountDeletion._();

  static const confirmWord = 'DELETE';

  /// Sends the deletion request. Returns null on success, or a user-facing
  /// error message.
  static Future<String?> requestDeletion({http.Client? client}) async {
    final token = Constants.authToken.isNotEmpty
        ? Constants.authToken
        : await Sharedprefs.getAuthTokenPreference();
    if (token == null || token.isEmpty) {
      return 'Sign in again before deleting your account.';
    }
    final c = client ?? http.Client();
    try {
      final res = await c
          .post(
            Uri.parse('${Constants.articBaseUrl2}api/account/delete/'),
            headers: {
              'Authorization': 'Token $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'confirm': confirmWord}),
          )
          .timeout(const Duration(seconds: 30));
      if (res.statusCode == 200) return null;
      try {
        final body = jsonDecode(res.body);
        if (body is Map && body['error'] is String) return body['error'];
      } catch (_) {}
      return 'We couldn\'t delete your account (error ${res.statusCode}). '
          'Please try again or contact support@articsentinel.com.';
    } catch (_) {
      return 'We couldn\'t reach Artic Sentinel. Check your connection and try again.';
    } finally {
      if (client == null) c.close();
    }
  }

  /// Full flow: confirmation dialog → API call → sign-out → /login.
  static Future<void> confirmAndDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _ConfirmDeleteDialog(),
    );
    if (confirmed != true || !context.mounted) return;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
    final error = await requestDeletion();
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop();

    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    await AuthSession.signOut();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Your account has been deleted.')),
    );
    context.go('/login');
  }
}

class _ConfirmDeleteDialog extends StatefulWidget {
  const _ConfirmDeleteDialog();

  @override
  State<_ConfirmDeleteDialog> createState() => _ConfirmDeleteDialogState();
}

class _ConfirmDeleteDialogState extends State<_ConfirmDeleteDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _ok =>
      _controller.text.trim().toUpperCase() == AccountDeletion.confirmWord;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Delete your account?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'This permanently deletes your login, profile, notification '
            'settings and roles. It can\'t be undone.\n\n'
            'Your company\'s equipment and history stay available to other '
            'members of your team.',
          ),
          const SizedBox(height: 16),
          const Text('Type DELETE to confirm.'),
          const SizedBox(height: 8),
          TextField(
            key: const Key('delete-account-confirm-field'),
            controller: _controller,
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'DELETE',
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('delete-account-confirm-button'),
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
          onPressed: _ok ? () => Navigator.of(context).pop(true) : null,
          child: const Text('Delete account'),
        ),
      ],
    );
  }
}
