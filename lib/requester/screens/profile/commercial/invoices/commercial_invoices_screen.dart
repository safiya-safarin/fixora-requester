import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../../models/commercial_invoice_model.dart';
import '../../../../providers/commercial_invoice_provider.dart';
import '../../../../widgets/home/requester_bottom_nav_widget.dart';
import 'commercial_invoice_details_screen.dart';

class CommercialInvoicesScreen extends StatefulWidget {
  const CommercialInvoicesScreen({super.key});

  @override
  State<CommercialInvoicesScreen> createState() =>
      _CommercialInvoicesScreenState();
}

class _CommercialInvoicesScreenState extends State<CommercialInvoicesScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      bottomNavigationBar: RequesterBottomNavWidget(
        currentIndex: 3,
        onTap: (index) {
          if (index != 3) {
            Navigator.maybePop(context);
          }
        },
      ),
      body: Consumer<CommercialInvoiceProvider>(
        builder: (context, provider, _) {
          final invoices = provider.filteredInvoices;

          return Column(
            children: [
              // 1. Inverted Curved Teal Header
              _buildHeader(context),

              // 2. Search Field
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                child: _buildSearchBar(provider),
              ),

              // 3. Invoices List
              Expanded(
                child: provider.isLoading && provider.invoices.isEmpty
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF0F766E),
                        ),
                      )
                    : RefreshIndicator(
                        color: const Color(0xFF0F766E),
                        onRefresh: () => provider.fetchInvoices(),
                        child: invoices.isEmpty
                            ? _buildEmptyState()
                            : ListView.builder(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 10,
                                ),
                                itemCount: invoices.length,
                                itemBuilder: (context, index) {
                                  final invoice = invoices[index];
                                  return _buildInvoiceCard(
                                    context,
                                    provider,
                                    invoice,
                                  );
                                },
                              ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  // -------------------------------------------------------------
  // 1. Inverted Curved Teal Header
  // -------------------------------------------------------------
  Widget _buildHeader(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return ClipPath(
      clipper: _InvoicesCurvedClipper(),
      child: Container(
        width: double.infinity,
        height: topPadding + 105,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0F766E), // Fixora Teal
              Color(0xFF14B8A6), // Vibrant Teal
            ],
          ),
        ),
        padding: EdgeInsets.only(top: topPadding + 10, left: 16, right: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Circular Back Button
            GestureDetector(
              onTap: () => Navigator.maybePop(context),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
            const SizedBox(width: 14),

            // Title
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'my_invoices'.tr(),
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // 2. Search Bar
  // -------------------------------------------------------------
  Widget _buildSearchBar(CommercialInvoiceProvider provider) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (val) => provider.setSearchQuery(val),
        style: GoogleFonts.poppins(
          fontSize: 14,
          color: const Color(0xFF1E293B),
        ),
        decoration: InputDecoration(
          hintText: 'Search Invoice ID...',
          hintStyle: GoogleFonts.poppins(
            fontSize: 14,
            color: const Color(0xFF94A3B8),
          ),
          prefixIcon: const Icon(
            Icons.search,
            color: Color(0xFF94A3B8),
            size: 20,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.clear,
                    size: 18,
                    color: Color(0xFF94A3B8),
                  ),
                  onPressed: () {
                    _searchController.clear();
                    provider.setSearchQuery('');
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // 3. Invoice Card
  // -------------------------------------------------------------
  Widget _buildInvoiceCard(
    BuildContext context,
    CommercialInvoiceProvider provider,
    CommercialInvoiceModel invoice,
  ) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    CommercialInvoiceDetailsScreen(invoice: invoice),
              ),
            );
          },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                // Top Row: Status Icon + Number/Date + Status Badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Icon Square
                    _buildStatusIcon(invoice.status),
                    const SizedBox(width: 12),

                    // Number and Date
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            invoice.invoiceNumber,
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1E293B),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            invoice.isPaid
                                ? (invoice.paidDate ?? 'Paid')
                                : (invoice.dueDate != null
                                      ? 'Due: ${invoice.dueDate}'
                                      : 'Pending'),
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: const Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Status Badge
                    _buildStatusBadge(invoice.status),
                  ],
                ),

                const SizedBox(height: 16),

                // Bottom Row: Total Amount + Action
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Total Amount
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total Amount',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          invoice.formattedAmount,
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),

                    // Contextual Action Widget
                    _buildCardAction(context, provider, invoice),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // Helpers
  // -------------------------------------------------------------
  Widget _buildStatusIcon(CommercialInvoiceStatus status) {
    Color bg;
    Widget icon;

    switch (status) {
      case CommercialInvoiceStatus.overdue:
        bg = const Color(0xFFFEE2E2); // Light Coral
        icon = const Icon(
          Icons.attach_money,
          color: Color(0xFFEF4444),
          size: 20,
        );
        break;
      case CommercialInvoiceStatus.pending:
        bg = const Color(0xFFFFEDD5); // Light Orange
        icon = const Icon(
          Icons.credit_card_outlined,
          color: Color(0xFFF97316),
          size: 18,
        );
        break;
      case CommercialInvoiceStatus.paid:
        bg = const Color(0xFFDCFCE7); // Light Mint
        icon = const Icon(Icons.check, color: Color(0xFF10B981), size: 20);
        break;
    }

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(child: icon),
    );
  }

  Widget _buildStatusBadge(CommercialInvoiceStatus status) {
    Color bg;
    Color text;
    String label;

    switch (status) {
      case CommercialInvoiceStatus.overdue:
        bg = const Color(0xFFFEE2E2);
        text = const Color(0xFFDC2626);
        label = 'Overdue';
        break;
      case CommercialInvoiceStatus.pending:
        bg = const Color(0xFFFFEDD5);
        text = const Color(0xFFEA580C);
        label = 'Pending';
        break;
      case CommercialInvoiceStatus.paid:
        bg = const Color(0xFFDCFCE7);
        text = const Color(0xFF15803D);
        label = 'Paid';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: text,
        ),
      ),
    );
  }

  Widget _buildCardAction(
    BuildContext context,
    CommercialInvoiceProvider provider,
    CommercialInvoiceModel invoice,
  ) {
    if (invoice.isOverdue) {
      return SizedBox(
        height: 36,
        child: ElevatedButton(
          onPressed: () => _handlePayNow(context, provider, invoice),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0F766E),
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(
            'Pay Now',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    } else if (invoice.isPending) {
      return GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CommercialInvoiceDetailsScreen(invoice: invoice),
            ),
          );
        },
        behavior: HitTestBehavior.opaque,
        child: Row(
          children: [
            Text(
              'View Details',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF0F766E),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, color: Color(0xFF0F766E), size: 18),
          ],
        ),
      );
    } else {
      // Paid invoice: envelope action icon
      return GestureDetector(
        onTap: () => _handleSendEmail(context, provider, invoice),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Center(
            child: Icon(Icons.mail_outline, color: Color(0xFF64748B), size: 18),
          ),
        ),
      );
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: Color(0xFFE8F6F4),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.description_outlined,
                color: Color(0xFF0F766E),
                size: 26,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No Invoices Found',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'No invoices matched your search query.',
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handlePayNow(
    BuildContext context,
    CommercialInvoiceProvider provider,
    CommercialInvoiceModel invoice,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Pay Invoice ${invoice.invoiceNumber}',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1E293B),
          ),
        ),
        content: Text(
          'Confirm payment of ${invoice.formattedAmount} for invoice ${invoice.invoiceNumber} using your primary commercial payment method.',
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: const Color(0xFF64748B),
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: const Color(0xFF64748B),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final res = await provider.payInvoice(invoice.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(res.message),
                    backgroundColor: res.success
                        ? const Color(0xFF0F766E)
                        : const Color(0xFFEF4444),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F766E),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Confirm Pay',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  void _handleSendEmail(
    BuildContext context,
    CommercialInvoiceProvider provider,
    CommercialInvoiceModel invoice,
  ) {
    final emailController = TextEditingController(
      text: 'info@abcfacilities.com',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Send Invoice via Email',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1E293B),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Send invoice ${invoice.invoiceNumber} as a PDF to:',
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailController,
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: const Color(0xFF64748B),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final res = await provider.sendInvoiceEmail(
                invoice,
                targetEmail: emailController.text.trim(),
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(res.message),
                    backgroundColor: res.success
                        ? const Color(0xFF0F766E)
                        : const Color(0xFFEF4444),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F766E),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Send',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _InvoicesCurvedClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 35);
    path.quadraticBezierTo(
      size.width / 2,
      size.height + 15,
      size.width,
      size.height - 35,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
