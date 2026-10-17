import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:serviqo/models/service_job.dart';
import 'package:serviqo/models/worker_profile.dart';
import 'package:serviqo/screens/jobs/job_detail_screen.dart';
import 'package:serviqo/screens/jobs/job_form_screen.dart';
import 'package:serviqo/screens/jobs/jobs_screen.dart';
import 'package:serviqo/screens/worker/worker_profile_screen.dart';
import 'package:serviqo/screens/worker/worker_reviews_screen.dart';
import 'package:serviqo/screens/worker/worker_setup_screen.dart';
import 'package:serviqo/services/job_service.dart';
import 'package:serviqo/theme/app_theme.dart';
import 'worker_screens_test.dart' show MemoryWorkerService, FixtureImagePicker;

// Fixtures live only in tests. Production screens keep their real services.
class VisualWorkerService extends MemoryWorkerService {
  VisualWorkerService() {
    saved.addAll({
      'name': 'Test Professional',
      'serviceCategory': 'Electrician',
      'city': 'Lahore',
      'bio':
          'Residential wiring, installation and reliable electrical repairs.',
      'experience': 5,
      'skills': [
        'House Wiring',
        'Lighting Installation',
        'Switch & Socket Repair'
      ],
      'availability': {
        for (final day in weekDays)
          day: {'available': day != 'sunday', 'from': '09:00', 'to': '18:00'}
      },
    });
  }
  @override
  Future<List<WorkerReview>> reviews(String id) async => [];
}

final fixtureJob = ServiceJob({
  '_id': 'visual-job',
  'title': 'Kitchen sink repair',
  'description':
      'Water collects beneath the kitchen sink. Please inspect the pipes and repair the leaking connection.',
  'category': 'Plumber',
  'status': 'open',
  'location': {'city': 'Lahore', 'area': 'Service area'},
  'budgetRange': 'PKR 3,000 – 5,000',
  'urgency': 'Flexible timing',
  'createdAt': '2026-10-15T10:00:00Z',
  'images': <String>[],
});

class VisualJobService extends JobService {
  final bool empty;
  Map<String, String>? submitted;
  String? requestedStatus;
  VisualJobService({this.empty = false});
  @override
  Future<JobPageData> list(
      {String status = '',
      String category = '',
      String city = '',
      String query = '',
      int page = 1,
      int limit = 10}) async {
    requestedStatus = status;
    return JobPageData(empty ? [] : [fixtureJob], 1, 1, empty ? 0 : 1);
  }

