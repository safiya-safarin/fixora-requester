import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:fixora_requester/requester/models/faq_model.dart';
import 'package:fixora_requester/requester/models/support_ticket_model.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/providers/support_provider.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/support/help_support_screen.dart';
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
    SupportProvider? supportProvider,
    ProfileProvider? profileProvider,
  }) {
    final profProvider = profileProvider ?? ProfileProvider();
    profProvider.setDomestic(false);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ProfileProvider>.value(value: profProvider),
        ChangeNotifierProvider<SupportProvider>.value(
          value: supportProvider ?? SupportProvider(),
        ),
      ],
      child: const MaterialApp(home: HelpSupportScreen()),
    );
  }

  group('SupportProvider Unit & Model Tests', () {
    test('FaqItemModel parses and serializes cleanly', () {
      const faq = FaqItemModel(
        id: 'faq_test',
        question: 'Test Question?',
        answer: 'Test Answer.',
        category: 'Account & Security',
        icon: Icons.help,
        iconBgColor: Colors.blue,
        iconColor: Colors.white,
      );

      final json = faq.toJson();
      expect(json['id'], 'faq_test');
      expect(json['question'], 'Test Question?');
      expect(json['answer'], 'Test Answer.');
      expect(json['category'], 'Account & Security');

      final fromJson = FaqItemModel.fromJson(json);
      expect(fromJson.id, 'faq_test');
      expect(fromJson.question, 'Test Question?');
    });

    test('SupportTicketRequest serialization', () {
      const request = SupportTicketRequest(
        subject: 'Billing Issue',
        category: 'Payments & Billing',
        description: 'Discrepancy in Invoice #42',
      );

      final json = request.toJson();
      expect(json['subject'], 'Billing Issue');
      expect(json['category'], 'Payments & Billing');
      expect(json['description'], 'Discrepancy in Invoice #42');
    });

    test('SupportProvider search and category filtering works', () {
      final provider = SupportProvider();
      expect(provider.allFaqs.length, greaterThanOrEqualTo(4));

      // Initial state has all FAQs
      expect(provider.filteredFaqs.length, provider.allFaqs.length);

      // Search query filtering
      provider.setSearchQuery('invoices');
      expect(
        provider.filteredFaqs.any((f) => f.question.contains('invoices')),
        isTrue,
      );

      // Category filtering
      provider.setSearchQuery('');
      provider.selectCategory('Payments & Billing');
      for (final f in provider.filteredFaqs) {
        expect(f.category, 'Payments & Billing');
      }

      // Clear filters
      provider.clearFilters();
      expect(provider.filteredFaqs.length, provider.allFaqs.length);
      expect(provider.searchQuery, isEmpty);
      expect(provider.selectedCategory, isNull);
    });

    test(
      'SupportProvider ticket validation enforces required fields',
      () async {
        final provider = SupportProvider();

        // Empty subject
        final res1 = await provider.submitSupportTicket(
          const SupportTicketRequest(
            subject: '',
            category: 'Payments & Billing',
            description: 'Description',
          ),
        );
        expect(res1, isFalse);
        expect(provider.ticketError, isNotNull);

        // Empty category
        final res2 = await provider.submitSupportTicket(
          const SupportTicketRequest(
            subject: 'Subject',
            category: '',
            description: 'Description',
          ),
        );
        expect(res2, isFalse);
        expect(provider.ticketError, isNotNull);

        // Empty description
        final res3 = await provider.submitSupportTicket(
          const SupportTicketRequest(
            subject: 'Subject',
            category: 'Payments & Billing',
            description: '',
          ),
        );
        expect(res3, isFalse);
        expect(provider.ticketError, isNotNull);
      },
    );
  });

  group('Help & Support Screen Widget Tests', () {
    testWidgets('Header displays title, back button, and user avatar', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      expect(find.text('Help & Support'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios_new), findsOneWidget);
      expect(find.byType(TextField), findsWidgets); // Search and form inputs
      expect(find.text('Search help articles...'), findsOneWidget);
    });

    testWidgets('Quick contact cards (Email, Chat, Call) are rendered', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Chat'), findsOneWidget);
      expect(find.text('Call'), findsOneWidget);
      expect(find.byIcon(Icons.mail_outline), findsOneWidget);
      expect(find.byIcon(Icons.chat_bubble_outline), findsOneWidget);
      expect(find.byIcon(Icons.phone_outlined), findsOneWidget);
    });

    testWidgets(
      'Common FAQs section renders and dynamically filters with search',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildTestableWidget());
        await tester.pumpAndSettle();

        expect(find.text('Common FAQs'), findsOneWidget);
        expect(find.text('View all'), findsOneWidget);
        expect(find.text('How do I update my company info?'), findsOneWidget);
        expect(find.text('Where can I see my invoices?'), findsOneWidget);
        expect(find.text('Verification process status?'), findsOneWidget);
        expect(find.text('App notification settings?'), findsOneWidget);

        // Search dynamically filters FAQs
        final searchField = find.widgetWithText(
          TextField,
          'Search help articles...',
        );
        await tester.enterText(searchField, 'invoices');
        await tester.pumpAndSettle();

        expect(find.text('Where can I see my invoices?'), findsOneWidget);
        expect(find.text('Verification process status?'), findsNothing);
      },
    );

    testWidgets('Tapping FAQ toggles question expansion', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      // Tap on second FAQ: 'Where can I see my invoices?'
      await tester.tap(find.text('Where can I see my invoices?'));
      await tester.pumpAndSettle();

      // Expanded answer preview is shown
      expect(
        find.textContaining(
          'You can access all past, paid, and pending invoices',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'Categories section displays Account & Security, Payments & Billing, Service Management',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildTestableWidget());
        await tester.pumpAndSettle();

        expect(find.text('CATEGORIES'), findsOneWidget);
        expect(find.text('Account & Security'), findsOneWidget);
        expect(find.text('Payments & Billing'), findsOneWidget);
        expect(find.text('Service Management'), findsOneWidget);
      },
    );

    testWidgets(
      'Still need help card displays heading and Create a Ticket button',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildTestableWidget());
        await tester.pumpAndSettle();

        expect(find.text('Still need help?'), findsOneWidget);
        expect(
          find.text(
            'Our support team is available 24/7 to assist you with any inquiries.',
          ),
          findsOneWidget,
        );
        expect(find.text('Create a Ticket'), findsOneWidget);
      },
    );

    testWidgets('Create support ticket form validates required fields', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      expect(find.text('Subject'), findsOneWidget);
      expect(find.text('Select Issue Category'), findsOneWidget);
      expect(find.text('Describe Your Issue'), findsOneWidget);
      expect(find.text('Submit Request'), findsOneWidget);

      // Tap submit with empty form
      await tester.ensureVisible(find.text('Submit Request'));
      await tester.tap(find.text('Submit Request'));
      await tester.pumpAndSettle();

      // Validations triggered
      expect(find.text('Subject is required'), findsOneWidget);
      expect(find.text('Please select an issue category'), findsOneWidget);
      expect(find.text('Description is required'), findsOneWidget);
    });
  });
}
