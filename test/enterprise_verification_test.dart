import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:fixora_requester/requester/models/enterprise_verification_model.dart';
import 'package:fixora_requester/requester/models/shared/profile_model.dart';
import 'package:fixora_requester/requester/providers/enterprise_verification_provider.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/shared/providers/auth_provider.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/profile/profile_account_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/verification/enterprise_verification_intro_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/verification/enterprise_upload_documents_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/verification/enterprise_verification_status_screen.dart';
import 'package:fixora_requester/requester/providers/support_provider.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/support/help_support_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockNotificationProvider extends ChangeNotifier implements NotificationProvider {
  @override
  int get unreadCount => 0;

  @override
  Future<void> fetchNotifications({int page = 1, int limit = 20}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void initTestLocalization(String langCode) {
  try {
    final file = File('assets/translations/$langCode.json');
    if (file.existsSync()) {
      final map = json.decode(file.readAsStringSync()) as Map<String, dynamic>;
      Localization.load(Locale(langCode), translations: Translations(map));
    }
  } catch (_) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({'is_domestic': false});
    initTestLocalization('en');
  });

  group('EnterpriseVerificationModel Unit Tests', () {
    test('VerificationDocument serialization and copyWith works properly', () {
      const doc = VerificationDocument(
        id: 'doc_1',
        type: 'business_registration',
        title: 'Business Registration',
        fileName: 'certificate.pdf',
        isUploaded: true,
      );

      final json = doc.toJson();
      expect(json['id'], 'doc_1');
      expect(json['type'], 'business_registration');
      expect(json['fileName'], 'certificate.pdf');
      expect(json['isUploaded'], true);

      final fromJson = VerificationDocument.fromJson(json);
      expect(fromJson.id, 'doc_1');
      expect(fromJson.fileName, 'certificate.pdf');
      expect(fromJson.isUploaded, true);

      final updated = doc.copyWith(fileName: 'new_cert.pdf');
      expect(updated.fileName, 'new_cert.pdf');
      expect(updated.type, 'business_registration');
    });

    test('EnterpriseVerificationModel canSubmit check', () {
      final doc1 = const VerificationDocument(
        id: '1',
        type: 'business_registration',
        title: 'Business Registration',
        fileName: 'a.pdf',
        isUploaded: true,
      );
      final doc2 = const VerificationDocument(
        id: '2',
        type: 'tax_id',
        title: 'Tax ID',
        fileName: 'b.pdf',
        isUploaded: true,
      );
      final doc3 = const VerificationDocument(
        id: '3',
        type: 'proof_of_address',
        title: 'Address Proof',
        fileName: 'c.pdf',
        isUploaded: false,
      );

      final modelIncomplete = EnterpriseVerificationModel(
        documents: [doc1, doc2, doc3],
      );
      expect(modelIncomplete.allRequiredUploaded, isFalse);

      final modelComplete = EnterpriseVerificationModel(
        documents: [doc1, doc2, doc3.copyWith(isUploaded: true)],
      );
      expect(modelComplete.allRequiredUploaded, isTrue);
    });
  });

  group('EnterpriseVerificationProvider Tests', () {
    test('Managing documents, validation and submission lifecycle', () async {
      final provider = EnterpriseVerificationProvider();

      expect(provider.status, VerificationStatus.notStarted);
      expect(provider.documents.length, 3);
      expect(provider.canSubmit, isFalse);

      expect(provider.getDocument('business_registration'), isNotNull);
      expect(provider.getDocument('tax_id'), isNotNull);
      expect(provider.getDocument('proof_of_address'), isNotNull);

      provider.setDocumentFile(
        'business_registration',
        'vat_certificate.pdf',
        fileSize: 1024,
      );
      expect(provider.getDocument('business_registration')?.fileName, 'vat_certificate.pdf');
      expect(provider.getDocument('business_registration')?.isUploaded, isTrue);
      expect(provider.canSubmit, isFalse);

      provider.setDocumentFile('tax_id', 'tax_doc.jpg', fileSize: 2048);
      expect(provider.canSubmit, isFalse);

      provider.setDocumentFile('proof_of_address', 'bill.png', fileSize: 4096);
      expect(provider.canSubmit, isTrue);

      final success = await provider.submitVerification();
      expect(success, isTrue);
      expect(provider.status, VerificationStatus.inProgress);

      provider.removeDocumentFile('tax_id');
      expect(provider.getDocument('tax_id')?.fileName, '');
      expect(provider.getDocument('tax_id')?.isUploaded, isFalse);
      expect(provider.canSubmit, isFalse);
    });
  });

  group('Enterprise Verification UI Screens Tests', () {
    testWidgets(
      'Screen 1 – Intro Screen renders and navigates to Upload Docs',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(450, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final verificationProvider = EnterpriseVerificationProvider();

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<EnterpriseVerificationProvider>.value(
                value: verificationProvider,
              ),
            ],
            child: const MaterialApp(home: EnterpriseVerificationIntroScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Enterprise Verification'), findsOneWidget);
        expect(find.text('Verify your Business'), findsOneWidget);
        expect(find.text('Benefits of Verification'), findsOneWidget);
        expect(find.text('Priority Support'), findsOneWidget);
        expect(find.text('Extended Credit Limits'), findsOneWidget);
        expect(find.text('Verified Badge'), findsOneWidget);
        expect(find.text('Start Verification'), findsOneWidget);
        expect(find.text('Need help?'), findsOneWidget);

        await tester.tap(find.text('Start Verification'));
        await tester.pumpAndSettle();
        expect(find.byType(EnterpriseUploadDocumentsScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Screen 1 – Need help? card navigates to Commercial HelpSupportScreen and back',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(450, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final verificationProvider = EnterpriseVerificationProvider();
        final profileProvider = ProfileProvider();
        profileProvider.setDomestic(false);
        final supportProvider = SupportProvider();

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<EnterpriseVerificationProvider>.value(
                value: verificationProvider,
              ),
              ChangeNotifierProvider<ProfileProvider>.value(
                value: profileProvider,
              ),
              ChangeNotifierProvider<SupportProvider>.value(
                value: supportProvider,
              ),
              ChangeNotifierProvider<NotificationProvider>.value(
                value: MockNotificationProvider(),
              ),
            ],
            child: const MaterialApp(home: EnterpriseVerificationIntroScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Verify "Need help?" card is rendered
        final needHelpFinder = find.text('Need help?');
        expect(needHelpFinder, findsOneWidget);

        // 2. Tap "Need help?" card
        await tester.tap(needHelpFinder);
        await tester.pumpAndSettle();

        // 3. Verify navigated to Commercial HelpSupportScreen
        expect(find.byType(HelpSupportScreen), findsOneWidget);
        expect(find.byType(EnterpriseVerificationIntroScreen), findsNothing);

        // 4. Verify back navigation returns to EnterpriseVerificationIntroScreen
        final backButton = find.byTooltip('Back');
        if (backButton.evaluate().isNotEmpty) {
          await tester.tap(backButton);
        } else {
          final navigator = tester.state<NavigatorState>(find.byType(Navigator));
          navigator.pop();
        }
        await tester.pumpAndSettle();

        expect(find.byType(EnterpriseVerificationIntroScreen), findsOneWidget);
        expect(find.byType(HelpSupportScreen), findsNothing);
      },
    );

    testWidgets('Screen 2 – Upload Documents validates and submits', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(450, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final verificationProvider = EnterpriseVerificationProvider();
      final profileProvider = ProfileProvider();
      profileProvider.setProfileForTesting(
        ProfileModel(
          companyName: 'VERSAL AXIS Ltd.',
          notificationPreferences: NotificationPreferences(),
        ),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<EnterpriseVerificationProvider>.value(
              value: verificationProvider,
            ),
            ChangeNotifierProvider<ProfileProvider>.value(
              value: profileProvider,
            ),
          ],
          child: const MaterialApp(home: EnterpriseUploadDocumentsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Upload Documents'), findsOneWidget);
      expect(find.text('Step 2: Business Docs'), findsOneWidget);
      expect(find.text('Business Registration'), findsOneWidget);
      expect(find.text('Tax ID Document'), findsOneWidget);
      expect(find.text('Proof of Address'), findsOneWidget);
      expect(find.text('Submit for Verification'), findsOneWidget);

      expect(verificationProvider.canSubmit, isFalse);

      verificationProvider.setDocumentFile(
        'business_registration',
        'certificate_v1.pdf',
      );
      verificationProvider.setDocumentFile('tax_id', 'tax_id_2023.jpg');
      verificationProvider.setDocumentFile(
        'proof_of_address',
        'utility_bill.jpeg',
      );
      await tester.pumpAndSettle();

      expect(find.text('certificate_v1.pdf'), findsOneWidget);
      expect(find.text('tax_id_2023.jpg'), findsOneWidget);
      expect(find.text('utility_bill.jpeg'), findsOneWidget);
      expect(verificationProvider.canSubmit, isTrue);

      await tester.tap(find.text('Submit for Verification'));
      await tester.pumpAndSettle();

      expect(find.byType(EnterpriseVerificationStatusScreen), findsOneWidget);
    });

    testWidgets('Screen 3 – Verification Status renders correctly', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(450, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final verificationProvider = EnterpriseVerificationProvider();
      verificationProvider.setDocumentFile(
        'business_registration',
        'certificate_v1.pdf',
      );
      verificationProvider.setDocumentFile('tax_id', 'tax_id_2023.jpg');
      verificationProvider.setDocumentFile(
        'proof_of_address',
        'utility_bill.jpeg',
      );
      verificationProvider.setStatus(VerificationStatus.inProgress);

      final profileProvider = ProfileProvider();
      profileProvider.setProfileForTesting(
        ProfileModel(
          companyName: 'VERSAL AXIS Ltd.',
          notificationPreferences: NotificationPreferences(),
        ),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<EnterpriseVerificationProvider>.value(
              value: verificationProvider,
            ),
            ChangeNotifierProvider<ProfileProvider>.value(
              value: profileProvider,
            ),
          ],
          child: const MaterialApp(home: EnterpriseVerificationStatusScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Enterprise Verification'), findsOneWidget);
      expect(find.text('Verification in Progress'), findsOneWidget);
      expect(find.text('Submitted Documents'), findsOneWidget);
      expect(find.text('certificate_v1.pdf'), findsOneWidget);
      expect(find.text('tax_id_2023.jpg'), findsOneWidget);
      expect(find.text('utility_bill.jpeg'), findsOneWidget);
      expect(find.text('Return to Dashboard'), findsOneWidget);
      expect(find.text('Contact Support'), findsOneWidget);
      expect(find.text("What's next?"), findsOneWidget);
    });

    testWidgets(
      'Dashboard Enterprise Verification tile opens intro/status correctly',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(450, 1600));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final verificationProvider = EnterpriseVerificationProvider();
        final profileProvider = ProfileProvider();
        profileProvider.setProfileForTesting(
          ProfileModel(
            companyName: 'VERSAL AXIS Ltd.',
            notificationPreferences: NotificationPreferences(),
          ),
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<EnterpriseVerificationProvider>.value(
                value: verificationProvider,
              ),
              ChangeNotifierProvider<ProfileProvider>.value(
                value: profileProvider,
              ),
              ChangeNotifierProvider<NotificationProvider>(
                create: (_) => MockNotificationProvider(),
              ),
              ChangeNotifierProvider<AuthProvider>(
                create: (_) => MockAuthProvider(),
              ),
            ],
            child: const MaterialApp(home: AccountScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Enterprise Verification'), findsOneWidget);
        await tester.tap(find.text('Enterprise Verification'));
        await tester.pumpAndSettle();

        expect(find.byType(EnterpriseVerificationIntroScreen), findsOneWidget);
      },
    );
  });
}
