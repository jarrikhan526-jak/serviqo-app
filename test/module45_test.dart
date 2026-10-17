import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:serviqo/models/tracking.dart';
import 'support/fake_tracking_repository.dart';
import 'package:serviqo/models/proposal.dart';
import 'package:serviqo/models/service_job.dart';
import 'package:serviqo/screens/bidding/available_jobs_screen.dart';
import 'package:serviqo/screens/bidding/bidding_widgets.dart';
import 'package:serviqo/screens/bidding/job_proposals_screen.dart';
import 'package:serviqo/screens/bidding/my_proposals_screen.dart';
import 'package:serviqo/screens/bidding/proposal_form_screen.dart';
import 'package:serviqo/screens/tracking/communication_screens.dart';
import 'package:serviqo/screens/tracking/customer_tracking_screens.dart';
import 'package:serviqo/screens/tracking/worker_tracking_screens.dart';
import 'package:serviqo/models/worker_profile.dart';
import 'package:serviqo/screens/dashboard/dashboard_screens.dart';
import 'package:serviqo/screens/recommendations/recommendations_screen.dart';
import 'package:serviqo/services/bid_service.dart';
import 'package:serviqo/services/dashboard_service.dart';
import 'package:serviqo/services/recommendation_service.dart';
import 'package:serviqo/services/job_service.dart';
import 'package:serviqo/theme/app_theme.dart';

// Fixtures live only in tests. Module 4 screens use real services in the app.
final _now = DateTime.now();

ServiceJob job(String id,
        {String title = 'Bedroom Fan Installation',
        String category = 'Electrician',
        String status = 'open',
        int bids = 0}) =>
    ServiceJob({
      '_id': id,
      'title': title,
      'description':
          'I need a ceiling fan installed in my bedroom. The mounting point and wiring are already available.',
      'category': category,
      'status': status,
      'location': {'city': 'Lahore', 'area': 'Johar Town'},
      'budgetRange': 'PKR 2,000 – 3,000',
      'urgency': '17 Oct 2026 · 10:00 AM – 12:00 PM',
      'createdAt': _now.subtract(const Duration(hours: 2)).toIso8601String(),
      'totalBids': bids,
      'customer': {'_id': 'c1', 'name': 'Sara Ahmed', 'city': 'Lahore'},
      'images': <String>[],
    });

Proposal bid(String id, String status, num amount,
        {String name = 'Bilal Ahmed', ServiceJob? forJob, int? days = 1}) =>
    Proposal({
      '_id': id,
      'amount': amount,
      'proposal':
          'Hello, I can inspect the leaking pipe joint and repair or replace the faulty fitting.',
      'estimatedDays': days,
      'status': status,
      'createdAt': '2026-10-15T09:00:00Z',
      'worker': {
        '_id': 'w-$id',
        'name': name,
        'serviceCategory': 'Plumber',
        'city': 'Lahore',
        'rating': 4.8,
        'completedJobs': 12
      },
      if (forJob != null) 'job': forJob.data,
    });

class FakeJobService extends JobService {
  final List<ServiceJob> jobs;
  String? lastCategory;
  FakeJobService(this.jobs);
  @override
  Future<JobPageData> list(
      {String status = '',
      String category = '',
      String city = '',
      String query = '',
      int page = 1,
      int limit = 10}) async {
    lastCategory = category;
    return JobPageData(jobs, 1, 1, jobs.length);
  }

  @override
  Future<ServiceJob> detail(String id) async =>
      jobs.firstWhere((j) => j.id == id);
}

class FakeBidService extends BidService {
  List<Proposal> mineList;
  List<Proposal> jobList;
  Map<String, Object?>? submitted;
  String? accepted;
  bool failSubmit = false;
  FakeBidService({this.mineList = const [], this.jobList = const []});
  @override
  Future<Proposal> submit(
      {required String jobId,
      required String amount,
      required String message,
      int? estimatedDays}) async {
    if (failSubmit) throw Exception('You have already bid on this job');
    submitted = {'jobId': jobId, 'amount': amount, 'days': estimatedDays};
    return bid('new', 'pending', num.parse(amount), days: estimatedDays);
  }

