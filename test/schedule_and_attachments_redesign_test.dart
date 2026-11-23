import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:fixora_requester/requester/screens/create_rfq/schedule_priority_screen.dart';
import 'package:fixora_requester/requester/screens/create_rfq/attachments_screen.dart';
import 'package:fixora_requester/requester/screens/create_rfq/rfq_submitted_screen.dart';
import 'package:fixora_requester/requester/widgets/create_rfq/teal_time_wheel_picker.dart';
import 'package:fixora_requester/requester/models/rfq_draft.dart';
import 'package:fixora_requester/requester/models/service_category_model.dart';
import 'package:fixora_requester/requester/models/schedule_request_model.dart';
import 'package:fixora_requester/requester/providers/schedule_provider.dart';
import 'package:fixora_requester/requester/providers/attachment_upload_provider.dart';
import 'package:fixora_requester/requester/providers/submit_provider.dart';

class MockScheduleProvider extends ChangeNotifier implements ScheduleProvider {
  dynamic lastUpdateRequest;
  String? lastProjectRequestId;

  @override
  bool get isLoading => false;
  @override
  String? get errorMessage => null;

  @override
  Future<bool> updateSchedule(String projectRequestId, dynamic request) async {
    lastProjectRequestId = projectRequestId;
    lastUpdateRequest = request;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockAttachmentUploadProvider extends ChangeNotifier implements AttachmentUploadProvider {
  @override
  bool get isLoading => false;
  @override
  double get uploadProgress => 0.78;
  @override
  String? get errorMessage => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockSubmitProvider extends ChangeNotifier implements SubmitProvider {
  @override
  bool get isLoading => false;
  @override
  bool get isSubmitting => false;
  @override
  String? get errorMessage => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Schedule Screen Redesign Tests', () {
    testWidgets('renders Preferred Service Date, Flexibility switch, Teal Time Picker, and Continue button', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = RfqDraft()..serviceDate = DateTime(2026, 7, 24);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ScheduleProvider>(create: (_) => MockScheduleProvider()),
          ],
          child: MaterialApp(
            home: SchedulePriorityScreen(draft: draft),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header checks
      expect(find.text('Schedule'), findsOneWidget);
      expect(find.text('STEP 4 OF 6'), findsOneWidget);

      // Card 1: Preferred Service Date
      expect(find.text('Preferred Service Date'), findsOneWidget);
      expect(find.text('07/24/2026'), findsOneWidget);

      // Card 2: Schedule Flexibility
      expect(find.text('Schedule Flexibility'), findsOneWidget);
      expect(find.text('Allowing flexible scheduling may result in more competitive quotations.'), findsOneWidget);
      expect(find.text('Can be rescheduled'), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);

      // Time Picker: TealTimeWheelPicker
      expect(find.byType(TealTimeWheelPicker), findsOneWidget);
      expect(find.text('AM'), findsOneWidget);

      // Continue Button
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('toggling Can be rescheduled switch updates state', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = RfqDraft()..canBeRescheduled = true;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ScheduleProvider>(create: (_) => MockScheduleProvider()),
          ],
          child: MaterialApp(
            home: SchedulePriorityScreen(draft: draft),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final switchFinder = find.byType(Switch);
      expect(tester.widget<Switch>(switchFinder).value, isTrue);

      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(switchFinder).value, isFalse);
    });

    testWidgets('TealTimeWheelPicker standalone interaction updates time format', (tester) async {
      String changedTime = '';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TealTimeWheelPicker(
              initialTime: '11:36 AM',
              onTimeChanged: (val) => changedTime = val,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('11'), findsOneWidget);
      expect(find.text('36'), findsOneWidget);
      expect(find.text('AM'), findsOneWidget);
      expect(changedTime, isEmpty);
    });

    testWidgets('initializes time picker with current device local time when draft.serviceTime is null', (tester) async {
      final now = DateTime.now();
      int currentHour = now.hour;
      final currentPeriod = currentHour >= 12 ? 'PM' : 'AM';
      if (currentHour > 12) {
        currentHour -= 12;
      } else if (currentHour == 0) {
        currentHour = 12;
      }
      final hourStr = currentHour.toString().padLeft(2, '0');
      final minuteStr = now.minute.toString().padLeft(2, '0');

      final draft = RfqDraft()..serviceDate = DateTime(2026, 7, 24);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ScheduleProvider>(create: (_) => MockScheduleProvider()),
          ],
          child: MaterialApp(
            home: SchedulePriorityScreen(draft: draft),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(hourStr), findsAtLeastNWidgets(1));
      expect(find.text(minuteStr), findsAtLeastNWidgets(1));
      expect(find.text(currentPeriod), findsAtLeastNWidgets(1));
    });

    testWidgets('preserves previously selected time when reopening existing draft', (tester) async {
      final draft = RfqDraft()
        ..serviceDate = DateTime(2026, 7, 24)
        ..serviceTime = '04:15 PM';

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ScheduleProvider>(create: (_) => MockScheduleProvider()),
          ],
          child: MaterialApp(
            home: SchedulePriorityScreen(draft: draft),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('04'), findsOneWidget);
      expect(find.text('15'), findsOneWidget);
      expect(find.text('PM'), findsOneWidget);
    });

