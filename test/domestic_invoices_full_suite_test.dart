import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fixora_requester/requester/models/domestic_invoice_model.dart';
import 'package:fixora_requester/requester/providers/domestic_invoice_provider.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/screens/profile/domestic/invoices/domestic_invoices_screen.dart';
import 'package:fixora_requester/requester/screens/profile/domestic/invoices/domestic_invoice_details_screen.dart';

Widget buildInvoicesTestWrapper({
  required Widget child,
  DomesticInvoiceProvider? invoiceProvider,
  ProfileProvider? profileProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<DomesticInvoiceProvider>.value(
        value: invoiceProvider ?? DomesticInvoiceProvider(),
      ),
      ChangeNotifierProvider<ProfileProvider>.value(
        value: profileProvider ?? ProfileProvider(),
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

  group('Domestic Invoice Model & Calculations Suite', () {
    test('Correctly calculates remaining, progress, and handles all statuses', () {
      final invoiceUnpaid = DomesticInvoiceModel(
        id: 'inv_1',
        invoiceNumber: 'INV-2023-001',
        serviceName: 'Plumbing Repair',
        providerName: 'VERSAL AXIS',
        date: 'Oct 12, 2023',
        status: DomesticInvoiceStatus.unpaid,
        totalAmount: 150.00,
        amountPaid: 0.00,
        policyNotice: '100% Upfront Policy',
        customerName: 'Alex Johnson',
        customerEmail: 'alex@example.com',
        customerAddress: '78 Waterway St, London, SE1 9XF',
      );

      expect(invoiceUnpaid.calculatedRemaining, 150.00);
      expect(invoiceUnpaid.paymentProgress, 0.0);
      expect(invoiceUnpaid.paymentProgressPercentage, 0);
      expect(invoiceUnpaid.currencySymbol, '£');

      final invoicePartial = DomesticInvoiceModel(
        id: 'inv_2',
        invoiceNumber: 'INV-2023-002',
        serviceName: 'AC Installation',
        providerName: 'VERSAL AXIS',
        date: 'Dec 20, 2023',
        status: DomesticInvoiceStatus.partiallyPaid,
        totalAmount: 1200.00,
        amountPaid: 720.00,
        customerName: 'Alex Johnson',
        customerEmail: 'alex@example.com',
        customerAddress: '456 Cooling Lane, London, NW1 2BB',
      );

      expect(invoicePartial.calculatedRemaining, 480.00);
      expect(invoicePartial.paymentProgress, 0.6);
      expect(invoicePartial.paymentProgressPercentage, 60);

      final invoicePaid = DomesticInvoiceModel(
        id: 'inv_3',
        invoiceNumber: 'INV-2023-003',
        serviceName: 'Electrical Maintenance',
        providerName: 'VERSAL AXIS',
        date: 'Nov 15, 2023',
        status: DomesticInvoiceStatus.paid,
        totalAmount: 450.00,
        amountPaid: 450.00,
        customerName: 'Alex Johnson',
        customerEmail: 'alex@example.com',
        customerAddress: '12 Spark Road, London, W2 5PR',
      );

      expect(invoicePaid.calculatedRemaining, 0.00);
      expect(invoicePaid.paymentProgress, 1.0);
      expect(invoicePaid.paymentProgressPercentage, 100);
    });
  });

  group('Domestic Invoices List Screen Tests', () {
    testWidgets('Header renders title, subtitle, back button and more menu', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildInvoicesTestWrapper(child: const DomesticInvoicesScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Invoices'), findsOneWidget);
      expect(
        find.text('View service invoices and payment status.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.arrow_back_ios_new), findsOneWidget);
      expect(find.byIcon(Icons.more_vert), findsOneWidget);
    });

    testWidgets('Displays empty state when no invoices exist', (tester) async {
      final provider = DomesticInvoiceProvider();
      await tester.pumpWidget(
        buildInvoicesTestWrapper(
          invoiceProvider: provider,
          child: const DomesticInvoicesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No Invoices Found'), findsOneWidget);
      expect(find.byIcon(Icons.receipt_long_outlined), findsOneWidget);
    });

    testWidgets('Displays dynamic invoice cards matching reference image', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = DomesticInvoiceProvider();
      provider.setInvoicesForTesting([
        DomesticInvoiceModel(
          id: 'inv_1',
          invoiceNumber: 'INV-2023-001',
          serviceName: 'Plumbing Repair',
          providerName: 'VERSAL AXIS',
          date: 'Oct 12, 2023',
          status: DomesticInvoiceStatus.unpaid,
          totalAmount: 150.00,
          amountPaid: 0.00,
          policyNotice: '100% Upfront Policy',
          serviceLocation: '78 Waterway St, London, SE1 9XF',
          customerName: 'Alex Johnson',
          customerEmail: 'alex@example.com',
          customerAddress: '78 Waterway St, London, SE1 9XF',
        ),
        DomesticInvoiceModel(
          id: 'inv_2',
          invoiceNumber: 'INV-2023-002',
          serviceName: 'AC Installation',
          providerName: 'VERSAL AXIS',
          date: 'Dec 20, 2023',
          status: DomesticInvoiceStatus.partiallyPaid,
          totalAmount: 1200.00,
          amountPaid: 720.00,
          serviceLocation: '456 Cooling Lane, London, NW1 2BB',
          customerName: 'Alex Johnson',
          customerEmail: 'alex@example.com',
          customerAddress: '456 Cooling Lane, London, NW1 2BB',
        ),
        DomesticInvoiceModel(
          id: 'inv_3',
          invoiceNumber: 'INV-2023-003',
          serviceName: 'Electrical Maintenance',
          providerName: 'VERSAL AXIS',
          date: 'Nov 15, 2023',
          status: DomesticInvoiceStatus.paid,
          totalAmount: 450.00,
          amountPaid: 450.00,
          serviceLocation: '12 Spark Road, London, W2 5PR',
          customerName: 'Alex Johnson',
          customerEmail: 'alex@example.com',
          customerAddress: '12 Spark Road, London, W2 5PR',
        ),
      ]);

      await tester.pumpWidget(
        buildInvoicesTestWrapper(
          invoiceProvider: provider,
          child: const DomesticInvoicesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Verify service names
      expect(find.text('Plumbing Repair'), findsOneWidget);
      expect(find.text('AC Installation'), findsOneWidget);
      expect(find.text('Electrical Maintenance'), findsOneWidget);

      // Verify status badges
      expect(find.text('UNPAID'), findsOneWidget);
      expect(find.text('PARTIALLY PAID'), findsOneWidget);
      expect(find.text('PAID'), findsOneWidget);

      // Verify locations
      expect(find.text('78 Waterway St, London, SE1 9XF'), findsOneWidget);
      expect(find.text('456 Cooling Lane, London, NW1 2BB'), findsOneWidget);
      expect(find.text('12 Spark Road, London, W2 5PR'), findsOneWidget);

      // Verify amounts & percentages
      expect(find.text('Amount Paid (60%)'), findsOneWidget);
      expect(find.text('Remaining (40%)'), findsOneWidget);
      expect(find.text('£1,200.00'), findsOneWidget);
      expect(find.text('£720.00'), findsOneWidget);
      expect(find.text('£480.00'), findsOneWidget);

      // Verify policy notice
      expect(find.text('100% Upfront Policy'), findsOneWidget);

      // Verify View Invoice action links
      expect(find.text('View Invoice'), findsNWidgets(3));
    });

    testWidgets('Tapping card navigates to DomesticInvoiceDetailsScreen', (
      tester,
    ) async {
      final provider = DomesticInvoiceProvider();
      final invoice = DomesticInvoiceModel(
        id: 'inv_tap',
        invoiceNumber: 'INV-2023-001',
        serviceName: 'Plumbing Repair',
        providerName: 'VERSAL AXIS',
        date: 'Oct 12, 2023',
        status: DomesticInvoiceStatus.unpaid,
        totalAmount: 150.00,
        amountPaid: 0.00,
        customerName: 'Alex Johnson',
        customerEmail: 'alex@example.com',
        customerAddress: '78 Waterway St, London, SE1 9XF',
      );
      provider.setInvoicesForTesting([invoice]);

      await tester.pumpWidget(
        buildInvoicesTestWrapper(
          invoiceProvider: provider,
          child: const DomesticInvoicesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final viewInvoiceBtn = find.text('View Invoice').first;
      await tester.tap(viewInvoiceBtn);
      await tester.pumpAndSettle();

      expect(find.byType(DomesticInvoiceDetailsScreen), findsOneWidget);
      expect(find.text('Invoice Details'), findsOneWidget);
    });
  });

  group('Domestic Invoice Details Screen Suite', () {
    testWidgets(
      'Renders all sections matching Reference Image 1 Screen 2 layout',
      (tester) async {
        final fullInvoice = DomesticInvoiceModel(
          id: 'inv_detail_test',
          invoiceNumber: '#INV-2023-001',
          serviceName: 'Garden Maintenance',
          providerName: 'VERSAL AXIS',
          providerAddress:
              '123 Business Plaza, Suite 500\nCanary Wharf, London, E14 5AB',
          date: 'Nov 15, 2023',
          dueDate: 'Nov 30, 2023',
          jobReference: '#JOB-1024',
          status: DomesticInvoiceStatus.paid,
          totalAmount: 85.00,
          subtotal: 85.00,
          tax: 0.00,
          taxPercentage: 0.0,
          amountPaid: 85.00,
          paymentMethod: 'Visa Card (**** 4421)',
          paymentDate: 'Nov 16, 2023',
          transactionReference: 'TXN-9828374',
          customerName: 'Alex Johnson',
          customerEmail: 'alex.johnson@example.com',
          customerAddress: '123 Residential Way, London',
          items: [
            DomesticInvoiceItemModel(
              serviceName: 'Service Charge',
              description: 'Base maintenance fee',
              unitPrice: 40.00,
              amount: 40.00,
            ),
            DomesticInvoiceItemModel(
              serviceName: 'Labour (2 hrs)',
              description: 'Professional gardening work',
              unitPrice: 30.00,
              amount: 30.00,
            ),
            DomesticInvoiceItemModel(
              serviceName: 'Materials',
              description: 'Fertilizers and garden supplies',
              unitPrice: 15.00,
              amount: 15.00,
            ),
          ],
        );

        await tester.pumpWidget(
          buildInvoicesTestWrapper(
            child: DomesticInvoiceDetailsScreen(invoice: fullInvoice),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Header
        expect(find.text('Invoice Details'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back_ios_new), findsOneWidget);

        // 2. Section A: Company / Provider Meta
        expect(find.text('VERSAL AXIS'), findsOneWidget);
        expect(
          find.text(
            '123 Business Plaza, Suite 500\nCanary Wharf, London, E14 5AB',
          ),
          findsOneWidget,
        );
        expect(find.text('PAID'), findsOneWidget);
        expect(find.text('£85.00'), findsNWidgets(2)); // Top amount and Subtotal
        expect(find.text('INVOICE NUMBER'), findsOneWidget);
        expect(find.text('#INV-2023-001'), findsOneWidget);
        expect(find.text('ISSUE DATE'), findsOneWidget);
        expect(find.text('Nov 15, 2023'), findsOneWidget);
        expect(find.text('DUE DATE'), findsOneWidget);
        expect(find.text('Nov 30, 2023'), findsOneWidget);
        expect(find.text('JOB REFERENCE'), findsOneWidget);
        expect(find.text('#JOB-1024'), findsOneWidget);

        // 3. Section B: BILL TO
        expect(find.text('BILL TO'), findsOneWidget);
        expect(find.text('Alex Johnson'), findsOneWidget);
        expect(find.text('alex.johnson@example.com'), findsOneWidget);
        expect(find.text('123 Residential Way, London'), findsOneWidget);

        // 4. Section C: Services Breakdown
        expect(find.text('Garden Maintenance'), findsOneWidget);
        expect(find.text('DESCRIPTION'), findsOneWidget);
        expect(find.text('AMOUNT'), findsOneWidget);
        expect(find.text('Service Charge'), findsOneWidget);
        expect(find.text('Base maintenance fee'), findsOneWidget);
        expect(find.text('Labour (2 hrs)'), findsOneWidget);
        expect(find.text('Professional gardening work'), findsOneWidget);
        expect(find.text('Materials'), findsOneWidget);
        expect(find.text('Fertilizers and garden supplies'), findsOneWidget);
        expect(find.text('Subtotal'), findsOneWidget);
        expect(find.text('VAT (0%)'), findsOneWidget);
        expect(find.text('Total'), findsOneWidget);
        expect(find.text('£85.00 GBP'), findsOneWidget);

        // 5. Section D: PAYMENT RECEIPT
        expect(find.text('PAYMENT RECEIPT'), findsOneWidget);
        expect(find.text('Method'), findsOneWidget);
        expect(find.text('Visa Card (**** 4421)'), findsOneWidget);
        expect(find.text('Transaction Date'), findsOneWidget);
        expect(find.text('Nov 16, 2023'), findsOneWidget);
        expect(find.text('Reference'), findsOneWidget);
        expect(find.text('TXN-9828374'), findsOneWidget);

        // 6. Section E: Download Action
        expect(find.text('Download Invoice PDF'), findsOneWidget);
      },
    );

    testWidgets(
      'Download Invoice PDF button gracefully reports missing backend endpoint',
      (tester) async {
        final invoice = DomesticInvoiceModel(
          id: 'inv_pdf_test',
          invoiceNumber: '#INV-2023-001',
          serviceName: 'Garden Maintenance',
          providerName: 'VERSAL AXIS',
          date: 'Nov 15, 2023',
          status: DomesticInvoiceStatus.paid,
          totalAmount: 85.00,
          customerName: 'Alex Johnson',
          customerEmail: 'alex.johnson@example.com',
          customerAddress: '123 Residential Way, London',
        );

        final provider = DomesticInvoiceProvider();
        await tester.pumpWidget(
          buildInvoicesTestWrapper(
            invoiceProvider: provider,
            child: DomesticInvoiceDetailsScreen(invoice: invoice),
          ),
        );
        await tester.pumpAndSettle();

        final downloadBtn = find.text('Download Invoice PDF');
        await tester.ensureVisible(downloadBtn);
        await tester.tap(downloadBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // Expect SnackBar showing backend requirement notice
        expect(find.byType(SnackBar), findsOneWidget);
        expect(
          find.textContaining('backend PDF service is not yet implemented'),
          findsOneWidget,
        );
      },
    );
  });
}