  @override
  Future<List<Proposal>> mine() async => mineList;
  @override
  Future<List<Proposal>> forJob(String jobId) async => jobList;
  @override
  Future<Proposal> accept(String bidId) async {
    accepted = bidId;
    return bid(bidId, 'accepted', 3500);
  }
}

class FakeDashboardService extends DashboardService {
  @override
  Future<WorkerDashboardData> worker() async =>
      const WorkerDashboardData(2, 1, 3, {
        'isVerified': true,
        'cnicVerified': true,
        'rating': 4.8,
        'totalReviews': 12
      }, []);
}

WorkerRecommendation rec(String id, String name, double score,
        {String city = 'Lahore', int reviews = 12}) =>
    WorkerRecommendation(
        worker: {
          '_id': id,
          'name': name,
          'serviceCategory': 'Electrician',
          'city': city,
          'skills': [
            'Fan Installation',
            'House Wiring',
            'Switch & Socket Repair'
          ],
          'experience': 5,
          'rating': 4.8,
          'totalReviews': reviews,
          'completedJobs': 21,
          'hourlyRate': 900,
        },
        score: score,
        reasons: [
          'Offers the requested Electrician service',
          'Skills match: fan, installation, switch',
          if (city == 'Lahore') 'Located in Lahore',
        ],
        helpfulVotes: 0,
        notHelpfulVotes: 0);

class FakeRecommendationService extends RecommendationService {
  final List<(String, bool)> votes = [];
  bool fail = false;
  @override
  Future<RecommendationResult> forJob(String jobId) async {
    if (fail) {
      throw Exception(
          'Recommendations are temporarily unavailable. Please try again.');
    }
    return RecommendationResult('gemini_hybrid', [
      'ceiling fan installation',
      'switch wiring'
    ], [
      rec('w1', 'Ahmed Khan', 81.4),
      rec('w2', 'Usman Ali', 44.8, city: 'Rawalpindi', reviews: 0),
    ]);
  }

  @override
  Future<void> feedback(String jobId, String workerId, bool helpful) async =>
      votes.add((workerId, helpful));

  @override
  Future<(WorkerProfile, List<WorkerReview>)> workerProfile(
          String workerId) async =>
      (
        WorkerProfile({
          '_id': workerId,
          'name': 'Ahmed Khan',
          'serviceCategory': 'Electrician',
          'city': 'Lahore',
          'bio': 'Residential wiring and fan installation.',
          'experience': 5,
          'skills': ['Fan Installation', 'House Wiring'],
          'rating': 4.8,
          'totalReviews': 12,
        }),
        <WorkerReview>[]
      );
}