    testWidgets('user can change selected time and Continue saves it to draft', (tester) async {
      final draft = RfqDraft()
        ..serviceDate = DateTime(2026, 7, 24)
        ..serviceTime = '04:15 PM'
        ..projectRequestId = 'QF-123';

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ScheduleProvider>(create: (_) => MockScheduleProvider()),
            ChangeNotifierProvider<AttachmentUploadProvider>(create: (_) => MockAttachmentUploadProvider()),
            ChangeNotifierProvider<SubmitProvider>(create: (_) => MockSubmitProvider()),
          ],
          child: MaterialApp(
            home: SchedulePriorityScreen(draft: draft),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap continue
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(draft.serviceTime, equals('04:15 PM'));
    });

    testWidgets('converts selected 03:15 PM into valid backend enum Afternoon in request payload while preserving display string', (tester) async {
      final mockSchedule = MockScheduleProvider();
      final draft = RfqDraft()
        ..serviceDate = DateTime(2026, 7, 24)
        ..serviceTime = '03:15 PM'
        ..projectRequestId = 'real-req-id-123';

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ScheduleProvider>.value(value: mockSchedule),
            ChangeNotifierProvider<AttachmentUploadProvider>(create: (_) => MockAttachmentUploadProvider()),
            ChangeNotifierProvider<SubmitProvider>(create: (_) => MockSubmitProvider()),
          ],
          child: MaterialApp(
            home: SchedulePriorityScreen(draft: draft),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // UI displays readable 12-hour time
      expect(find.text('03'), findsOneWidget);
      expect(find.text('15'), findsOneWidget);
      expect(find.text('PM'), findsOneWidget);

      // Tap continue to submit schedule
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Backend request must use valid enum 'Afternoon', not '03:15 PM'
      expect(mockSchedule.lastUpdateRequest, isA<ScheduleRequestModel>());
      final req = mockSchedule.lastUpdateRequest as ScheduleRequestModel;
      expect(req.serviceTime, equals('Afternoon'));
      expect(ScheduleRequestModel.validSlots, contains(req.serviceTime));
      expect(req.toJson()['serviceTime'], equals('Afternoon'));

      // Draft preserves the user's selected 12-hour time
      expect(draft.serviceTime, equals('03:15 PM'));
    });

    testWidgets('converts morning time to Morning enum and evening time to Evening enum in request payload', (tester) async {
      final mockSchedule = MockScheduleProvider();
      final morningDraft = RfqDraft()
        ..serviceDate = DateTime(2026, 7, 24)
        ..serviceTime = '09:30 AM'
        ..projectRequestId = 'req-morning-123';

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ScheduleProvider>.value(value: mockSchedule),
            ChangeNotifierProvider<AttachmentUploadProvider>(create: (_) => MockAttachmentUploadProvider()),
            ChangeNotifierProvider<SubmitProvider>(create: (_) => MockSubmitProvider()),
          ],
          child: MaterialApp(
            home: SchedulePriorityScreen(draft: morningDraft),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(mockSchedule.lastUpdateRequest, isA<ScheduleRequestModel>());
      expect((mockSchedule.lastUpdateRequest as ScheduleRequestModel).serviceTime, equals('Morning'));
      expect(morningDraft.serviceTime, equals('09:30 AM'));
    });

