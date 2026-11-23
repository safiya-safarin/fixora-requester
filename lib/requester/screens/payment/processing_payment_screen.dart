import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/payment_provider.dart';
import '../../providers/proposal_detail_provider.dart';
import '../../models/proposal_detail_model.dart';
import '../../widgets/payment/advance_payment_summary_widget.dart';
import 'success_payment_screen.dart';
import 'final_payment_success_screen.dart';

class ProcessingPaymentScreen extends StatefulWidget {
  final bool requiresAdvancePayment;
  final bool isFinalPayment;

  const ProcessingPaymentScreen({
    super.key,
    this.requiresAdvancePayment = true,
    this.isFinalPayment = false,
  });

  @override
  State<ProcessingPaymentScreen> createState() =>
      _ProcessingPaymentScreenState();
}

class _ProcessingPaymentScreenState extends State<ProcessingPaymentScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  int _currentStep = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();

    _simulateProcessing();
  }

  Future<void> _simulateProcessing() async {
    // Step 0: Payment Details Submitted
    if (mounted) setState(() => _currentStep = 0);
    await Future.delayed(const Duration(milliseconds: 800));

    // Step 1: Bank Verification
    if (mounted) setState(() => _currentStep = 1);
    await Future.delayed(const Duration(milliseconds: 1500));

    // Step 2: Payment Confirmation
    if (mounted) setState(() => _currentStep = 2);
    await Future.delayed(const Duration(milliseconds: 1000));

    // Step 3: Booking Creation
    if (mounted) setState(() => _currentStep = 3);
    await Future.delayed(const Duration(milliseconds: 800));

    // Process payment in provider if needed, then navigate
    if (mounted) {
      // Attempt to call payment API if implemented
      try {
        await context.read<PaymentProvider>().processPayment();
      } catch (_) {}

      //if (mounted) {
      final provider = context.read<PaymentProvider>();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ChangeNotifierProvider.value(
            value: provider,
            child: widget.isFinalPayment
                ? const FinalPaymentSuccessScreen()
                : SuccessPaymentScreen(
                    requiresAdvancePayment: widget.requiresAdvancePayment,
                  ),
          ),
        ),
      );
      //}
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Color(0xFF1E293B),
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, color: Color(0xFF0F766E), size: 18),
            const SizedBox(width: 8),
            Text(
              'Secure Payment',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1E293B),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: Color(0xFF0F766E),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  Icons.person_outline,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Consumer<ProposalDetailProvider>(
        builder: (context, provider, child) {
          final detail = provider.proposalDetail;

          return SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 16),
                _buildProcessingIcon(),
                const SizedBox(height: 32),
                Text(
                  'Processing Your\nPayment',
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E293B),
                    height: 1.2,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'Initialising secure connection...',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: const Color(0xFF64748B),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                if (detail != null)
                  widget.requiresAdvancePayment
                      ? AdvancePaymentSummaryWidget(
                          totalAmount: detail.totalAmount,
                          requiredNowAmount: detail.totalAmount * 0.6,
                          remainingBalance: detail.totalAmount * 0.4,
                        )
                      : _buildPaymentSummaryCard(detail),
                const SizedBox(height: 24),
                _buildProgressStepper(),
                const SizedBox(height: 24),
                _buildSecurityCard(),
                const SizedBox(height: 40),
                _buildImportantNotice(),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildProcessingIcon() {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: const Center(
        child: Icon(Icons.security, color: Color(0xFF0F766E), size: 40),
      ),
    );
  }

  Widget _buildPaymentSummaryCard(ProposalDetailModel detail) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'TOTAL AMOUNT',
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF64748B),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '\$${detail.totalAmount.toStringAsFixed(2)}',
            style: GoogleFonts.poppins(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 20),
          const Divider(color: Color(0xFFE2E8F0), height: 1),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  detail.providerName,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF475569),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  detail.serviceType.isNotEmpty
                      ? detail.serviceType
                      : 'Office Deep Cleaning',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF475569),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressStepper() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildStep(
            index: 0,
            title: 'Payment Details Submitted',
            isLast: false,
          ),
          _buildStep(index: 1, title: 'Bank Verification', isLast: false),
          _buildStep(index: 2, title: 'Payment Confirmation', isLast: false),
          _buildStep(index: 3, title: 'Booking Creation', isLast: true),
        ],
      ),
    );
  }

  Widget _buildStep({
    required int index,
    required String title,
    required bool isLast,
  }) {
    final bool isCompleted = _currentStep > index;
    final bool isActive = _currentStep == index;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              _buildStepIndicator(isCompleted, isActive),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: isCompleted
                        ? const Color(0xFF10B981)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 24, top: 4),
              child: Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: isActive || isCompleted
                      ? FontWeight.w600
                      : FontWeight.w400,
                  color: isActive || isCompleted
                      ? const Color(0xFF1E293B)
                      : const Color(0xFF94A3B8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator(bool isCompleted, bool isActive) {
    if (isCompleted) {
      return Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(
          color: Color(0xFF10B981), // Emerald 500
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check, color: Colors.white, size: 14),
      );
    } else if (isActive) {
      return AnimatedBuilder(
        animation: _controller,
        builder: (_, child) {
          return Transform.rotate(
            angle: _controller.value * 2 * 3.14159,
            child: child,
          );
        },
        child: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF10B981), width: 2),
          ),
          child: const Padding(
            padding: EdgeInsets.all(2.0),
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF10B981)),
            ),
          ),
        ),
      );
    } else {
      return Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFCBD5E1), width: 2),
        ),
        child: Center(
          child: Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: Color(0xFFCBD5E1),
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
    }
  }

  Widget _buildSecurityCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.shield, color: Color(0xFF0F766E), size: 18),
              const SizedBox(width: 8),
              Text(
                'Your Payment is Secure',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildSecurityCheckRow('Encrypted Transaction (256-bit SSL)'),
          const SizedBox(height: 8),
          _buildSecurityCheckRow('Bank-Level Security Protocols'),
          const SizedBox(height: 8),
          _buildSecurityCheckRow('Real-time Fraud Monitoring Active'),
        ],
      ),
    );
  }

  Widget _buildSecurityCheckRow(String text) {
    return Row(
      children: [
        const Icon(
          Icons.check_circle_outline,
          color: Color(0xFF16A34A),
          size: 14,
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: const Color(0xFF475569),
          ),
        ),
      ],
    );
  }

  Widget _buildImportantNotice() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.info_outline,
                color: Color(0xFFDC2626),
                size: 14,
              ),
              const SizedBox(width: 6),
              Text(
                'Important Notice',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFDC2626),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Please do not close this screen or navigate\naway while your payment is being\nprocessed. This may take up to 30 seconds.',
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: const Color(0xFF64748B),
            height: 1.5,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