FakeTrackingRepository demo({bool worker = false}) =>
    FakeTrackingRepository(worker: worker);

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  final boundary = GlobalKey();
  final pushed = <String?>[];

  Future<void> app(WidgetTester tester, Widget child,
      {double width = 393, double scale = 1, String name = ""}) async {
    await tester.pumpWidget(const SizedBox.shrink());
    tester.view.physicalSize = Size(width, 852);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(RepaintBoundary(
        key: boundary,
        child: MaterialApp(
            theme: AppTheme.theme,
            debugShowCheckedModeBanner: false,
            builder: (context, c) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: c!),
            onGenerateRoute: (settings) {
              pushed.add(settings.name);
              return MaterialPageRoute(
                  settings: settings,
                  builder: (_) =>
                      Scaffold(body: Text('route:${settings.name}')));
            },
            home: child)));
    await tester.pumpAndSettle();
    final error = tester.takeException();
    expect(error, isNull,
        reason:
            "$name: ${error is FlutterError ? error.diagnostics.map((d) => d.toString()).join(" | ") : error}");
  }

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    final list = find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down);
    await tester.scrollUntilVisible(finder, 200, scrollable: list.first);
    await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester, String name) async {
    if (Platform.environment['SERVIQO_CAPTURE'] != '1') return;
    await tester.runAsync(() async {
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('.dart_tool/ui_review/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  Future<void> scrollAll(WidgetTester tester, {String? captureAs}) async {
    final positions = find
        .byType(Scrollable)
        .evaluate()
        .map((e) => ((e as StatefulElement).state as ScrollableState).position)
        .where((p) => p.hasContentDimensions && p.axis == Axis.vertical)
        .toList()
      ..sort((a, b) => b.maxScrollExtent.compareTo(a.maxScrollExtent));
    if (positions.isEmpty) return;
    final main = positions.first;
    main.jumpTo(main.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    if (captureAs != null && main.maxScrollExtent > 0) {
      await capture(tester, '$captureAs-bottom');
    }
    main.jumpTo(0);
    await tester.pumpAndSettle();
  }

  final openJob = job('job-open');
  final sinkJob = job('job-sink',
      title: 'Kitchen Sink Leak Repair', category: 'Plumber', bids: 3);

  // Every screen, built fresh for each size.
  final screens = <String, Widget Function()>{
    'm4-available-jobs': () =>
        AvailableJobsScreen(service: FakeJobService([openJob, sinkJob])),
    'm4-filter-jobs': () => const JobFilterScreen(
        initial:
            JobFilter(query: 'Electrical repair', category: 'Electrician')),
    'm4-worker-job-detail': () => WorkerJobDetailScreen(
        jobs: FakeJobService([openJob]),
        bids: FakeBidService(),
        jobId: 'job-open'),
    'm4-proposal-form': () =>
        ProposalFormScreen(service: FakeBidService(), job: openJob),
    'm4-my-proposals': () => MyProposalsScreen(
            service: FakeBidService(mineList: [
          bid('p1', 'pending', 2500, forJob: openJob),
          bid('p2', 'accepted', 1800,
              forJob: job('j2', title: 'Switch & Socket Repair')),
          bid('p3', 'rejected', 6500,
              forJob: job('j3', title: 'House Wiring Inspection')),
        ])),
    'm4-my-proposals-empty': () => MyProposalsScreen(service: FakeBidService()),
    'm4-proposal-pending': () => MyProposalDetailScreen(
        proposal: bid('p1', 'pending', 2500, forJob: openJob)),
    'm4-proposal-accepted': () => MyProposalDetailScreen(
        proposal: bid('p2', 'accepted', 1800,
            forJob: job('j2', title: 'Switch & Socket Repair'))),
    'm4-proposal-not-selected': () => MyProposalDetailScreen(
        proposal: bid('p3', 'rejected', 6500,
            forJob: job('j3', title: 'House Wiring Inspection'))),
    'm4-job-proposals': () => JobProposalsScreen(
        jobs: FakeJobService([sinkJob]),
        bids: FakeBidService(jobList: [
          bid('b1', 'pending', 3500),
          bid('b2', 'pending', 4000, name: 'Usman Ali', days: 2),
          bid('b3', 'pending', 4500, name: 'Hamza Raza'),
        ]),
        jobId: 'job-sink'),
    'm4-job-proposals-empty': () => JobProposalsScreen(
        jobs: FakeJobService([sinkJob]),
        bids: FakeBidService(),
        jobId: 'job-sink'),
    'm4-proposal-detail': () => ProposalDetailScreen(
        args: ProposalArgs(sinkJob, bid('b1', 'pending', 3500))),
    'm4-compare': () => CompareProposalsScreen(
            args: ProposalArgs(sinkJob, bid('b1', 'pending', 3500), [
          bid('b1', 'pending', 3500),
          bid('b2', 'pending', 4000, name: 'Usman Ali', days: 2),
        ])),
    'm4-confirm-selection': () => ConfirmSelectionScreen(
        service: FakeBidService(),
        args: ProposalArgs(sinkJob, bid('b1', 'pending', 3500))),
    'm5-01-active-jobs': () => ActiveJobsScreen(repository: demo()),
    'm5-02-track-job': () =>
        TrackJobScreen(repository: demo(), jobId: 'job-sink'),
    'm5-03-assigned-jobs': () =>
        AssignedJobsScreen(repository: demo(worker: true)),
    'm5-04-assigned-detail': () => AssignedJobDetailScreen(
        repository: demo(worker: true), jobId: 'job-fan'),
    'm5-05-update-status': () =>
        UpdateJobStatusScreen(repository: demo(worker: true), jobId: 'job-fan'),
    'm5-06-notifications': () =>
        NotificationsScreen(repository: demo(), worker: false),
    'm5-07-messages': () =>
        MessagesInboxScreen(repository: demo(), worker: false),
    'm5-08-conversation': () => ConversationScreen(
        repository: demo(), conversationId: 'c-sink', worker: false),
    'm5-09-mark-completed': () =>
        MarkCompletedScreen(repository: demo(worker: true), jobId: 'job-fan'),
    'm5-10-confirm-completion': () =>
        ConfirmCompletionScreen(repository: demo(), jobId: 'job-fan'),
    'm5-12-job-history': () =>
        JobHistoryScreen(repository: demo(), jobId: 'job-switch'),
    'm7-customer-dashboard': () => CustomerDashboardScreen(
        jobs: FakeJobService([openJob, sinkJob]), repository: demo()),
    'm7-worker-dashboard': () => WorkerDashboardScreen(
        service: FakeDashboardService(),
        jobs: FakeJobService([openJob]),
        repository: demo(worker: true)),
    'm9-recommendations': () => RecommendationsScreen(
        jobId: 'job-open',
        jobs: FakeJobService([openJob]),
        service: FakeRecommendationService()),
    'm9-worker-profile': () => WorkerPublicProfileScreen(
        workerId: 'w1', service: FakeRecommendationService()),
  };

  for (final width in [360.0, 393.0, 412.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('modules 4–5 render without overflow at $width dp, $scale×',
          (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        for (final entry in screens.entries) {
          await app(tester, entry.value(),
              width: width, scale: scale, name: entry.key);
          final main = width == 393 && scale == 1;
          if (main) await capture(tester, entry.key);
          await scrollAll(tester, captureAs: main ? entry.key : null);
        }
        // Screen 11 needs a confirmed job.
        final repo = demo();
        await repo.confirmCompletion('job-fan');
        await app(
            tester, JobCompletedScreen(repository: repo, jobId: 'job-fan'),
            width: width, scale: scale);
        if (width == 393 && scale == 1) {
          await capture(tester, 'm5-11-job-completed');
        }
        await scrollAll(tester);
      });
    }
  }

  testWidgets('worker submits a real proposal payload and sees success',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    final service = FakeBidService();
    await app(tester, ProposalFormScreen(service: service, job: openJob));
    await tester.tap(find.text('Submit Proposal'));
    await tester.pumpAndSettle();
    expect(service.submitted, isNull, reason: 'empty form must not submit');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Proposed price'), '2500');
    await tester.enterText(
        find.byWidgetPredicate((w) =>
            w is TextField &&
            w.decoration?.hintText?.startsWith('Explain') == true),
        'I can install your bedroom ceiling fan safely today.');
    await tester.ensureVisible(find.text('Submit Proposal'));
    await tester.tap(find.text('Submit Proposal'));
    await tester.pumpAndSettle();
    expect(service.submitted?['jobId'], 'job-open');
    expect(service.submitted?['amount'], '2500');
    expect(find.text('Proposal submitted!'), findsOneWidget);
    await capture(tester, 'm4-proposal-submitted');
  });

  testWidgets('a rejected submission keeps the entered proposal',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    final service = FakeBidService()..failSubmit = true;
    await app(tester, ProposalFormScreen(service: service, job: openJob));
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Proposed price'), '2500');
    await tester.enterText(
        find.byWidgetPredicate((w) =>
            w is TextField &&
            w.decoration?.hintText?.startsWith('Explain') == true),
        'I can install your bedroom ceiling fan safely today.');
    await tester.ensureVisible(find.text('Submit Proposal'));
    await tester.tap(find.text('Submit Proposal'));
    await tester.pumpAndSettle();
    expect(find.text('Exception: You have already bid on this job'),
        findsOneWidget);
    expect(find.text('I can install your bedroom ceiling fan safely today.'),
        findsOneWidget);
  });

  testWidgets('customer must confirm review before assigning a worker',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    final service = FakeBidService();
    await app(
        tester,
        ConfirmSelectionScreen(
            service: service,
            args: ProposalArgs(sinkJob, bid('b1', 'pending', 3500))));
    await tester.tap(find.text('Confirm & Assign Job'));
    await tester.pumpAndSettle();
    expect(service.accepted, isNull);
    await reveal(tester,
        find.text("I have reviewed the worker's proposal and job details."));
    await tester.tap(
        find.text("I have reviewed the worker's proposal and job details."));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm & Assign Job'));
    await tester.pumpAndSettle();
    expect(service.accepted, 'b1');
    expect(find.text('Worker assigned!'), findsOneWidget);
    await capture(tester, 'm4-worker-assigned');
  });

  testWidgets('available jobs chip filters by the worker category',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    final service = FakeJobService([openJob]);
    await app(tester, AvailableJobsScreen(service: service));
    expect(find.text('Bedroom Fan Installation'), findsOneWidget);
    await tester.tap(find.text('View Job'));
    await tester.pumpAndSettle();
    expect(pushed.last, '/work/jobs/detail');
  });

  testWidgets('worker completion report is a message; job stays in progress',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    final repo = demo(worker: true);
    await app(tester, MarkCompletedScreen(repository: repo, jobId: 'job-fan'));
    await tester.enterText(find.byType(TextFormField),
        'Ceiling fan installed and tested for proper operation.');
    // A failed send keeps the text and does not leave the form.
    repo.failNextAction = true;
    await tester.ensureVisible(find.text('Send to Customer'));
    await tester.tap(find.text('Send to Customer'));
    await tester.pumpAndSettle();
    expect(find.text('Customer notified'), findsNothing);
    expect(find.textContaining('Ceiling fan installed'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send to Customer'));
    await tester.pumpAndSettle();
    expect(find.text('Customer notified'), findsOneWidget);
    expect(
        repo.actions.any((a) => a.startsWith('send:Work finished:')), isTrue);
    expect(repo.job('job-fan')!.stage, TrackStage.inProgress,
        reason: 'only the customer can complete a job');
    await capture(tester, 'm5-09-message-sent');
  });

  testWidgets('customer confirmation completes the job; issue path does not',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    final repo = demo();
    await app(
        tester, ConfirmCompletionScreen(repository: repo, jobId: 'job-fan'));
    await reveal(tester, find.text('I need to discuss an issue'));
    await tester.tap(find.text('I need to discuss an issue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discuss the Issue'));
    await tester.pumpAndSettle();
    expect(repo.job('job-fan')!.stage, TrackStage.inProgress);
    expect(repo.actions, contains('open:job-fan'));
    expect(pushed.last, '/messages/conversation');
    await app(
        tester, ConfirmCompletionScreen(repository: repo, jobId: 'job-fan'));
    await tester.tap(find.text('Confirm Completion'));
    await tester.pumpAndSettle();
    expect(repo.actions, contains('complete:job-fan'));
    expect(repo.job('job-fan')!.stage, TrackStage.completed);
    expect(pushed.last, '/tracking/completed');
    expect(repo.job('job-fan')!.events.first.title, 'Job Completed');
  });

  testWidgets('a failed completion keeps the job active and shows the error',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    final repo = demo()..failNextAction = true;
    await app(
        tester, ConfirmCompletionScreen(repository: repo, jobId: 'job-fan'));
    await tester.tap(find.text('Confirm Completion'));
    await tester.pumpAndSettle();
    expect(find.text('Simulated server error'), findsOneWidget);
    expect(repo.job('job-fan')!.stage, TrackStage.inProgress);
  });

  testWidgets(
      'conversation sends through the repository and failed messages retry',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    final repo = demo();
    await app(
        tester,
        ConversationScreen(
            repository: repo, conversationId: 'c-sink', worker: false));
    expect(repo.actions, contains('load:c-sink'));
    await tester.enterText(find.byType(TextField), 'See you at 10.');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Send message'));
    await tester.pumpAndSettle();
    expect(find.text('See you at 10.'), findsOneWidget);
    expect(repo.messages('c-sink').last.state, MessageState.sent);
    repo.failNextAction = true;
    await tester.enterText(find.byType(TextField), 'Second message');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Send message'));
    await tester.pumpAndSettle();
    expect(find.text('Not sent'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Not sent'), findsNothing);
  });

  testWidgets('notification filters and mark-all-read', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    final repo = demo();
    await app(tester, NotificationsScreen(repository: repo, worker: false));
    await tester.tap(find.text('Unread'));
    await tester.pumpAndSettle();
    expect(find.text('Job completed'), findsNothing);
    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();
    expect(repo.actions, contains('markAllRead'));
    expect(find.text("You're all caught up"), findsOneWidget);
  });

  testWidgets('history filters show completed jobs with recorded activity',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    await app(tester, JobHistoryScreen(repository: demo()));
    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();
    expect(find.text('Switch & Socket Repair'), findsOneWidget);
    expect(find.text('Job Completed'), findsOneWidget);
    await tester.tap(find.text('Cancelled'));
    await tester.pumpAndSettle();
    expect(find.text('No jobs in this view'), findsOneWidget);
  });

  testWidgets(
      'recommendations run on request, show reasons and record feedback',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    final service = FakeRecommendationService();
    await app(
        tester,
        RecommendationsScreen(
            jobId: 'job-open',
            jobs: FakeJobService([openJob]),
            service: service));
    expect(find.text('Ahmed Khan'), findsNothing,
        reason: 'nothing is sent for AI analysis until the customer asks');
    await tester.tap(find.text('Find Recommended Workers'));
    await tester.pumpAndSettle();
    expect(find.text('1. Ahmed Khan'), findsOneWidget);
    expect(find.text('Relevance score 81 / 100'), findsOneWidget);
    await reveal(tester, find.text('No reviews yet'));
    expect(find.text('No reviews yet'), findsOneWidget);
    await capture(tester, 'm9-recommendations-results');
    await tester.ensureVisible(find.byTooltip('Helpful').first);
    await tester.tap(find.byTooltip('Helpful').first);
    await tester.pumpAndSettle();
    expect(service.votes, [('w1', true)]);

    final failing = FakeRecommendationService()..fail = true;
    await app(
        tester,
        RecommendationsScreen(
            jobId: 'job-open',
            jobs: FakeJobService([openJob]),
            service: failing));
    await tester.tap(find.text('Find Recommended Workers'));
    await tester.pumpAndSettle();
    expect(find.textContaining('temporarily unavailable'), findsOneWidget);
    expect(find.text('Try Again'), findsOneWidget);
    expect(find.text('1. Ahmed Khan'), findsNothing,
        reason: 'no recommendations are invented when the service fails');
  });
}
