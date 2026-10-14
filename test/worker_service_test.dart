import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:serviqo/models/worker_profile.dart';
import 'package:serviqo/services/auth_service.dart';
import 'package:serviqo/services/worker_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('profile GET loads only worker accounts and retains custom categories',
      () async {
    final auth = AuthService(client: MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/user/me');
      return http.Response(
          '{"user":{"_id":"worker","name":"Test Worker","role":"worker","serviceCategory":"Electrical","skills":["Custom skill"]}}',
          200);
    }));
    final profile = await WorkerService(auth: auth).profile();
    expect(profile.text('serviceCategory'), 'Electrical');
    expect(profile.skills, ['Custom skill']);
    expect(auth.user?['name'], 'Test Worker');
    final customer = WorkerService(
        auth: AuthService(
            client: MockClient((_) async => http.Response(
                '{"user":{"_id":"customer","role":"customer"}}', 200))));
    await expectLater(customer.profile(), throwsA(isA<ApiException>()));
  });
  test('JSON profile and skill saves use PUT and preserve full session user',
      () async {
    final auth = AuthService(client: MockClient((request) async {
      expect(request.method, 'PUT');
      final body = jsonDecode(request.body);
      if (request.url.path.endsWith('/profile')) {
        expect(body['experience'], 4);
        return http.Response(
            '{"user":{"_id":"worker","name":"Updated","experience":4}}', 200);
      }
      expect(request.url.path, '/api/worker/skills');
      expect(body['skills'], ['House Wiring', 'Lighting Installation']);
      expect(body['serviceCategory'], 'Electrician');
      expect(body['hourlyRate'], 1200);
      return http.Response(
          '{"user":{"skills":["House Wiring","Lighting Installation"],"serviceCategory":"Electrician","hourlyRate":1200}}',
          200);
    }))
      ..user = {'_id': 'worker', 'role': 'worker', 'phone': '+923001234567'};
    final service = WorkerService(auth: auth);
    await service.updateProfile({'experience': 4});
    await service.updateSkills(
        ['House Wiring', 'Lighting Installation'], 'Electrician', 1200);
    expect(auth.user?['role'], 'worker');
    expect(auth.user?['phone'], '+923001234567');
  });
  test(
      'photo upload uses profilePicture multipart field and correct content type',
      () async {
    final auth = AuthService(client: MockClient((request) async {
      expect(request.method, 'PUT');
      expect(request.url.path, '/api/worker/profile');
      expect(
          request.headers['content-type'], startsWith('multipart/form-data;'));
      expect(request.body,
          contains('name="profilePicture"; filename="profile.png"'));
      expect(request.body, contains('content-type: image/png'));
      expect(request.body, contains('name="name"'));
      return http.Response(
          '{"user":{"_id":"worker","profilePicture":"https://images.example/profile.png"}}',
          200);
    }));
    await WorkerService(auth: auth).updateProfile({'name': 'Worker'},
        image: Uint8List.fromList([80, 78, 71]), filename: 'profile.png');
    expect(auth.user?['profilePicture'], contains('profile.png'));
  });
  test('portfolio upload and deletion honor returned item IDs and gallery',
      () async {
    final service =
        WorkerService(auth: AuthService(client: MockClient((request) async {
      if (request.method == 'POST') {
        expect(request.url.path, '/api/worker/portfolio');
        expect(request.body, contains('name="image"; filename="work.jpg"'));
        expect(request.body, contains('name="caption"'));
        expect(request.body, contains('Wiring project'));
        return http.Response(
            '{"item":{"_id":"photo-id","title":"Wiring project","image":"https://images.example/work.jpg"}}',
            201);
      }
      expect(request.method, 'DELETE');
      expect(request.url.path, '/api/worker/portfolio/photo-id');
      return http.Response('{"portfolio":[]}', 200);
    })));
    final item = await service.addPortfolio(
        Uint8List.fromList([1, 2, 3]), 'work.jpg', 'Wiring project');
    expect(item['_id'], 'photo-id');
    expect(await service.removePortfolio(item['_id']), isEmpty);
  });
  test('availability is validated before sending and includes all weekdays',
      () async {
    var calls = 0;
    final service =
        WorkerService(auth: AuthService(client: MockClient((request) async {
      calls++;
      expect(request.method, 'PUT');
      expect(request.url.path, '/api/worker/availability');
      final availability = jsonDecode(request.body)['availability'];
      expect(availability.keys.length, 7);
      expect(availability['monday']['from'], '09:00');
      expect(availability['sunday']['available'], false);
      return http.Response(jsonEncode({'availability': availability}), 200);
    })));
    final days = {for (final day in weekDays) day: DaySchedule()};
    days['monday'] = DaySchedule(available: true, from: '09:00', to: '08:00');
    await expectLater(
        service.updateAvailability(days), throwsA(isA<ApiException>()));
    expect(calls, 0);
    days['monday']!.to = '17:00';
    await service.updateAvailability(days);
    expect(calls, 1);
    expect(DaySchedule(available: true, from: '25:00').validate(), isNotNull);
  });
  test('reviews use persisted customer and rating data without placeholders',
      () async {
    final service =
        WorkerService(auth: AuthService(client: MockClient((request) async {
      expect(request.url.path, '/api/reviews/worker/worker-id');
      return http.Response(
          '{"reviews":[{"rating":4,"comment":"Good work","customer":{"name":"Customer One"},"createdAt":"2026-10-13T00:00:00Z"}]}',
          200);
    })));
    final reviews = await service.reviews('worker-id');
    expect(reviews.single.name, 'Customer One');
    expect(reviews.single.rating, 4);
    expect(reviews.single.date, isNotNull);
  });
  test('server errors and malformed payloads do not fabricate save success',
      () async {
    final forbidden = WorkerService(
        auth: AuthService(
            client: MockClient(
                (_) async => http.Response('{"error":"Forbidden"}', 403))));
    await expectLater(forbidden.updateSkills([], 'Electrician', null),
        throwsA(isA<ApiException>().having((e) => e.status, 'status', 403)));
    final malformed = WorkerService(
        auth: AuthService(
            client: MockClient((_) async => http.Response('{}', 200))));
    await expectLater(malformed.profile(), throwsA(isA<ApiException>()));
    await expectLater(malformed.addPortfolio(Uint8List(1), 'work.jpg', 'Work'),
        throwsA(isA<ApiException>()));
  });
  test('image selection rejects oversized and unsupported file types', () {
    expect(
        WorkerService.validateImage(Uint8List(5 * 1024 * 1024 + 1), 'work.jpg'),
        isNotNull);
    expect(WorkerService.validateImage(Uint8List(1), 'work.pdf'), isNotNull);
    expect(WorkerService.validateImage(Uint8List(1), 'work.PNG'), isNull);
    expect(WorkerService.imageUrl('/uploads/profiles/photo.jpg'),
        '${AuthService.baseUrl}/uploads/profiles/photo.jpg');
  });
}
