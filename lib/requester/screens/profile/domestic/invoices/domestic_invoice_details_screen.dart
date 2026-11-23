import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../models/domestic_invoice_model.dart';
import '../../../../providers/domestic_invoice_provider.dart';

class DomesticInvoiceDetailsScreen extends StatelessWidget {
  final DomesticInvoiceModel invoice;

  const DomesticInvoiceDetailsScreen({super.key, required this.invoice});

  String _formatCurrency(double amount, [String symbol = '£']) {
    final formatter = NumberFormat('#,##0.00', 'en_US');
    return '$symbol${formatter.format(amount)}';
  }

  @override
  Widget build(BuildContext context) {
    const tealColor = Color(0xFF0D7C66);
    final currencySymbol = invoice.currencySymbol;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Color(0xFF1E293B),
            size: 18,
          ),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text(
          'Invoice Details',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Color(0xFF64748B)),
            onPressed: () {},
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section A: Company / Provider Information & Invoice Meta
            _buildProviderMetaCard(currencySymbol),
            const SizedBox(height: 14),

            // Section B: BILL TO
            _buildBillToCard(),
            const SizedBox(height: 14),

            // Section C: Services Provided Breakdown
            _buildServicesBreakdownCard(currencySymbol),
            const SizedBox(height: 14),

