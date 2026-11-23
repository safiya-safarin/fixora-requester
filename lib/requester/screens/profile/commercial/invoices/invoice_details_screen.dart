import 'package:flutter/material.dart';
import '../../../../models/commercial_invoice_model.dart';
import 'commercial_invoice_details_screen.dart';

class InvoiceDetailsScreen extends StatelessWidget {
  final CommercialInvoiceModel? invoice;

  const InvoiceDetailsScreen({super.key, this.invoice});

  @override
  Widget build(BuildContext context) {
    final targetInvoice =
        invoice ??
        CommercialInvoiceModel(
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
          taxRate: 0.0,
          taxAmount: 0.0,
        );

    return CommercialInvoiceDetailsScreen(invoice: targetInvoice);
  }
}
