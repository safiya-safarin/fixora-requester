import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../models/domestic_invoice_model.dart';
import '../../../../providers/domestic_invoice_provider.dart';
import '../../../../widgets/home/requester_bottom_nav_widget.dart';
import 'domestic_invoice_details_screen.dart';

class DomesticInvoicesScreen extends StatefulWidget {
  const DomesticInvoicesScreen({super.key});

  @override
  State<DomesticInvoicesScreen> createState() => _DomesticInvoicesScreenState();
}

class _DomesticInvoicesScreenState extends State<DomesticInvoicesScreen> {
  DomesticInvoiceStatus? _selectedFilter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final provider = context.read<DomesticInvoiceProvider>();
        if (provider.invoices.isEmpty) {
          provider.fetchInvoices();
        }
      }
    });
  }

  String _formatCurrency(double amount, [String symbol = '£']) {
    final formatter = NumberFormat('#,##0.00', 'en_US');
    return '$symbol${formatter.format(amount)}';
  }

  @override
  Widget build(BuildContext context) {
    const tealColor = Color(0xFF0D7C66);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // Header: Reference Image 1 Screen 1
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new,
                          color: Color(0xFF1E293B),
                          size: 18,
                        ),
                        onPressed: () => Navigator.maybePop(context),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'My Invoices',
                              style: GoogleFonts.poppins(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'View service invoices and payment status.',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<DomesticInvoiceStatus?>(
                        icon: const Icon(
                          Icons.more_vert,
                          color: Color(0xFF64748B),
                        ),
                        tooltip: 'Filter Invoices',
                        onSelected: (status) {
                          setState(() => _selectedFilter = status);
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: null,
                            child: Text('All Invoices'),
                          ),
                          const PopupMenuItem(
                            value: DomesticInvoiceStatus.paid,
                            child: Text('Paid'),
                          ),
                          const PopupMenuItem(
                            value: DomesticInvoiceStatus.partiallyPaid,
                            child: Text('Partially Paid'),
                          ),
                          const PopupMenuItem(
                            value: DomesticInvoiceStatus.unpaid,
                            child: Text('Unpaid'),
                          ),
                          const PopupMenuItem(
                            value: DomesticInvoiceStatus.overdue,
                            child: Text('Overdue'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),

            // Body
            Expanded(
              child: Consumer<DomesticInvoiceProvider>(
                builder: (context, provider, _) {
                  final allInvoices = provider.invoices;
                  final filteredInvoices = _selectedFilter == null
                      ? allInvoices
                      : allInvoices
                            .where((inv) => inv.status == _selectedFilter)
                            .toList();

                  return RefreshIndicator(
                    color: tealColor,
                    onRefresh: () => provider.fetchInvoices(),
                    child: Builder(
                      builder: (context) {
                        if (provider.isLoading && allInvoices.isEmpty) {
                          return const Center(
                            child: CircularProgressIndicator(color: tealColor),
                          );
                        }

                        if (provider.errorMessage != null &&
                            allInvoices.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(28),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: Color(0xFFEF4444),
                                    size: 44,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Invoice Service Unavailable',
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF1E293B),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    provider.errorMessage!,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  ElevatedButton(
                                    onPressed: () => provider.fetchInvoices(),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: tealColor,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      elevation: 0,
                                    ),
                                    child: Text(
                                      'Retry',
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        if (filteredInvoices.isEmpty) {
                          return Center(
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 64,
                                    height: 64,
                                    decoration: BoxDecoration(
                                      color: tealColor.withValues(alpha: 0.08),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.receipt_long_outlined,
                                      size: 32,
                                      color: tealColor,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No Invoices Found',
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF1E293B),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _selectedFilter == null
                                        ? 'You haven\'t received any invoices for your home services yet. Invoices will appear here once jobs are scheduled or completed.'
                                        : 'No invoices found matching the "${_selectedFilter!.label}" filter.',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      color: const Color(0xFF64748B),
                                      height: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        return ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                          itemCount: filteredInvoices.length + 1,
                          separatorBuilder: (_, index) =>
                              const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            // Bottom watermark icon matching reference design
                            if (index == filteredInvoices.length) {
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Icon(
                                    Icons.receipt_long_outlined,
                                    size: 32,
                                    color: Color(0xFFCBD5E1),
                                  ),
                                ),
                              );
                            }

                            final invoice = filteredInvoices[index];
                            return _buildInvoiceCard(context, invoice);
                          },
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: RequesterBottomNavWidget(
        currentIndex: 3,
        onTap: (index) {
          if (index != 3) {
            Navigator.popUntil(context, (route) => route.isFirst);
          }
        },
      ),
    );
  }

  Widget _buildInvoiceCard(BuildContext context, DomesticInvoiceModel invoice) {
    const tealColor = Color(0xFF0D7C66);
    final currencySymbol = invoice.currencySymbol;

    final total = invoice.totalAmount;
    final paid = invoice.amountPaid;
    final remaining = invoice.calculatedRemaining;
    final paidPct = total > 0 ? ((paid / total) * 100).round() : 0;
    final remainingPct = 100 - paidPct;

    String paidLabel = 'Amount Paid';
    String remainingLabel = 'Remaining';

    if (invoice.status == DomesticInvoiceStatus.partiallyPaid &&
        paid > 0 &&
        remaining > 0) {
      paidLabel = 'Amount Paid ($paidPct%)';
      remainingLabel = 'Remaining ($remainingPct%)';
    }

    final Color dotColor = paid >= total
        ? tealColor
        : (paid > 0 ? const Color(0xFFF59E0B) : const Color(0xFFF59E0B));

    final Color remainingColor = (remaining > 0 && paid == 0)
        ? const Color(0xFFDC2626)
        : (remaining > 0 ? tealColor : tealColor);

    final String displayLocation =
        invoice.serviceLocation != null && invoice.serviceLocation!.isNotEmpty
        ? invoice.serviceLocation!
        : (invoice.customerAddress.isNotEmpty
              ? invoice.customerAddress
              : 'Service Location');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DomesticInvoiceDetailsScreen(invoice: invoice),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Service Name & Status Badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        invoice.serviceName,
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildStatusBadge(invoice.status),
                  ],
                ),
                const SizedBox(height: 4),

                // 2. Invoice Number & Date
                Text(
                  '#${invoice.invoiceNumber.replaceAll('#', '')} • ${invoice.date}',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(height: 12),

                // 3. Location with pastel wrench container
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6F7F5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.build_rounded,
                        size: 14,
                        color: tealColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        displayLocation,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: const Color(0xFF475569),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 4. Amounts Breakdown
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Amount',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    Text(
                      _formatCurrency(total, currencySymbol),
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          paidLabel,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      _formatCurrency(paid, currencySymbol),
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      remainingLabel,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      _formatCurrency(remaining, currencySymbol),
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: remainingColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 5. Card Footer: Policy Badge (if present) & View Invoice Action
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (invoice.policyNotice != null &&
                        invoice.policyNotice!.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.local_shipping_outlined,
                              size: 13,
                              color: Color(0xFFC2410C),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              invoice.policyNotice!,
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFFC2410C),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      const SizedBox.shrink(),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'View Invoice',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: tealColor,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.chevron_right,
                          size: 16,
                          color: tealColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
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
