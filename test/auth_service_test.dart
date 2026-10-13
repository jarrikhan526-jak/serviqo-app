import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:serviqo/services/auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  test('Pakistani phone input and email identifiers normalize consistently',
      () {
    for (final phone in [
      '3001234567',
      '03001234567',
      '+92 300 1234567',
      '00923001234567'
    ]) {
      expect(normalizePhone(phone), '+923001234567');
    }
    expect(normalizeIdentifier(' Test@Example.com '), 'test@example.com');
    expect(() => normalizeIdentifier('bad@'), throwsA(isA<ApiException>()));
    expect(() => normalizePhone('123'), throwsA(isA<ApiException>()));
  });
  test('signup sends the actual contract without inventing authentication',
      () async {
    final service = AuthService(client: MockClient((request) async {
      expect(request.url.path, '/api/auth/signup');
      expect(request.method, 'POST');
      expect(jsonDecode(request.body)['role'], 'worker');
      return http.Response('{"userId":"new-id"}', 201);
    }));
    expect((await service.request('auth/signup', {'role': 'worker'}))['userId'],
        'new-id');
    expect(service.user, isNull);
  });
  test('backend errors retain verification recovery information', () async {
    final service = AuthService(
        client: MockClient((_) async => http.Response(
            '{"error":"Account not verified","userId":"pending"}', 403)));
    await expectLater(
        service.request('auth/login', {}),
        throwsA(isA<ApiException>()
            .having((e) => e.data['userId'], 'userId', 'pending')));
  });
  test('malformed and disconnected responses produce readable errors',
      () async {
    final malformed = AuthService(
        client:
            MockClient((_) async => http.Response('<html>Error</html>', 502)));
    await expectLater(
        malformed.request('user/me'),
        throwsA(isA<ApiException>().having(
            (e) => e.message, 'message', contains('unexpected response'))));
    final offline = AuthService(
        client: MockClient((_) async => throw http.ClientException('offline')));
    await expectLater(
        offline.request('user/me'),
        throwsA(isA<ApiException>()
            .having((e) => e.message, 'message', contains('Cannot connect'))));
  });
  test('native login captures cookie and uses bearer auth; logout clears it',
      () async {
    final service = AuthService(client: MockClient((request) async {
      if (request.url.path.endsWith('/login')) {
        return http.Response(
            '{"user":{"_id":"id","name":"Test","role":"customer"}}', 200,
            headers: {
              'set-cookie':
                  'token=test-session; Path=/; HttpOnly, serviqo_session=customer:id; Path=/'
            });
      }
      expect(request.headers['Authorization'], 'Bearer test-session');
      if (request.url.path.endsWith('/me')) {
        return http.Response(
            '{"user":{"_id":"id","name":"Test","role":"customer"}}', 200);
      }
      return http.Response('{}', 200);
    }));
    await service.request(
        'auth/login', {'identifier': 'test@example.com', 'password': 'test'});
    expect(service.user?['name'], 'Test');
    await service.request('user/me');
    await service.logout();
    expect(service.user, isNull);
    expect(
        await const FlutterSecureStorage().read(key: 'serviqo_token'), isNull);
  });
  test('expired remembered sessions are cleared instead of opening Home',
      () async {
    SharedPreferences.setMockInitialValues({'serviqo_remember': true});
    FlutterSecureStorage.setMockInitialValues({'serviqo_token': 'expired'});
    final service = AuthService(
        client: MockClient((_) async =>
            http.Response('{"error":"Invalid or expired token"}', 401)));
    expect(await service.restore(), isFalse);
    expect(
        await const FlutterSecureStorage().read(key: 'serviqo_token'), isNull);
    expect((await SharedPreferences.getInstance()).getBool('serviqo_remember'),
        isNull);
  });
  test('existing web accounts stored with local phone numbers are found',
      () async {
    final phones = <String>[];
    final service = AuthService(client: MockClient((request) async {
      final phone = jsonDecode(request.body)['phone'] as String;
      phones.add(phone);
      return phone == '03001234567'
          ? http.Response('{"userId":"existing"}', 200)
          : http.Response('{"error":"Not registered"}', 404);
    }));
    final result = await service.request(
        'auth/request-login-otp', {'phone': '+923001234567', 'role': 'worker'});
    expect(result['userId'], 'existing');
    expect(phones, ['+923001234567', '03001234567']);
  });
}
