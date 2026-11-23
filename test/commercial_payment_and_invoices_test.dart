import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:fixora_requester/requester/models/commercial_payment_method_model.dart';
import 'package:fixora_requester/requester/models/commercial_invoice_model.dart';
import 'package:fixora_requester/requester/models/profile_model.dart';
import 'package:fixora_requester/requester/providers/commercial_payment_provider.dart';
import 'package:fixora_requester/requester/providers/commercial_invoice_provider.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/providers/enterprise_verification_provider.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/shared/providers/auth_provider.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/payments/commercial_payment_methods_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/payments/commercial_add_payment_method_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/invoices/commercial_invoices_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/invoices/commercial_invoice_details_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/profile/profile_account_screen.dart';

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

Widget _buildTestApp({
  required Widget child,
  CommercialPaymentProvider? paymentProvider,
  CommercialInvoiceProvider? invoiceProvider,
  ProfileProvider? profileProvider,
  EnterpriseVerificationProvider? verificationProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CommercialPaymentProvider>(
        create: (_) => paymentProvider ?? CommercialPaymentProvider(),
      ),
      ChangeNotifierProvider<CommercialInvoiceProvider>(
        create: (_) => invoiceProvider ?? CommercialInvoiceProvider(),
      ),
      ChangeNotifierProvider<ProfileProvider>(
        create: (_) => profileProvider ?? ProfileProvider(),
      ),
      ChangeNotifierProvider<EnterpriseVerificationProvider>(
        create: (_) => verificationProvider ?? EnterpriseVerificationProvider(),
      ),
      ChangeNotifierProvider<NotificationProvider>(
        create: (_) => MockNotificationProvider(),
      ),
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => MockAuthProvider(),
      ),
    ],
    child: MaterialApp(
      home: child,
    ),
  );
}

