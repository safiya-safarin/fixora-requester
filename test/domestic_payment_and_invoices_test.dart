import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fixora_requester/requester/models/domestic_payment_method_model.dart';
import 'package:fixora_requester/requester/models/domestic_invoice_model.dart';
import 'package:fixora_requester/requester/providers/domestic_payment_provider.dart';
import 'package:fixora_requester/requester/providers/domestic_invoice_provider.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/screens/profile/domestic/payments/domestic_payment_methods_screen.dart';
import 'package:fixora_requester/requester/screens/profile/domestic/payments/domestic_add_payment_method_screen.dart';
import 'package:fixora_requester/requester/screens/profile/domestic/invoices/domestic_invoices_screen.dart';
import 'package:fixora_requester/requester/screens/profile/domestic/invoices/domestic_invoice_details_screen.dart';
import 'package:fixora_requester/shared/widgets/profile_avatar_with_indicator.dart';

Widget buildTestWrapper({
  required Widget child,
  DomesticPaymentProvider? paymentProvider,
  DomesticInvoiceProvider? invoiceProvider,
  ProfileProvider? profileProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<DomesticPaymentProvider>(
        create: (_) => paymentProvider ?? DomesticPaymentProvider(),
      ),
      ChangeNotifierProvider<DomesticInvoiceProvider>(
        create: (_) => invoiceProvider ?? DomesticInvoiceProvider(),
      ),
      ChangeNotifierProvider<ProfileProvider>(
        create: (_) => profileProvider ?? ProfileProvider(),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('DomesticPaymentMethodModel Tests', () {
    test('Model serializes, deserializes, and formats masked card number', () {
      final method = DomesticPaymentMethodModel(
        id: 'pm_1',
        type: 'card',
        cardBrand: 'Visa',
        lastFour: '4242',
        expiry: '12/26',
        cardholderName: 'Alex Johnson',
        isDefault: true,
      );

      expect(method.maskedCardNumber, '•••• •••• •••• 4242');

      final json = method.toJson();
      expect(json['id'], 'pm_1');
      expect(json['lastFour'], '4242');
      expect(json['isDefault'], true);

      final fromJson = DomesticPaymentMethodModel.fromJson(json);
      expect(fromJson.cardBrand, 'Visa');
      expect(fromJson.expiry, '12/26');
      expect(fromJson.isDefault, true);

      final paypal = DomesticPaymentMethodModel(
        id: 'pm_pp',
        type: 'paypal',
        cardBrand: 'PayPal',
        lastFour: '',
        expiry: '',
      );
      expect(paypal.maskedCardNumber, 'PayPal Account');
    });

    test(
      'DomesticPaymentProvider reports missing backend gateway integration',
      () async {
        final provider = DomesticPaymentProvider();
        await provider.loadPaymentMethods();

        final result = await provider.addPaymentMethod(
          cardholderName: 'John Doe',
          cardNumber: '4242 4242 4242 4242',
          expiry: '12/26',
          cvv: '123',
        );

        // Verify it does NOT fake success when backend endpoint is missing
        expect(result.success, isFalse);
        expect(result.message.contains('Payment gateway tokenization'), isTrue);
      },
    );
  });

  group('DomesticInvoiceModel Tests', () {
    test('Model serializes and correctly parses all status variants', () {
      expect(
        DomesticInvoiceStatus.fromString('paid'),
        DomesticInvoiceStatus.paid,
      );
      expect(
        DomesticInvoiceStatus.fromString('pending'),
        DomesticInvoiceStatus.pending,
      );
      expect(
        DomesticInvoiceStatus.fromString('partially paid'),
        DomesticInvoiceStatus.partiallyPaid,
      );
      expect(
        DomesticInvoiceStatus.fromString('overdue'),
        DomesticInvoiceStatus.overdue,
      );

      final invoice = DomesticInvoiceModel(
        id: 'inv_101',
        invoiceNumber: '#INV-2024-042',
        serviceName: 'Plumbing Repair & Pipe Replacement',
        providerName: 'AquaFlow Services',
        date: '24 May 2024',
        dueDate: '31 May 2024',
        status: DomesticInvoiceStatus.paid,
        totalAmount: 450.00,
        subtotal: 400.00,
        tax: 50.00,
        amountPaid: 450.00,
        customerName: 'Alex Johnson',
        customerEmail: 'alex@example.com',
        customerAddress: '123 Maple St, London',
        items: [
          DomesticInvoiceItemModel(
            serviceName: 'Pipe replacement',
            unitPrice: 400.00,
            amount: 400.00,
          ),
        ],
      );

      final json = invoice.toJson();
      expect(json['invoiceNumber'], '#INV-2024-042');
      expect(json['status'], 'paid');

      final fromJson = DomesticInvoiceModel.fromJson(json);
      expect(fromJson.totalAmount, 450.00);
      expect(fromJson.status, DomesticInvoiceStatus.paid);
      expect(fromJson.items.length, 1);
      expect(fromJson.items.first.serviceName, 'Pipe replacement');
    });

    test(
      'DomesticInvoiceProvider reports missing backend PDF endpoint',
      () async {
        final provider = DomesticInvoiceProvider();

        final invoice = DomesticInvoiceModel(
          id: 'inv_no_pdf',
          invoiceNumber: '#INV-001',
          serviceName: 'Test Service',
          providerName: 'Test Provider',
          date: '01 Jan 2026',
          status: DomesticInvoiceStatus.pending,
          totalAmount: 100.0,
          customerName: 'Test Customer',
          customerEmail: 'test@example.com',
          customerAddress: 'London',
        );

        final downloadResult = await provider.downloadInvoicePdf(invoice);
        expect(downloadResult.success, isFalse);
        expect(downloadResult.message.contains('backend PDF service'), isTrue);
      },
    );
  });

  group('Domestic Payment Methods & Add Payment Screen Tests', () {
    testWidgets(
      'DomesticPaymentMethodsScreen renders header and green indicator',
      (tester) async {
        await tester.pumpWidget(
          buildTestWrapper(child: const DomesticPaymentMethodsScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('payment_methods'.tr()), findsOneWidget);
        expect(find.byType(ProfileAvatarWithIndicator), findsOneWidget);
        expect(find.text('+ Add New Payment Method'), findsOneWidget);
        expect(find.text('No Saved Payment Cards'), findsOneWidget);
      },
    );

    testWidgets(
      'DomesticAddPaymentMethodScreen renders form and validates fields',
      (tester) async {
        await tester.pumpWidget(
          buildTestWrapper(child: const DomesticAddPaymentMethodScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Add Payment Method'), findsOneWidget);
        expect(find.text('Credit / Debit Card'), findsOneWidget);
        expect(find.text('PayPal'), findsOneWidget);

        final saveBtn = find.text('Save Payment Method');
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        // Form validation errors should be displayed
        expect(find.text('Please enter the cardholder name'), findsOneWidget);
        expect(find.text('Please enter a card number'), findsOneWidget);
      },
    );
  });

  group('Domestic Invoices & Invoice Details Screen Tests', () {
    testWidgets('DomesticInvoicesScreen renders header and empty state', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWrapper(child: const DomesticInvoicesScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Invoices'), findsOneWidget);
      expect(
        find.text('View service invoices and payment status.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.more_vert), findsOneWidget);
      expect(find.text('No Invoices Found'), findsOneWidget);
    });

    testWidgets(
      'DomesticInvoiceDetailsScreen displays full invoice breakdown',
      (tester) async {
        final sampleInvoice = DomesticInvoiceModel(
          id: 'inv_sample',
          invoiceNumber: '#INV-2024-042',
          serviceName: 'HVAC Inspection & Filter Replacement',
          providerName: 'CoolAir Solutions Ltd.',
          date: '24 May 2024',
          dueDate: '31 May 2024',
          status: DomesticInvoiceStatus.paid,
          totalAmount: 1240.00,
          subtotal: 1000.00,
          tax: 240.00,
          amountPaid: 1240.00,
          paymentMethod: 'Visa ending in 4242',
          paymentDate: '24 May 2024',
          customerName: 'Alex Johnson',
          customerEmail: 'alex.johnson@email.com',
          customerAddress: '123 Maple St, London, SW1A 1AA, UK',
          customerPhone: '+44 20 7946 0912',
          items: [
            DomesticInvoiceItemModel(
              serviceName: 'Full HVAC System Inspection',
              unitPrice: 600.00,
              amount: 600.00,
            ),
            DomesticInvoiceItemModel(
              serviceName: 'High-Efficiency Air Filters (x2)',
              unitPrice: 200.00,
              quantity: 2,
              amount: 400.00,
            ),
          ],
        );

        await tester.pumpWidget(
          buildTestWrapper(
            child: DomesticInvoiceDetailsScreen(invoice: sampleInvoice),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Invoice Details'), findsOneWidget);
        expect(find.text('#INV-2024-042'), findsOneWidget);
        expect(find.text('CoolAir Solutions Ltd.'), findsOneWidget);
        expect(find.text('PAID'), findsOneWidget);
        expect(find.text('Alex Johnson'), findsOneWidget);
        expect(find.text('£1,240.00'), findsOneWidget); // Total Amount
        expect(find.text('Download Invoice PDF'), findsOneWidget);
      },
    );
  });
}
