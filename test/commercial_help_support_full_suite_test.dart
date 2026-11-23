import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:fixora_requester/requester/models/faq_model.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/providers/support_provider.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/account_security_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/support/call_support_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/support/chat_support_screen.dart';
import 'package:fixora_requester/requester/screens/profile/shared/faq/common_faqs_screen.dart';
import 'package:fixora_requester/requester/screens/profile/shared/faq/faq_details_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/support/help_support_screen.dart';
import 'package:fixora_requester/requester/screens/profile/shared/faq/search_results_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void initTestLocalization(String langCode) {
  final file = File('assets/translations/$langCode.json');
  final map = json.decode(file.readAsStringSync()) as Map<String, dynamic>;
  Localization.load(Locale(langCode), translations: Translations(map));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({'is_domestic': false});
    initTestLocalization('en');
  });

  Widget buildTestableWidget({
    required Widget child,
    SupportProvider? supportProvider,
  }) {
    final profProvider = ProfileProvider();
    profProvider.setDomestic(false);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ProfileProvider>.value(value: profProvider),
        ChangeNotifierProvider<SupportProvider>.value(
          value: supportProvider ?? SupportProvider(),
        ),
      ],
      child: MaterialApp(home: child),
    );
  }

  group('SearchResultsScreen Tests', () {
    testWidgets(
      'renders search query, count, article cards and suggested categories',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          buildTestableWidget(
            child: const SearchResultsScreen(initialQuery: 'invoice'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Search Results'), findsOneWidget);
        expect(find.text('invoice'), findsOneWidget);
        expect(find.textContaining('RESULTS FOUND'), findsOneWidget);
        expect(find.text('How to download invoices'), findsOneWidget);
        expect(find.text('Suggested Categories'), findsOneWidget);
        expect(find.text('Account'), findsOneWidget);
        expect(find.text('Payments'), findsOneWidget);
        expect(find.text('Services'), findsOneWidget);
      },
    );

    testWidgets('empty state displays when no results match', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestableWidget(
          child: const SearchResultsScreen(initialQuery: 'xyznonexistent123'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('0 RESULTS FOUND'), findsOneWidget);
      expect(find.text('No matching articles found'), findsOneWidget);
    });

    testWidgets('clearing search query restores full results', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestableWidget(
          child: const SearchResultsScreen(initialQuery: 'invoice'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.cancel), findsOneWidget);
      await tester.tap(find.byIcon(Icons.cancel));
      await tester.pumpAndSettle();

      expect(find.textContaining('RESULTS FOUND'), findsOneWidget);
    });
  });

  group('ChatSupportScreen Tests', () {
    testWidgets(
      'renders agent card with Sarah, message bubbles, and composer',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          buildTestableWidget(child: const ChatSupportScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Chat Support'), findsOneWidget);
        expect(find.text('Sarah'), findsOneWidget);
        expect(find.text('Customer Success Agent'), findsOneWidget);
        expect(find.textContaining("Hello! I'm Sarah"), findsOneWidget);
        expect(
          find.textContaining("Hi Sarah, I'm having some trouble"),
          findsOneWidget,
        );
        expect(find.text('Type your message...'), findsOneWidget);
        expect(find.byIcon(Icons.attach_file), findsOneWidget);
        expect(find.byIcon(Icons.arrow_forward), findsWidgets);
      },
    );

    testWidgets('user can send a new message in chat', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestableWidget(child: const ChatSupportScreen()),
      );
      await tester.pumpAndSettle();

      final input = find.widgetWithText(TextField, 'Type your message...');
      await tester.enterText(input, 'Can you verify my invoice status?');
      await tester.tap(find.byIcon(Icons.arrow_forward).last);
      await tester.pumpAndSettle();

      expect(find.text('Can you verify my invoice status?'), findsOneWidget);
    });
  });

  group('CallSupportScreen Tests', () {
    testWidgets('renders Direct Support Line and Emergency Contact cards', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestableWidget(child: const CallSupportScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Call Support'), findsOneWidget);
      expect(find.text('DIRECT SUPPORT LINE'), findsOneWidget);
      expect(find.text('+44 20 1234 5678'), findsOneWidget);
      expect(find.text('Mon - Fri, 9am - 6pm'), findsOneWidget);
      expect(find.text('Call Now'), findsOneWidget);
      expect(find.text('Emergency Contact'), findsOneWidget);
      expect(find.text('+44 20 9876 5432'), findsOneWidget);
      expect(find.text('Available 24/7'), findsOneWidget);
      expect(find.text('Go to Email Support'), findsOneWidget);
    });
  });

  group('CommonFaqsScreen Tests', () {
    testWidgets('renders search, filter tabs, and FAQ list', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestableWidget(child: const CommonFaqsScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Common FAQs'), findsOneWidget);
      expect(find.text('Search for answers...'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Account'), findsOneWidget);
      expect(find.text('Payments'), findsOneWidget);
      expect(find.text('Service Management'), findsOneWidget);
      expect(find.text('Still need help?'), findsOneWidget);
      expect(find.text('Talk to a support agent'), findsOneWidget);
    });

    testWidgets('selecting Payments tab filters only payment FAQs', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestableWidget(child: const CommonFaqsScreen()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Payments'));
      await tester.pumpAndSettle();

      expect(find.text('Where can I see my invoices?'), findsOneWidget);
      expect(find.text('How to download invoices'), findsOneWidget);
      expect(find.text('Verification process status?'), findsNothing);
    });
  });

  group('FaqDetailsScreen Tests', () {
    testWidgets(
      'displays article question, numbered steps, feedback, and related articles',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        const testFaq = FaqItemModel(
          id: 'faq_update_profile',
          question: 'How to update my profile?',
          answer: 'Updating your personal information is simple.',
          category: 'Account & Security',
          icon: Icons.person_outline,
          iconBgColor: Color(0xFFCCFBF1),
          iconColor: Color(0xFF0F766E),
          steps: [
            'Navigate to the Profile tab in the bottom navigation bar.',
            'Tap on the Edit Profile button located near your avatar.',
            'Modify your name, phone number, or address as needed.',
            'Press the Save Changes button at the bottom to confirm.',
          ],
        );

        await tester.pumpWidget(
          buildTestableWidget(child: const FaqDetailsScreen(faq: testFaq)),
        );
        await tester.pumpAndSettle();

        expect(find.text('FAQ Details'), findsOneWidget);
        expect(find.text('How to update my profile?'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('4'), findsOneWidget);
        expect(find.text('Was this helpful?'), findsOneWidget);
        expect(find.text('Yes'), findsOneWidget);
        expect(find.text('No'), findsOneWidget);
        expect(find.text('Contact Support'), findsOneWidget);
        expect(find.text('Average response time: 5 minutes'), findsOneWidget);

        // Tap Yes feedback
        await tester.tap(find.text('Yes'));
        await tester.pumpAndSettle();
        expect(find.text('Thank you for your feedback!'), findsOneWidget);
      },
    );
  });

  group('AccountSecurityScreen Tests', () {
    testWidgets('renders account articles and toggles expansion', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestableWidget(child: const AccountSecurityScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Account & Security'), findsOneWidget);
      expect(find.text('How to update my profile?'), findsOneWidget);
      expect(find.text('Resetting your password'), findsOneWidget);
      expect(find.text('Two-factor authentication'), findsOneWidget);
      expect(find.text('Account verification process'), findsOneWidget);
      expect(find.text("Can't find what you're looking for?"), findsOneWidget);
      expect(find.text('Contact Support'), findsOneWidget);

      // Tap on 'Resetting your password' to expand
      await tester.tap(find.text('Resetting your password'));
      await tester.pumpAndSettle();

      expect(find.text('Read full guide'), findsOneWidget);
    });
  });

  group('End-to-End Navigation Integration Tests', () {
    testWidgets(
      'HelpSupportScreen navigates to ChatSupportScreen, CallSupportScreen, and CommonFaqsScreen',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          buildTestableWidget(child: const HelpSupportScreen()),
        );
        await tester.pumpAndSettle();

        // 1. Chat Contact Navigation
        await tester.tap(find.text('Chat'));
        await tester.pumpAndSettle();
        expect(find.text('Chat Support'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
        await tester.pumpAndSettle();

        // 2. Call Contact Navigation
        await tester.tap(find.text('Call'));
        await tester.pumpAndSettle();
        expect(find.text('Call Support'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
        await tester.pumpAndSettle();

        // 3. View All FAQs Navigation
        await tester.tap(find.text('View all'));
        await tester.pumpAndSettle();
        expect(find.text('Common FAQs'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
        await tester.pumpAndSettle();

        // 4. Account & Security Category Navigation
        await tester.ensureVisible(find.text('Account & Security').first);
        await tester.tap(find.text('Account & Security').first);
        await tester.pumpAndSettle();
        expect(find.text('Account & Security'), findsOneWidget);
      },
    );
  });
}
