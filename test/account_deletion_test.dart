import 'dart:convert';

import 'package:artic_sentinel/constants/Constants.dart';
import 'package:artic_sentinel/services/account_deletion.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  setUp(() => Constants.authToken = 'tok123');

  test('posts confirm DELETE with the auth token and succeeds on 200', () async {
    late http.Request sent;
    final err = await AccountDeletion.requestDeletion(
      client: MockClient((req) async {
        sent = req;
        return http.Response('{"message":"ok"}', 200);
      }),
    );
    expect(err, isNull);
    expect(sent.method, 'POST');
    expect(sent.url.path, '/api/account/delete/');
    expect(sent.headers['Authorization'], 'Token tok123');
    expect(jsonDecode(sent.body), {'confirm': 'DELETE'});
  });

  test('surfaces the server error message', () async {
    final err = await AccountDeletion.requestDeletion(
      client: MockClient((_) async =>
          http.Response('{"error":"Staff accounts must be removed by a platform administrator."}', 403)),
    );
    expect(err, contains('Staff accounts'));
  });

  test('reports network failures', () async {
    final err = await AccountDeletion.requestDeletion(
      client: MockClient((_) async => throw Exception('offline')),
    );
    expect(err, contains('couldn\'t reach'));
  });
}
