import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:serviqo/models/worker_profile.dart';
import 'package:serviqo/routes/app_routes.dart';
import 'package:serviqo/screens/auth/login_screen.dart';
import 'package:serviqo/screens/home/home_screen.dart';
import 'package:serviqo/screens/dashboard/dashboard_screens.dart';
import 'package:serviqo/screens/worker/worker_setup_screen.dart';
import 'package:serviqo/screens/worker/worker_reviews_screen.dart';
import 'package:serviqo/services/auth_service.dart';
import 'package:serviqo/services/worker_service.dart';
import 'package:serviqo/theme/app_theme.dart';
import 'package:serviqo/widgets/common_widgets.dart';

class MemoryWorkerService extends WorkerService {
  final Map<String, dynamic> saved = {
    '_id': 'worker',
    'role': 'worker',
    'name': 'Test Worker',
    'phone': '+923001234567',
    'email': 'worker@example.com',
    'experience': 0,
    'skills': <String>[],
    'portfolio': <Map<String, dynamic>>[]
  };
  bool failLoad = false;
  bool failSave = false;
  Uint8List? uploadedPhoto;
  @override
  Future<WorkerProfile> profile() async {
    if (failLoad) throw ApiException('Connection unavailable');
    return WorkerProfile(saved);
  }

  @override
  Future<void> updateProfile(Map<String, dynamic> values,
      {Uint8List? image, String? filename}) async {
    if (failSave) throw ApiException('Unable to save profile');
    saved.addAll(values);
    if (image != null) uploadedPhoto = image;
  }

  @override
  Future<void> updateSkills(
      List<String> skills, String category, double? rate) async {
    saved.addAll({'skills': skills, 'serviceCategory': category});
  }

  @override
  Future<void> updateAvailability(Map<String, DaySchedule> schedule) async {
    saved['availability'] =
        schedule.map((key, value) => MapEntry(key, value.toJson()));
  }

  @override
  Future<List<WorkerReview>> reviews(String id) async => [
        WorkerReview({
          'rating': 5,
          'comment': 'Careful work',
          'customer': {'name': 'Customer One'}
        }),
        WorkerReview({
          'rating': 3,
          'comment': 'Completed the repair',
          'customer': {'name': 'Customer Two'}
        })
      ];

  @override
  Future<Map<String, dynamic>> addPortfolio(
      Uint8List image, String filename, String caption) async {
    final item = {'_id': 'photo-id', 'title': caption, 'image': ''};
    (saved['portfolio'] as List).add(item);
    return item;
  }

  @override
  Future<List<Map<String, dynamic>>> removePortfolio(String id) async {
    (saved['portfolio'] as List).removeWhere((item) => item['_id'] == id);
    return (saved['portfolio'] as List).cast<Map<String, dynamic>>();
  }
}

