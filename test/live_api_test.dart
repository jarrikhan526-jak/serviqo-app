// Opt-in live integration test: runs the real Flutter services against the
// running backend (port 5000) and AI service (port 8001) with dedicated QA
// accounts. Skipped unless SERVIQO_LIVE=1 and SERVIQO_QA_FILE point to the
// QA credentials file (kept outside the repository).
//
//   SERVIQO_LIVE=1 SERVIQO_QA_FILE=<path to qa.json> flutter test test/live_api_test.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:serviqo/models/tracking.dart';
import 'package:serviqo/services/auth_service.dart';
import 'package:serviqo/services/bid_service.dart';
import 'package:serviqo/services/job_service.dart';
import 'package:serviqo/services/realtime_service.dart';
import 'package:serviqo/services/recommendation_service.dart';
import 'package:serviqo/services/tracking_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _live = Platform.environment['SERVIQO_LIVE'] == '1';
const _api = 'http://localhost:5000/api';

/// A "web" client: the browser's httpOnly session cookie.
class WebClient {
  final String cookie;
  WebClient(this.cookie);
  static Future<WebClient> login(String email, String password) async {
    final res = await http.post(Uri.parse('$_api/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'identifier': email, 'password': password}));
    final token = RegExp(r'token=([^;,]+)')
        .firstMatch(res.headers['set-cookie'] ?? '')
        ?.group(1);
    if (token == null) throw StateError('web login failed: ${res.statusCode}');
    return WebClient('token=$token');
  }

  Future<(int, Map<String, dynamic>)> call(String path,
      {String method = 'GET', Map<String, dynamic>? body}) async {
    final request = http.Request(method, Uri.parse('$_api/$path'))
      ..headers.addAll({'Cookie': cookie, 'Content-Type': 'application/json'});
    if (body != null) request.body = jsonEncode(body);
    final res = await http.Response.fromStream(await request.send());
    return (res.statusCode, jsonDecode(res.body) as Map<String, dynamic>);
  }
}

void main() {
  late Map<String, dynamic> qa;
  final storage = <String, String>{};

  setUpAll(() {
    if (!_live) return;
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null; // allow real network for this opt-in test
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
            (call) async {
      final args = Map<String, dynamic>.from(call.arguments as Map? ?? {});
      switch (call.method) {
        case 'write':
          storage[args['key'] as String] = args['value'] as String;
        case 'read':
          return storage[args['key']];
        case 'delete':
          storage.remove(args['key']);
      }
      return null;
    });
    qa = jsonDecode(
            File(Platform.environment['SERVIQO_QA_FILE']!).readAsStringSync())
        as Map<String, dynamic>;
  });

  Future<void> mobileLogin(String email) async {
    await AuthService.instance.request(
        'auth/login', {'identifier': email, 'password': qa['password']});
  }

  Map<String, dynamic> jobInput(String title) => {
        'title': title,
        'description':
            'QA live Flutter test: install a ceiling fan in the bedroom and check the switch wiring.',
        'category': 'Electrician',
        'budgetRange': 'PKR 2,000 – 3,000',
        'urgency': 'Flexible timing',
        'city': 'Lahore',
        'area': 'QA Test Area',
      };

  test('Flutter services and the web share jobs, bids, messages and completion',
      () async {
    final web = await WebClient.login(
        'qa.customer.a@serviqo.test', qa['password'] as String);

    // Test A — web creates, Flutter lists and tracks it.
    final (createdStatus, created) = await web.call('jobs',
        method: 'POST', body: jobInput('QA Flutter A web job'));
    expect(createdStatus, 201);
    final webJobId = created['job']['_id'] as String;
    await mobileLogin('qa.customer.a@serviqo.test');
    final jobs = JobService();
    final mobileList = await jobs.list(limit: 50);
    expect(mobileList.jobs.map((j) => j.id), contains(webJobId),
        reason: 'web-created job must appear in the Flutter list');

    // Test B — Flutter creates, web lists it.
    final flutterJob = await jobs.save(
        jobInput('QA Flutter B mobile job').map((k, v) => MapEntry(k, '$v')));
    final (_, webList) = await web.call('jobs?limit=50');
    expect((webList['jobs'] as List).map((j) => j['_id']),
        contains(flutterJob.id));

    // Worker bids from Flutter; customer accepts on the web.
    await mobileLogin('qa.worker@serviqo.test');
    final bid = await BidService().submit(
        jobId: webJobId,
        amount: '2500',
        message: 'QA Flutter proposal: available today.',
        estimatedDays: 1);
    final (acceptStatus, _) =
        await web.call('bids/${bid.id}/accept', method: 'PUT');
    expect(acceptStatus, 200);

    // Test C — the Flutter tracking repository sees the active job.
    await mobileLogin('qa.customer.a@serviqo.test');
    final customerRepo = ApiJobTrackingRepository(
        userId: qa['customerA'] as String, live: false, worker: false);
    await customerRepo.refresh();
    expect(customerRepo.error, isNull);
    final tracked = await customerRepo.loadJob(webJobId);
    expect(tracked!.stage, TrackStage.inProgress);
    expect(tracked.workerId, qa['worker']);
    expect(tracked.agreedPrice, 2500);

    // Test D — customer messages the assigned worker from Flutter.
    final conversationId = await customerRepo.openJobConversation(webJobId);
    await customerRepo.sendMessage(conversationId, 'QA Flutter hello');
    expect(customerRepo.messages(conversationId).last.state, MessageState.sent);

    // Worker reads it from Flutter, live over Socket.IO and via the API.
    await mobileLogin('qa.worker@serviqo.test');
    final events = <RealtimeEvent>[];
    final sub = RealtimeService.instance.events.listen(events.add);
    RealtimeService.instance.connect();
    for (var i = 0; i < 50 && !RealtimeService.instance.connected; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(RealtimeService.instance.connected, isTrue,
        reason: 'authenticated socket should connect');
    final (_, _) = await web.call('messages/conversations/$conversationId',
        method: 'POST', body: {'text': 'QA web message for live socket'});
    for (var i = 0;
        i < 50 && events.every((e) => e.name != 'message:created');
        i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(events.map((e) => e.name), contains('message:created'));
    await sub.cancel();
    RealtimeService.instance.disconnect();
    final workerRepo = ApiJobTrackingRepository(
        userId: qa['worker'] as String, live: false, worker: true);
    await workerRepo.refresh();
    expect(workerRepo.jobs.map((j) => j.id), contains(webJobId));
    await workerRepo.loadMessages(conversationId);
    expect(
        workerRepo.messages(conversationId).map((m) => m.text),
        containsAllInOrder(
            ['QA Flutter hello', 'QA web message for live socket']));
    final workerNotes = workerRepo.notifications.map((n) => n.type);
    expect(workerNotes, contains('bid_accepted'));

    // Completion — owning customer confirms from Flutter; web agrees.
    await mobileLogin('qa.customer.a@serviqo.test');
    await customerRepo.confirmCompletion(webJobId);
    expect(customerRepo.job(webJobId)!.stage, TrackStage.completed);
    final (_, webJob) = await web.call('jobs/$webJobId');
    expect(webJob['job']['status'], 'completed');
    await expectLater(
        customerRepo.confirmCompletion(webJobId), throwsA(anything));
  }, skip: !_live, timeout: const Timeout(Duration(minutes: 2)));

  test('Flutter receives real Module 9 recommendations', () async {
    await mobileLogin('qa.customer.a@serviqo.test');
    final job = await JobService().save(
        jobInput('QA Flutter recommendation job')
            .map((k, v) => MapEntry(k, '$v')));
    final result = await RecommendationService().forJob(job.id);
    expect(result.analysisMode, 'gemini_hybrid');
    expect(result.recommendations, isNotEmpty);
    final ids = result.recommendations.map((r) => r.id).toList();
    expect(ids, contains(qa['worker']));
    for (var i = 1; i < result.recommendations.length; i++) {
      expect(result.recommendations[i - 1].score,
          greaterThanOrEqualTo(result.recommendations[i].score));
    }
    await RecommendationService()
        .feedback(job.id, result.recommendations.first.id, true);
    final (profile, _) =
        await RecommendationService().workerProfile(qa['worker'] as String);
    expect(profile.text('name'), 'QA Test Worker');
  }, skip: !_live, timeout: const Timeout(Duration(minutes: 2)));
}