void initTestLocalization(String langCode) {
  try {
    final file = File('assets/translations/$langCode.json');
    if (file.existsSync()) {
      final map = json.decode(file.readAsStringSync()) as Map<String, dynamic>;
      final stringMap = map.map((k, v) => MapEntry(k, v.toString()));
      Localization.load(Locale(langCode), translations: Translations(stringMap));
    }
  } catch (_) {}
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    initTestLocalization('en');
  });

  group('Commercial Payment Method Model & Provider Tests', () {
    test('CommercialPaymentMethodModel serialization and properties', () {
      final card = CommercialPaymentMethodModel(
        id: 'cpm_test',
        brand: 'Visa',
        last4: '4242',
        expiryMonth: '12',
        expiryYear: '26',
        cardholderName: 'Test Corp',
        isDefault: true,
      );

      expect(card.displayName, 'Visa **** 4242');
      expect(card.expiry, '12/26');
      expect(card.maskedNumber, '**** 4242');
      expect(card.isDefault, true);

      final json = card.toJson();
      final fromJson = CommercialPaymentMethodModel.fromJson(json);
      expect(fromJson.brand, 'Visa');
      expect(fromJson.last4, '4242');
      expect(fromJson.isDefault, true);
    });

    test('CommercialPaymentProvider loads seed cards when storage is empty', () async {
      final provider = CommercialPaymentProvider();
      await provider.loadPaymentMethods();

      expect(provider.paymentMethods.length, 3);
      expect(provider.paymentMethods[0].brand, 'Visa');
      expect(provider.paymentMethods[0].last4, '4242');
      expect(provider.paymentMethods[0].isDefault, true);
      expect(provider.paymentMethods[1].brand, 'Mastercard');
      expect(provider.paymentMethods[2].brand, 'Amex');
    });

    test('CommercialPaymentProvider add, set default, and delete card', () async {
      final provider = CommercialPaymentProvider();
      await provider.loadPaymentMethods();

      final initialCount = provider.paymentMethods.length;

      // Add a new card
      final addRes = await provider.addPaymentMethod(
        cardholderName: 'Jane Smith',
        cardNumber: '4111 2222 3333 4444',
        expiry: '10/28',
        cvv: '123',
        isDefault: true,
      );

      expect(addRes.success, true);
      expect(provider.paymentMethods.length, initialCount + 1);
      expect(provider.paymentMethods.first.last4, '4444');
      expect(provider.paymentMethods.first.isDefault, true);
      expect(provider.paymentMethods[1].isDefault, false);

      // Set second card as default
      final secondCardId = provider.paymentMethods[1].id;
      final defRes = await provider.setDefaultPaymentMethod(secondCardId);
      expect(defRes.success, true);
      expect(provider.paymentMethods[1].isDefault, true);
      expect(provider.paymentMethods[0].isDefault, false);

      // Delete the added card
      final addedCardId = provider.paymentMethods.first.id;
      final delRes = await provider.deletePaymentMethod(addedCardId);
      expect(delRes.success, true);
      expect(provider.paymentMethods.length, initialCount);
    });
  });

  group('Commercial Invoice Model & Provider Tests', () {
    test('CommercialInvoiceModel serialization and properties', () {
      final invoice = CommercialInvoiceModel(
        id: 'inv_test',
        invoiceNumber: '#INV-2026-042',
        status: CommercialInvoiceStatus.overdue,
        amount: 1250.00,
        currency: '£',
        dueDate: '10 May 2026',
        billedToCompany: 'Acme Dynamics Ltd.',
        items: [
          CommercialInvoiceItemModel(
            title: 'Maintenance',
            quantityDescription: 'Qty: 1',
            amount: 1250.00,
          ),
        ],
        subtotal: 1250.00,
      );

      expect(invoice.isOverdue, true);
      expect(invoice.formattedAmount, '£1250.00');
      expect(invoice.items.length, 1);

      final json = invoice.toJson();
      final fromJson = CommercialInvoiceModel.fromJson(json);
      expect(fromJson.invoiceNumber, '#INV-2026-042');
      expect(fromJson.status, CommercialInvoiceStatus.overdue);
    });

    test('CommercialInvoiceProvider loads seed invoices and filters by query', () async {
      final provider = CommercialInvoiceProvider();
      await provider.fetchInvoices();

      expect(provider.invoices.length, 5);

      // Search for 042
      provider.setSearchQuery('042');
      expect(provider.filteredInvoices.length, 1);
      expect(provider.filteredInvoices.first.invoiceNumber, '#INV-2026-042');

      // Clear search
      provider.setSearchQuery('');
      expect(provider.filteredInvoices.length, 5);
    });

    test('CommercialInvoiceProvider payInvoice transitions status to paid', () async {
      final provider = CommercialInvoiceProvider();
      await provider.fetchInvoices();

      final overdueInvoice = provider.invoices.firstWhere((inv) => inv.isOverdue);
      final res = await provider.payInvoice(overdueInvoice.id);

      expect(res.success, true);
      final updated = provider.invoices.firstWhere((inv) => inv.id == overdueInvoice.id);
      expect(updated.isPaid, true);
      expect(updated.paidDate, isNotNull);
    });
  });

  group('Payment Methods Screens Widget Tests', () {
    testWidgets('CommercialPaymentMethodsScreen renders curved header, saved cards, and security card',
        (tester) async {
      final paymentProvider = CommercialPaymentProvider();
      await paymentProvider.loadPaymentMethods();

      await tester.pumpWidget(
        _buildTestApp(
          child: const CommercialPaymentMethodsScreen(),
          paymentProvider: paymentProvider,
        ),
      );
      await tester.pumpAndSettle();

      // Header
      expect(find.text('Payment Methods'), findsOneWidget);

      // Saved cards
      expect(find.text('Saved Cards'), findsOneWidget);
      expect(find.text('Security Info'), findsOneWidget);
      expect(find.text('Visa **** 4242'), findsOneWidget);
      expect(find.text('DEFAULT'), findsOneWidget);
      expect(find.text('Mastercard **** 8890'), findsOneWidget);
      expect(find.text('Amex **** 1004'), findsOneWidget);

      // Security Info Card
      expect(find.text('Payment Security'), findsOneWidget);
      expect(find.text('All your card information is encrypted and stored securely.'), findsOneWidget);

      // Bottom Button
      expect(find.text('Add Payment Method'), findsOneWidget);
    });

    testWidgets('CommercialAddPaymentMethodScreen renders preview, form fields, and updates dynamically',
        (tester) async {
      final paymentProvider = CommercialPaymentProvider();
      await paymentProvider.loadPaymentMethods();

      await tester.pumpWidget(
        _buildTestApp(
          child: const CommercialAddPaymentMethodScreen(),
          paymentProvider: paymentProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Add Payment Method'), findsOneWidget);
      expect(find.text('Card Details'), findsOneWidget);
      expect(find.text('CARDHOLDER NAME'), findsOneWidget);
      expect(find.text('CARD NUMBER'), findsNWidgets(2));
      expect(find.text('EXPIRY DATE'), findsOneWidget);
      expect(find.text('CVV'), findsOneWidget);
      expect(find.text('Set as Default'), findsOneWidget);
      expect(find.text('Secure 256-bit SSL encrypted connection'), findsOneWidget);
      expect(find.text('Add Card'), findsOneWidget);

      // Enter cardholder name and verify preview updates
      await tester.enterText(find.byType(TextFormField).at(0), 'John Doe');
      await tester.pump();
      expect(find.text('JOHN DOE'), findsOneWidget);
    });
  });

  group('Invoices Screens Widget Tests', () {
    testWidgets('CommercialInvoicesScreen renders search field and invoice list',
        (tester) async {
      final invoiceProvider = CommercialInvoiceProvider();
      await invoiceProvider.fetchInvoices();

      await tester.pumpWidget(
        _buildTestApp(
          child: const CommercialInvoicesScreen(),
          invoiceProvider: invoiceProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Invoices'), findsOneWidget);
      expect(find.text('Search Invoice ID...'), findsOneWidget);
      expect(find.text('#INV-2026-042'), findsOneWidget);
      expect(find.text('Overdue'), findsOneWidget);
      expect(find.text('Pay Now'), findsOneWidget);

      expect(find.text('#INV-2026-039'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('View Details'), findsOneWidget);

      expect(find.text('#INV-2026-031'), findsOneWidget);
      expect(find.text('Paid'), findsAtLeast(1));
    });

    testWidgets('CommercialInvoiceDetailsScreen displays full invoice breakdown and actions',
        (tester) async {
      final invoice = CommercialInvoiceModel(
        id: 'inv_01',
        invoiceNumber: '#INV-2026-001',
        status: CommercialInvoiceStatus.paid,
        amount: 2450.00,
        currency: '£',
        paidDate: '14 May 2026',
        issueDate: '12 May 2026',
        transactionId: 'TXN-8829-XQ',
        billedToCompany: 'Acme Dynamics Ltd.',
        billedToAddress:
            '742 Evergreen Terrace, Springfield, OR 97403, United States',
        items: [
          CommercialInvoiceItemModel(
            title: 'Strategic Brand Identity',
            quantityDescription: 'Qty: 1 × £1,500.00',
            amount: 1500.00,
          ),
          CommercialInvoiceItemModel(
            title: 'UI/UX Design - Mobile App',
            quantityDescription: 'Qty: 20h × £40.00',
            amount: 800.00,
          ),
          CommercialInvoiceItemModel(
            title: 'Cloud Hosting Setup',
            quantityDescription: 'Qty: 1 × £150.00',
            amount: 150.00,
          ),
        ],
        subtotal: 2450.00,
      );

      await tester.pumpWidget(
        _buildTestApp(
          child: CommercialInvoiceDetailsScreen(invoice: invoice),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Invoice #INV-2026-001'), findsOneWidget);
      expect(find.text('Amount Paid'), findsOneWidget);
      expect(find.text('£2450.00'), findsAtLeast(2)); // summary + total amount
      expect(find.text('Transaction ID: TXN-8829-XQ'), findsOneWidget);
      expect(find.text('Billed To'), findsOneWidget);
      expect(find.text('Acme Dynamics Ltd.'), findsOneWidget);
      expect(find.text('Services Provided'), findsOneWidget);
      expect(find.text('Strategic Brand Identity'), findsOneWidget);
      expect(find.text('UI/UX Design - Mobile App'), findsOneWidget);
      expect(find.text('Cloud Hosting Setup'), findsOneWidget);
      expect(find.text('Download PDF'), findsOneWidget);
      expect(find.text('Send via Email'), findsOneWidget);
    });
  });

  group('Commercial Profile Screen Navigation Tests', () {
    testWidgets('Tapping Payment Methods in AccountScreen navigates to CommercialPaymentMethodsScreen',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final profileProvider = ProfileProvider();
      profileProvider.setProfileForTesting(ProfileModel(
        companyName: 'ABC Facilities Ltd.',
        email: 'admin@abcfacilities.com',
        phoneNumber: '+44 20 7946 0920',
        address: 'Business Park 4, London, UK, EC1A 1BB',
        registrationNumber: 'REG-2024-9921',
        notificationPreferences: NotificationPreferences(),
      ));

      final paymentProvider = CommercialPaymentProvider();
      await paymentProvider.loadPaymentMethods();

      await tester.pumpWidget(
        _buildTestApp(
          child: const AccountScreen(),
          profileProvider: profileProvider,
          paymentProvider: paymentProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Payment Methods'), findsOneWidget);
      await tester.tap(find.text('Payment Methods'));
      await tester.pumpAndSettle();

      expect(find.text('Saved Cards'), findsOneWidget);
      expect(find.text('Visa **** 4242'), findsOneWidget);
    });

    testWidgets('Tapping My Invoices in AccountScreen navigates to CommercialInvoicesScreen',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final profileProvider = ProfileProvider();
      profileProvider.setProfileForTesting(ProfileModel(
        companyName: 'ABC Facilities Ltd.',
        email: 'admin@abcfacilities.com',
        phoneNumber: '+44 20 7946 0920',
        address: 'Business Park 4, London, UK, EC1A 1BB',
        registrationNumber: 'REG-2024-9921',
        notificationPreferences: NotificationPreferences(),
      ));

      final invoiceProvider = CommercialInvoiceProvider();
      await invoiceProvider.fetchInvoices();

      await tester.pumpWidget(
        _buildTestApp(
          child: const AccountScreen(),
          profileProvider: profileProvider,
          invoiceProvider: invoiceProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Invoices'), findsOneWidget);
      await tester.tap(find.text('My Invoices'));
      await tester.pumpAndSettle();

      expect(find.text('Search Invoice ID...'), findsOneWidget);
      expect(find.text('#INV-2026-042'), findsOneWidget);
    });
  });
}