class FixtureImagePicker extends ImagePicker {
  final XFile image;
  FixtureImagePicker(this.image);
  @override
  Future<XFile?> pickImage(
          {required ImageSource source,
          double? maxWidth,
          double? maxHeight,
          int? imageQuality,
          CameraDevice preferredCameraDevice = CameraDevice.rear,
          bool requestFullMetadata = true}) async =>
      image;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => AuthService.instance.user = null);
  Future<void> app(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.theme, home: screen));
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String label, String value) async {
    final field = find.byWidgetPredicate((widget) =>
        widget is TextField &&
        (widget.decoration?.labelText == label ||
            widget.decoration?.hintText == label));
    final target = find.byWidgetPredicate(
        (widget) => widget is AppTextField && widget.label == label);
    final input = field.evaluate().isNotEmpty
        ? field
        : find.descendant(of: target, matching: find.byType(TextFormField));
    await tester.ensureVisible(input);
    await tester.enterText(input, value);
    await tester.pump();
  }

  testWidgets(
      'worker setup saves category, profile, skills, experience and schedule into preview',
      (tester) async {
    final service = MemoryWorkerService();
    await app(tester, WorkerSetupScreen(service: service));
    await tester.tap(find.text('Electrician'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Build your professional profile'), findsOneWidget);
    await enter(tester, 'City / Service Area', 'Lahore');
    await enter(tester, 'Professional Bio', 'Residential wiring and repairs.');
    await tester.tap(find.text('Save & Continue'));
    await tester.pumpAndSettle();
    expect(find.text('What are your specialties?'), findsOneWidget);
    await tester.tap(find.text('House Wiring'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await enter(tester, 'Years of experience', '4');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('No work photos yet. You can add them now or later.'),
        findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).first);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Profile Preview'), findsOneWidget);
    expect(find.text('Finish setup'), findsOneWidget);
    expect(service.saved['city'], 'Lahore');
    expect(service.saved['skills'], ['House Wiring']);
    expect(service.saved['experience'], 4);
    expect((service.saved['availability'] as Map)['monday']['available'], true);
    expect(tester.takeException(), isNull);
  });
  testWidgets('profile photo selection saves the selected image bytes',
      (tester) async {
    final bytes = (await rootBundle.load('assets/images/serviqo_logo.png'))
        .buffer
        .asUint8List();
    final service = MemoryWorkerService();
    final picker = FixtureImagePicker(XFile.fromData(bytes,
        path: 'profile.png', name: 'profile.png', mimeType: 'image/png'));
    await app(
        tester,
        WorkerSetupScreen(
            service: service, initialStep: 1, imagePicker: picker));
    await tester.tap(find.text('Upload Photo'));
    await tester.pumpAndSettle();
    await enter(tester, 'City / Service Area', 'Lahore');
    await enter(tester, 'Professional Bio', 'Wiring and repairs');
    await tester.tap(find.text('Save & Continue'));
    await tester.pumpAndSettle();
    expect(service.uploadedPhoto, bytes);
  });
  testWidgets(
      'portfolio selection uploads a caption and removes the server item',
      (tester) async {
    final bytes = (await rootBundle.load('assets/images/serviqo_logo.png'))
        .buffer
        .asUint8List();
    final service = MemoryWorkerService();
    final picker = FixtureImagePicker(XFile.fromData(bytes,
        path: 'work.png', name: 'work.png', mimeType: 'image/png'));
    await app(
        tester,
        WorkerSetupScreen(
            service: service, initialStep: 4, imagePicker: picker));
    await tester.tap(find.text('Add work photo'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Lighting installation');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Lighting installation'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove work photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(service.saved['portfolio'], isEmpty);
  });
  testWidgets('load and save failures keep the setup retryable',
      (tester) async {
    final service = MemoryWorkerService()..failLoad = true;
    await app(tester, WorkerSetupScreen(service: service));
    expect(find.text('Connection unavailable'), findsOneWidget);
    service.failLoad = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    service.failSave = true;
    await tester.tap(find.text('Plumber'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('What service do you provide?'), findsOneWidget);
    expect(find.text('Unable to save profile'), findsOneWidget);
  });
  testWidgets('reviews show real cards and calculated rating distribution',
      (tester) async {
    await app(
        tester,
        WorkerReviewsScreen(
            service: MemoryWorkerService(), workerId: 'worker'));
    expect(find.text('Customer One'), findsOneWidget);
    expect(find.text('Customer Two'), findsOneWidget);
    expect(find.text('4.0'), findsOneWidget);
    expect(find.text('50%'), findsNWidgets(2));
    expect(find.text('Careful work'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'customers land on their dashboard; worker routes reject other roles',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) =>
                AppRoutes.routes[AppRoutes.workerSetup]!(context))));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    AuthService.instance.user = {'role': 'customer', 'name': 'Customer'};
    Future<Widget> resolve(String route) async {
      late Widget screen;
      await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
        screen = AppRoutes.routes[route]!(context);
        return const SizedBox();
      })));
      return screen;
    }

    expect(await resolve(AppRoutes.home), isA<CustomerDashboardScreen>());
    expect(
        await resolve(AppRoutes.workerSetup), isNot(isA<WorkerSetupScreen>()));
    expect(await resolve(AppRoutes.workerSetup), isA<HomeScreen>());
  });
}