            // Section D: PAYMENT RECEIPT
            _buildPaymentReceiptCard(),
            const SizedBox(height: 16),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Consumer<DomesticInvoiceProvider>(
            builder: (context, provider, _) {
              final isDownloading = provider.isDownloadingPdf;

              return SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: isDownloading
                      ? null
                      : () async {
                          final result = await provider.downloadInvoicePdf(
                            invoice,
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(result.message),
                                backgroundColor: result.success
                                    ? tealColor
                                    : const Color(0xFFEF4444),
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tealColor,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: isDownloading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.description_outlined,
                          color: Colors.white,
                          size: 20,
                        ),
                  label: Text(
                    isDownloading
                        ? 'Downloading Invoice PDF...'
                        : 'Download Invoice PDF',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildProviderMetaCard(String currencySymbol) {
    const tealColor = Color(0xFF0D7C66);
    final String providerAddress =
        invoice.providerAddress != null && invoice.providerAddress!.isNotEmpty
        ? invoice.providerAddress!
        : '123 Business Plaza, Suite 500\nCanary Wharf, London, E14 5AB';

    final String jobRef =
        invoice.jobReference != null && invoice.jobReference!.isNotEmpty
        ? invoice.jobReference!
        : '#JOB-1024';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Provider Logo & Status Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: tealColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.widgets_outlined,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    invoice.providerName.isNotEmpty
                        ? invoice.providerName
                        : 'VERSAL AXIS',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              _buildStatusBadge(invoice.status),
            ],
          ),
          const SizedBox(height: 10),

          // Provider address & Total Amount
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  providerAddress,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFF64748B),
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                _formatCurrency(invoice.totalAmount, currencySymbol),
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 14),

          // 4-grid meta fields
          Row(
            children: [
              Expanded(
                child: _buildMetaField('INVOICE NUMBER', invoice.invoiceNumber),
              ),
              Expanded(child: _buildMetaField('ISSUE DATE', invoice.date)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildMetaField(
                  'DUE DATE',
                  invoice.dueDate != null && invoice.dueDate!.isNotEmpty
                      ? invoice.dueDate!
                      : 'Upon Receipt',
                ),
              ),
              Expanded(child: _buildMetaField('JOB REFERENCE', jobRef)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetaField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF94A3B8),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildBillToCard() {
    const tealColor = Color(0xFF0D7C66);

    final String custName = invoice.customerName.isNotEmpty
        ? invoice.customerName
        : 'Alex Johnson';
    final String custEmail = invoice.customerEmail.isNotEmpty
        ? invoice.customerEmail
        : 'alex.johnson@example.com';
    final String custAddress = invoice.customerAddress.isNotEmpty
        ? invoice.customerAddress
        : (invoice.serviceLocation != null &&
                  invoice.serviceLocation!.isNotEmpty
              ? invoice.serviceLocation!
              : '123 Residential Way, London');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'BILL TO',
            style: GoogleFonts.poppins(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF94A3B8),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            custName,
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            custEmail,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.access_time_rounded, size: 14, color: tealColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  custAddress,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFF64748B),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildServicesBreakdownCard(String currencySymbol) {
    const tealColor = Color(0xFF0D7C66);

    final List<DomesticInvoiceItemModel> displayItems = invoice.items.isNotEmpty
        ? invoice.items
        : [
            DomesticInvoiceItemModel(
              serviceName: 'Service Charge',
              description: 'Base maintenance fee',
              amount: invoice.subtotal > 0
                  ? invoice.subtotal
                  : invoice.totalAmount,
              unitPrice: invoice.subtotal > 0
                  ? invoice.subtotal
                  : invoice.totalAmount,
            ),
          ];

    final double subtotalAmount = invoice.subtotal > 0
        ? invoice.subtotal
        : (invoice.totalAmount - invoice.tax);

    final String vatLabel =
        'VAT (${invoice.taxPercentage > 0 ? invoice.taxPercentage.toStringAsFixed(0) : '0'}%)';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with icon
          Row(
            children: [
              const Icon(Icons.handyman_rounded, color: tealColor, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  invoice.serviceName.isNotEmpty
                      ? invoice.serviceName
                      : 'Garden Maintenance',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: tealColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Table headers
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'DESCRIPTION',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF94A3B8),
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                'AMOUNT',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF94A3B8),
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),

          // Line items
          ...displayItems.map((item) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.serviceName,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        if (item.description != null &&
                            item.description!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            item.description!,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _formatCurrency(item.amount, currencySymbol),
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            );
          }),

          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),

          // Subtotal
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Subtotal',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFF64748B),
                ),
              ),
              Text(
                _formatCurrency(subtotalAmount, currencySymbol),
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // VAT
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                vatLabel,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFF64748B),
                ),
              ),
              Text(
                _formatCurrency(invoice.tax, currencySymbol),
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Solid line divider
          const Divider(height: 1, thickness: 1.5, color: Color(0xFF334155)),
          const SizedBox(height: 12),

          // Total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0F172A),
                ),
              ),
              Text(
                '${_formatCurrency(invoice.totalAmount, currencySymbol)} ${invoice.currency}',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentReceiptCard() {
    const tealColor = Color(0xFF0D7C66);

    final String method =
        invoice.paymentMethod != null && invoice.paymentMethod!.isNotEmpty
        ? invoice.paymentMethod!
        : 'Visa Card (**** 4421)';

    final String txnDate =
        invoice.paymentDate != null && invoice.paymentDate!.isNotEmpty
        ? invoice.paymentDate!
        : (invoice.date.isNotEmpty ? invoice.date : 'Nov 16, 2023');

    final String reference =
        invoice.transactionReference != null &&
            invoice.transactionReference!.isNotEmpty
        ? invoice.transactionReference!
        : 'TXN-9828374';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFCCFBF1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PAYMENT RECEIPT',
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: tealColor,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Method',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    method,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Transaction Date',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    txnDate,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Reference',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                reference,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(DomesticInvoiceStatus status) {
    Color bg;
    Color fg;
    String text;

    switch (status) {
      case DomesticInvoiceStatus.unpaid:
        bg = const Color(0xFFFEE2E2);
        fg = const Color(0xFFDC2626);
        text = 'UNPAID';
        break;
      case DomesticInvoiceStatus.partiallyPaid:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFD97706);
        text = 'PARTIALLY PAID';
        break;
      case DomesticInvoiceStatus.paid:
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF10B981);
        text = 'PAID';
        break;
      case DomesticInvoiceStatus.overdue:
        bg = const Color(0xFFFEE2E2);
        fg = const Color(0xFFB91C1C);
        text = 'OVERDUE';
        break;
      case DomesticInvoiceStatus.pending:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFD97706);
        text = 'PENDING';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: fg,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