  @override
  Future<ServiceJob> detail(String id) async => fixtureJob;
  @override
  Future<ServiceJob> save(Map<String, String> values,
      {String? id, List<JobPhoto> photos = const []}) async {
    submitted = values;
    return fixtureJob;
  }
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  final boundaryKey = GlobalKey();
  Future<void> app(
      WidgetTester tester, Widget child, double width, double scale) async {
    await tester.pumpWidget(const SizedBox.shrink());
    tester.view.physicalSize = Size(width, 852);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(RepaintBoundary(
        key: boundaryKey,
        child: MaterialApp(
          theme: AppTheme.theme,
          debugShowCheckedModeBanner: false,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: child,
        )));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Future<void> capture(
      WidgetTester tester, String name, double width, double scale) async {
    if (Platform.environment['SERVIQO_CAPTURE'] != '1' ||
        scale != 1 ||
        width != 393) {
      return;
    }
    await tester.runAsync(() async {
      final boundary = boundaryKey.currentContext!.findRenderObject()!
          as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('.dart_tool/ui_review/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  Future<void> checkScroll(WidgetTester tester) async {
    final scrollables = find.byType(Scrollable);
    for (final scrollable in scrollables.evaluate().toList()) {
      if (!scrollable.mounted) continue;
      final state = (scrollable as StatefulElement).state as ScrollableState;
      if (!state.position.hasContentDimensions) continue;
      state.position.jumpTo(state.position.maxScrollExtent);
      await tester.pump();
      expect(tester.takeException(), isNull);
      if (scrollable.mounted) state.position.jumpTo(0);
    }
    await tester.pumpAndSettle();
  }

  Future<void> captureMore(
      WidgetTester tester, String name, double width, double scale) async {
    if (width != 393 ||
        scale != 1 ||
        Platform.environment['SERVIQO_CAPTURE'] != '1') {
      return;
    }
    final positions = find
        .byType(Scrollable)
        .evaluate()
        .map((element) =>
            ((element as StatefulElement).state as ScrollableState).position)
        .where((position) => position.hasContentDimensions)
        .toList()
      ..sort((a, b) => b.maxScrollExtent.compareTo(a.maxScrollExtent));
    if (positions.isEmpty) {
      return;
    }
    final position = positions.first;
    position.jumpTo(position.maxScrollExtent / 2);
    await tester.pumpAndSettle();
    await capture(tester, '$name-middle', width, scale);
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    await capture(tester, '$name-bottom', width, scale);
    position.jumpTo(0);
    await tester.pumpAndSettle();
  }

  Future<void> next(WidgetTester tester) async {
    final button = find.text('Continue');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Future<void> enter(WidgetTester tester, String hint, String value) async {
    final field = find.byWidgetPredicate((w) =>
        w is TextField &&
        (w.decoration?.hintText == hint || w.decoration?.labelText == hint));
    await tester.ensureVisible(field);
    await tester.enterText(field, value);
    await tester.pump();
  }

  for (final width in [360.0, 393.0, 412.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('worker screens at $width dp and text scale $scale',
          (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        for (var step = 0; step < 6; step++) {
          await app(
              tester,
              WorkerSetupScreen(
                  service: VisualWorkerService(), initialStep: step),
              width,
              scale);
          await capture(tester, 'worker-$step', width, scale);
          await captureMore(tester, 'worker-$step', width, scale);
          await checkScroll(tester);
        }
        await app(tester, WorkerProfileScreen(service: VisualWorkerService()),
            width, scale);
        await capture(tester, 'worker-preview', width, scale);
        await captureMore(tester, 'worker-preview', width, scale);
        await checkScroll(tester);
        await app(
            tester,
            WorkerReviewsScreen(
                service: VisualWorkerService(), workerId: 'worker'),
            width,
            scale);
        await capture(tester, 'worker-reviews-empty', width, scale);
        await checkScroll(tester);
      });
      testWidgets('job flow and management at $width dp and text scale $scale',
          (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final service = VisualJobService();
        final bytes = (await rootBundle.load('assets/images/hero_image_1.png'))
            .buffer
            .asUint8List();
        final picker = FixtureImagePicker(XFile.fromData(bytes,
            path: 'reference.png', name: 'reference.png'));
        await app(tester, JobFormScreen(service: service, picker: picker),
            width, scale);
        await tester.tap(find.text('Plumber'));
        await tester.pumpAndSettle();
        await capture(tester, 'job-category', width, scale);
        await checkScroll(tester);
        await next(tester);
        await enter(tester, 'Job Title', 'Kitchen sink repair');
        await enter(
            tester, 'Describe the problem', fixtureJob.text('description'));
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await capture(tester, 'job-details-form', width, scale);
        await next(tester);
        await enter(tester, 'City', 'Lahore');
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        tester.view.resetViewInsets();
        await enter(tester, 'Area / service address', 'Service area');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await capture(tester, 'job-location', width, scale);
        await next(tester);
        await enter(tester, '3,000', '3000');
        await enter(tester, '5,000', '5000');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await capture(tester, 'job-budget', width, scale);
        await next(tester);
        await tester.ensureVisible(find.text('Gallery'));
        await tester.tap(find.text('Gallery'));
        await tester.pumpAndSettle();
        expect(find.text('Attached photos (1/5)'), findsOneWidget);
        await tester.ensureVisible(find.byTooltip('Remove photo'));
        await tester.tap(find.byTooltip('Remove photo'));
        await tester.pumpAndSettle();
        expect(find.text('Attached photos (0/5)'), findsOneWidget);
        await tester.ensureVisible(find.text('Gallery'));
        await tester.tap(find.text('Gallery'));
        await tester.pumpAndSettle();
        await capture(tester, 'job-photos', width, scale);
        await captureMore(tester, 'job-photos', width, scale);
        await checkScroll(tester);
        await next(tester);
        await capture(tester, 'job-review', width, scale);
        await captureMore(tester, 'job-review', width, scale);
        await checkScroll(tester);
        await tester.tap(find.text('Publish Job'));
        await tester.pumpAndSettle();
        expect(service.submitted?['category'], 'Plumber');
        expect(service.submitted?['budgetRange'], 'PKR 3000 – 5000');
        expect(find.text('Your job is live!'), findsOneWidget);
        await capture(tester, 'job-success', width, scale);
        await checkScroll(tester);
        await app(tester, JobsScreen(service: service), width, scale);
        await capture(tester, 'job-list', width, scale);
        await checkScroll(tester);
        for (var i = 0; i < 6 && find.text('Open').evaluate().isEmpty; i++) {
          await tester.drag(
              find.byType(Scrollable).first, const Offset(0, -250));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text('Open').first);
        await tester.pumpAndSettle();
        expect(service.requestedStatus, 'open');
        await app(tester, JobsScreen(service: VisualJobService(empty: true)),
            width, scale);
        await capture(tester, 'job-list-empty', width, scale);
        await checkScroll(tester);
        await app(
            tester,
            JobDetailScreen(service: service, jobId: 'visual-job'),
            width,
            scale);
        await capture(tester, 'job-management', width, scale);
        await checkScroll(tester);
      });
    }
  }
}