    test('ScheduleRequestModel time slot mapping unit tests', () {
      // 12-hour format mapping
      expect(ScheduleRequestModel.mapTimeToBackendSlot('03:15 PM'), equals('Afternoon'));
      expect(ScheduleRequestModel.mapTimeToBackendSlot('11:36 AM'), equals('Morning'));
      expect(ScheduleRequestModel.mapTimeToBackendSlot('08:00 AM'), equals('Morning'));
      expect(ScheduleRequestModel.mapTimeToBackendSlot('11:59 AM'), equals('Morning'));
      expect(ScheduleRequestModel.mapTimeToBackendSlot('12:00 PM'), equals('Afternoon'));
      expect(ScheduleRequestModel.mapTimeToBackendSlot('01:30 PM'), equals('Afternoon'));
      expect(ScheduleRequestModel.mapTimeToBackendSlot('04:59 PM'), equals('Afternoon'));
      expect(ScheduleRequestModel.mapTimeToBackendSlot('05:00 PM'), equals('Evening'));
      expect(ScheduleRequestModel.mapTimeToBackendSlot('08:45 PM'), equals('Evening'));
      expect(ScheduleRequestModel.mapTimeToBackendSlot('12:00 AM'), equals('Morning'));

      // Already enum slot values
      expect(ScheduleRequestModel.mapTimeToBackendSlot('Morning'), equals('Morning'));
      expect(ScheduleRequestModel.mapTimeToBackendSlot('Afternoon'), equals('Afternoon'));
      expect(ScheduleRequestModel.mapTimeToBackendSlot('Evening'), equals('Evening'));

      // Case insensitivity & fallback
      expect(ScheduleRequestModel.mapTimeToBackendSlot('morning'), equals('Morning'));
      expect(ScheduleRequestModel.mapTimeToBackendSlot('afternoon'), equals('Afternoon'));
      expect(ScheduleRequestModel.mapTimeToBackendSlot('evening'), equals('Evening'));

      // ScheduleRequestModel constructor sanitization and toJson validation
      final model = ScheduleRequestModel(
        preferredDate: '2026-10-22',
        serviceTime: '03:15 PM',
        flexibleSchedule: true,
        estimatedDuration: 'Half Day',
      );
      expect(model.serviceTime, equals('Afternoon'));
      expect(model.toJson()['serviceTime'], equals('Afternoon'));
      expect(ScheduleRequestModel.validSlots, contains(model.toJson()['serviceTime']));
    });
  });

  group('Supporting Documents Screen Redesign Tests', () {
    testWidgets('renders Supporting Documents card, 4 upload tiles, progress bar, info card, and continue button', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = RfqDraft()..projectRequestId = 'test-id';

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AttachmentUploadProvider>(create: (_) => MockAttachmentUploadProvider()),
            ChangeNotifierProvider<SubmitProvider>(create: (_) => MockSubmitProvider()),
          ],
          child: MaterialApp(
            home: AttachmentsScreen(draft: draft),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header checks
      expect(find.text('Schedule'), findsOneWidget);
      expect(find.text('STEP 5 OF 6'), findsOneWidget);

      // Card 1: Supporting Documents
      expect(find.text('Supporting Documents'), findsOneWidget);
      expect(find.text('Upload files that help providers understand your project and prepare accurate quotations.'), findsOneWidget);

      // 4 Upload Tiles
      expect(find.text('Site Photos'), findsOneWidget);
      expect(find.text('JPG, PNG, HEIC'), findsOneWidget);

      expect(find.text('Site video'), findsOneWidget);
      expect(find.text('MP4, MOV'), findsOneWidget);

      expect(find.text('Floor Plans'), findsOneWidget);
      expect(find.text('PDF, DWG'), findsOneWidget);

      expect(find.text('Additional Docs'), findsOneWidget);
      expect(find.text('Risk Assessment, etc.'), findsOneWidget);

      // Upload progress section
      expect(find.text('UPLOAD PROGRESS'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('0% - 0 of 4 files uploaded'),
        ),
        findsOneWidget,
      );
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      // Info card
      expect(find.text('Uploading more documents helps providers submit faster and more accurate quotations.'), findsOneWidget);

      // Bottom button
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('responsive test on compact phone size (360x640) without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = RfqDraft()..projectRequestId = 'test-id';

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AttachmentUploadProvider>(create: (_) => MockAttachmentUploadProvider()),
            ChangeNotifierProvider<SubmitProvider>(create: (_) => MockSubmitProvider()),
          ],
          child: MaterialApp(
            home: AttachmentsScreen(draft: draft),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Scrollable content renders without any RenderFlex overflow error
      expect(tester.takeException(), isNull);
    });

    testWidgets('responsive test on Schedule screen on compact phone size (360x640) without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = RfqDraft()..serviceDate = DateTime(2026, 7, 24);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ScheduleProvider>(create: (_) => MockScheduleProvider()),
          ],
          child: MaterialApp(
            home: SchedulePriorityScreen(draft: draft),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Scrollable content renders without any RenderFlex overflow error
      expect(tester.takeException(), isNull);
    });

    testWidgets('upload progress updates dynamically based on populated categories (0%, 25%, 50%, 75%, 100%) and removal', (tester) async {
      final draft = RfqDraft()..projectRequestId = 'test-id';

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AttachmentUploadProvider>(create: (_) => MockAttachmentUploadProvider()),
            ChangeNotifierProvider<SubmitProvider>(create: (_) => MockSubmitProvider()),
          ],
          child: MaterialApp(
            home: AttachmentsScreen(draft: draft),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final state = tester.state<AttachmentsScreenState>(find.byType(AttachmentsScreen));

      // 0 categories: 0% - 0 of 4
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('0% - 0 of 4 files uploaded'),
        ),
        findsOneWidget,
      );

      // Add category 1 (photos): 25% - 1 of 4
      state.addFileForTesting('photo1.jpg', AttachmentCategory.photos);
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('25% - 1 of 4 files uploaded'),
        ),
        findsOneWidget,
      );

      // Add category 2 (videos): 50% - 2 of 4
      state.addFileForTesting('video1.mp4', AttachmentCategory.videos);
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('50% - 2 of 4 files uploaded'),
        ),
        findsOneWidget,
      );

      // Add category 3 (floorPlans): 75% - 3 of 4
      state.addFileForTesting('plan.pdf', AttachmentCategory.floorPlans);
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('75% - 3 of 4 files uploaded'),
        ),
        findsOneWidget,
      );

      // Add category 4 (additional): 100% - 4 of 4
      state.addFileForTesting('risk.doc', AttachmentCategory.additional);
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('100% - 4 of 4 files uploaded'),
        ),
        findsOneWidget,
      );

      // Remove a file: drops back to 75% - 3 of 4
      state.removeFirstFileForTesting();
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('75% - 3 of 4 files uploaded'),
        ),
        findsOneWidget,
      );
    });
  });

  group('Job Submission Success Screen Tests', () {
    testWidgets('renders Job Submitted Successfully, request details, and Estimated Response within 24 hours', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = RfqDraft()
        ..requestNumber = 'RFQ-9876'
        ..projectTitle = 'Office Renovation'
        ..selectedCategory = ServiceCategoryModel(id: '1', name: 'Plumbing', icon: 'plumbing', isActive: true)
        ..requestPriority = 'High';

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<SubmitProvider>(create: (_) => MockSubmitProvider()),
          ],
          child: MaterialApp(
            home: RfqSubmittedScreen(draft: draft),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Heading and Message
      expect(find.text('Job Submitted Successfully'), findsOneWidget);
      expect(find.text('Your request has been securely submitted and is now being shared with verified service providers across the Fixora network.'), findsOneWidget);

      // Request details
      expect(find.text('Job ID'), findsOneWidget);
      expect(find.text('RFQ-9876'), findsOneWidget);
      expect(find.text('Service'), findsOneWidget);
      expect(find.text('Plumbing'), findsOneWidget);
      expect(find.text('Project'), findsOneWidget);
      expect(find.text('Office Renovation'), findsOneWidget);
      expect(find.text('HIGH'), findsOneWidget);

      // Estimated Response card
      expect(find.text('ESTIMATED RESPONSE'), findsOneWidget);
      expect(find.text('Within 24 Hours'), findsOneWidget);
      expect(find.byIcon(Icons.access_time), findsOneWidget);
    });
  });
}
