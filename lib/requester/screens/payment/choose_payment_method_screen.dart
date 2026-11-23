import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../models/rfq_draft.dart';
import '../../models/quick_fix_service_model.dart';
import '../../models/proposal_detail_model.dart';
import '../../models/domestic/domestic_payment_method_model.dart';
import '../../models/commercial/commercial_payment_method_model.dart';
import '../../providers/proposal_detail_provider.dart';
import '../../providers/payment_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/domestic/domestic_payment_provider.dart';
import '../../providers/commercial/commercial_payment_provider.dart';
import '../../providers/submit_provider.dart';
import '../../providers/rfq_list_provider.dart';
import '../../repositories/payment_repository.dart';
import '../../services/payment_service.dart';
import '../../../shared/utils/responsive_helper.dart';
import '../../widgets/payment/advance_payment_summary_widget.dart';
import '../create_rfq/rfq_submitted_screen.dart';
import 'payment_methods/credit_card_payment_screen.dart';
import 'payment_methods/saved_card_payment_screen.dart';

class ChoosePaymentMethodScreen extends StatefulWidget {
  final String proposalId;
  final bool requiresAdvancePayment;
  final RfqDraft? draft;

  const ChoosePaymentMethodScreen({
    super.key,
    required this.proposalId,
    required this.requiresAdvancePayment,
    this.draft,
  });

  @override
  State<ChoosePaymentMethodScreen> createState() =>
      _ChoosePaymentMethodScreenState();
}

class _ChoosePaymentMethodScreenState extends State<ChoosePaymentMethodScreen> {
  String _selectedMethod = 'visa';
  bool _agreedToTerms = false;
  bool _isSubmitting = false;

  // Quick Fix payment controllers & state
  String? _selectedPaymentMethodId;
  final TextEditingController _cardNumberController = TextEditingController();
  final TextEditingController _cardHolderController = TextEditingController();
  final TextEditingController _expiryController = TextEditingController();
  final TextEditingController _cvvController = TextEditingController();

  @override
  void dispose() {
    _cardNumberController.dispose();
    _cardHolderController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.draft == null && widget.proposalId.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<ProposalDetailProvider>().fetchProposalDetail(
          widget.proposalId,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.draft != null) {
      return _buildQuickFixScaffold(context);
    }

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
            color: Color(0xFF0F766E),
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Booking Confirmation',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0F766E),
          ),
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
          if (provider.isLoading || provider.proposalDetail == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final detail = provider.proposalDetail!;

          return Column(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ResponsiveHelper.constrainedCentered(
                    maxWidth: ResponsiveHelper.kMaxFormWidth,
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.lock,
                                color: Color(0xFF0F766E),
                                size: 14,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'SECURE CHECKOUT',
                                style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF0F766E),
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Choose Payment\nMethod',
                            style: GoogleFonts.poppins(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1E293B),
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Select a secure payment option to\ncomplete your booking with Fixora.',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              color: const Color(0xFF64748B),
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 32),
                          widget.requiresAdvancePayment
                              ? AdvancePaymentSummaryWidget(
                                  totalAmount: detail.totalAmount,
                                  requiredNowAmount: detail.totalAmount * 0.6,
                                  remainingBalance: detail.totalAmount * 0.4,
                                )
                              : _buildProjectSummaryCard(detail),
                          const SizedBox(height: 32),
                          Text(
                            'PAYMENT METHODS',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF64748B),
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildSavedCardTile(),
                          const SizedBox(height: 16),
                          _buildPaymentMethodTile(
                            id: 'card',
                            title: 'Credit / Debit Card',
                            subtitle:
                                (widget.draft?.isDomestic ??
                                    Provider.of<ProfileProvider?>(
                                      context,
                                    )?.isDomestic ??
                                    false)
                                ? 'Pay securely using your\ndebit or credit card'
                                : 'Pay securely using your\nbusiness card',
                            iconData: Icons.credit_card_outlined,
                          ),
                          const SizedBox(height: 16),
                          _buildPaymentMethodTile(
                            id: 'apple_pay',
                            title: 'Apple Pay',
                            subtitle: null,
                            iconData: Icons.apple,
                          ),
                          const SizedBox(height: 16),
                          _buildPaymentMethodTile(
                            id: 'bank',
                            title: 'Bank Transfer',
                            subtitle:
                                (widget.draft?.isDomestic ??
                                    Provider.of<ProfileProvider?>(
                                      context,
                                    )?.isDomestic ??
                                    false)
                                ? 'Direct account\npayment'
                                : 'Direct business account\npayment',
                            iconData: Icons.account_balance_outlined,
                          ),
                          const SizedBox(height: 24),
                          Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.add_circle_outline,
                                  color: Color(0xFF0F766E),
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Add New Payment Method',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF0F766E),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 32),
                          _buildSecurePaymentCard(),
                          const SizedBox(height: 24),
                          _buildTermsSection(),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _buildBottomButtonSection(context, detail),
            ],
          );
        },
      ),
    );
  }

  Widget _buildProjectSummaryCard(ProposalDetailModel detail) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PROJECT',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    detail.serviceType.isNotEmpty
                        ? detail.serviceType
                        : 'Office Deep Cleaning',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  children: [
                    Text(
                      '100%',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF15803D),
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Upfront',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF15803D),
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'PROVIDER',
            style: GoogleFonts.poppins(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: detail.providerLogoUrl.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.network(
                          detail.providerLogoUrl,
                          fit: BoxFit.cover,
                        ),
                      )
                    : const Icon(
                        Icons.business,
                        color: Color(0xFF64748B),
                        size: 14,
                      ),
              ),
              const SizedBox(width: 8),
              Text(
                detail.providerName,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(color: Color(0xFFE2E8F0), height: 1),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Amount Due',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF64748B),
                ),
              ),
              Text(
                '\$${detail.totalAmount.toStringAsFixed(2)}',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F766E),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSavedCardTile() {
    final isSelected = _selectedMethod == 'visa';
    return GestureDetector(
      onTap: () => setState(() => _selectedMethod = 'visa'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF0F766E)
                : const Color(0xFFE2E8F0),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Center(
                child: Text(
                  'VISA',
                  style: TextStyle(
                    fontFamily: 'Arial',
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    color: Colors.white,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Visa Platinum',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '•••• •••• 4587 • Exp: 08/29',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            isSelected
                ? Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF0F766E),
                        width: isSelected ? 6 : 1.5,
                      ),
                    ),
                  )
                : const Icon(
                    Icons.chevron_right,
                    color: Color(0xFF94A3B8),
                    size: 20,
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethodTile({
    required String id,
    required String title,
    String? subtitle,
    required IconData iconData,
  }) {
    final isSelected = _selectedMethod == id;
    return GestureDetector(
      onTap: () => setState(() => _selectedMethod = id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF0F766E)
                : const Color(0xFFE2E8F0),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconData == Icons.apple
                    ? Colors.black
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                iconData,
                color: iconData == Icons.apple
                    ? Colors.white
                    : const Color(0xFF475569),
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF64748B),
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            isSelected
                ? Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF0F766E),
                        width: isSelected ? 6 : 1.5,
                      ),
                    ),
                  )
                : const Icon(
                    Icons.chevron_right,
                    color: Color(0xFF94A3B8),
                    size: 20,
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecurePaymentCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2FF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  color: Color(0xFF0F766E),
                  size: 16,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Builder(
                      builder: (context) {
                        final isDom =
                            widget.draft?.isDomestic ??
                            Provider.of<ProfileProvider?>(
                              context,
                            )?.isDomestic ??
                            false;
                        return Text(
                          isDom
                              ? 'Secure Payment\nProtection'
                              : 'Secure Business\nPayment',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1E293B),
                            height: 1.3,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Your transaction is encrypted and\nprivate.',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: Color(0xFFE2E8F0), height: 1),
          const SizedBox(height: 16),
          _buildCheckRow('256-bit SSL Encryption'),
          const SizedBox(height: 8),
          _buildCheckRow('PCI DSS Compliant'),
          const SizedBox(height: 8),
          _buildCheckRow('Secure Payment Processing'),
        ],
      ),
    );
  }

  Widget _buildCheckRow(String text) {
    return Row(
      children: [
        const Icon(
          Icons.check_circle_outline,
          color: Color(0xFF0F766E),
          size: 14,
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF475569),
          ),
        ),
      ],
    );
  }

  Widget _buildTermsSection() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: Checkbox(
            value: _agreedToTerms,
            onChanged: (val) {
              setState(() {
                _agreedToTerms = val ?? false;
              });
            },
            activeColor: const Color(0xFF0F766E),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
            side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w400,
                color: const Color(0xFF64748B),
                height: 1.5,
              ),
              children: [
                const TextSpan(text: 'I agree to the '),
                TextSpan(
                  text: 'Fixora payment policy',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F766E),
                  ),
                ),
                const TextSpan(
                  text: ' and authorize this payment for the amount shown.',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomButtonSection(
    BuildContext context,
    ProposalDetailModel detail,
  ) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: ResponsiveHelper.constrainedCentered(
          maxWidth: ResponsiveHelper.kMaxFormWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildContinueButton(context, detail),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Text(
                  'Cancel Payment',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContinueButton(
    BuildContext context,
    ProposalDetailModel detail,
  ) {
    final isEnabled = _selectedMethod
        .isNotEmpty; // Assuming terms don't disable button per prompt, but if they should, add `&& _agreedToTerms`

    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        color: isEnabled ? const Color(0xFF0F766E) : const Color(0xFFCBD5E1),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: isEnabled
              ? () {
                  if (_selectedMethod == 'visa') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ChangeNotifierProvider(
                          create: (_) => PaymentProvider(
                            PaymentRepository(PaymentService()),
                          ),
                          child: SavedCardPaymentScreen(
                            proposalId: widget.proposalId,
                            requiresAdvancePayment:
                                widget.requiresAdvancePayment,
                          ),
                        ),
                      ),
                    );
                  } else if (_selectedMethod == 'card') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ChangeNotifierProvider(
                          create: (_) => PaymentProvider(
                            PaymentRepository(PaymentService()),
                          ),
                          child: CreditCardPaymentScreen(
                            proposalId: widget.proposalId,
                            requiresAdvancePayment:
                                widget.requiresAdvancePayment,
                          ),
                        ),
                      ),
                    );
                  } else if (_selectedMethod == 'apple_pay') {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Apple Pay payment will be implemented later.',
                        ),
                      ),
                    );
                  } else if (_selectedMethod == 'bank') {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Bank Transfer payment will be implemented later.',
                        ),
                      ),
                    );
                  }
                }
              : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    'Continue to Pay \$${detail.totalAmount.toStringAsFixed(0)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward, color: Colors.white, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickFixScaffold(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Color(0xFF0F766E),
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Booking Confirmation',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0F766E),
          ),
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
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ResponsiveHelper.constrainedCentered(
            maxWidth: ResponsiveHelper.kMaxFormWidth,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildQuickFixPaymentGatewaySection(),
                  const SizedBox(height: 24),
                  _buildQuickFixBottomButton(),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickFixPaymentGatewaySection() {
    bool isDomestic = widget.draft?.isDomestic ?? true;
    try {
      final profileProvider = Provider.of<ProfileProvider?>(
        context,
        listen: false,
      );
      if (profileProvider != null) {
        isDomestic = profileProvider.isDomestic;
      }
    } catch (_) {}

    final domesticMethods = <DomesticPaymentMethodModel>[];
    if (isDomestic) {
      try {
        final prov = Provider.of<DomesticPaymentProvider>(context);
        domesticMethods.addAll(prov.paymentMethods);
      } catch (_) {}
    }

    final commercialMethods = <CommercialPaymentMethodModel>[];
    if (!isDomestic) {
      try {
        final prov = Provider.of<CommercialPaymentProvider>(context);
        commercialMethods.addAll(prov.paymentMethods);
      } catch (_) {}
    }

    final hasSavedMethods = isDomestic
        ? domesticMethods.isNotEmpty
        : commercialMethods.isNotEmpty;

    if (_selectedPaymentMethodId == null) {
      if (hasSavedMethods) {
        _selectedPaymentMethodId = isDomestic
            ? domesticMethods.first.id
            : commercialMethods.first.id;
      } else {
        _selectedPaymentMethodId = 'new_card';
      }
    }

    final subtotal = widget.draft!.quickFixSubtotal;
    final items = widget.draft!.selectedQuickFixServices;
    final primaryCurrency = items.isNotEmpty ? items.first.currency : 'GBP';
    final formattedTotal = QuickFixServiceModel.formatPrice(
      subtotal,
      primaryCurrency,
    );
    final currencySymbol = QuickFixServiceModel.getCurrencySymbol(
      primaryCurrency,
    );
    final displayTotal = (subtotal % 1 == 0)
        ? '$currencySymbol${subtotal.toInt()}'
        : formattedTotal;

    return Container(
      key: const ValueKey('quick_fix_payment_gateway_section'),
      width: double.infinity,
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F766E).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Center(
                  child: Icon(
                    Icons.lock_outline_rounded,
                    color: Color(0xFF0F766E),
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Payment Gateway',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Secure 256-bit encrypted checkout',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Instant',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF15803D),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: Color(0xFFE2E8F0), height: 1),
          const SizedBox(height: 16),

          // Quick Fix Order Summary
          Text(
            'QUICK FIX SUMMARY',
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF64748B),
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),
          if (items.isNotEmpty) ...[
            ...items.map((item) {
              final lineTotal = item.fixedUnitPrice * item.quantity;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${item.name} × ${item.quantity}',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: const Color(0xFF334155),
                        ),
                      ),
                    ),
                    Text(
                      QuickFixServiceModel.formatPrice(
                        lineTotal,
                        item.currency,
                      ),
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
          ] else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Quick Fix Maintenance',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: const Color(0xFF334155),
                  ),
                ),
                Text(
                  displayTotal,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Amount Due',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                Text(
                  displayTotal,
                  style: GoogleFonts.poppins(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF005C55),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Divider(color: Color(0xFFE2E8F0), height: 1),
          const SizedBox(height: 16),

          // Payment Method Selection (Domestic vs Commercial separation)
          Text(
            'PAYMENT METHOD',
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF64748B),
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),

          if (isDomestic && domesticMethods.isNotEmpty) ...[
            ...domesticMethods.map((m) {
              final isSelected = _selectedPaymentMethodId == m.id;
              return GestureDetector(
                onTap: () => setState(() => _selectedPaymentMethodId = m.id),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFF0FDFA) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF0F766E)
                          : const Color(0xFFE2E8F0),
                      width: isSelected ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isSelected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: isSelected
                            ? const Color(0xFF0F766E)
                            : const Color(0xFF94A3B8),
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          m.cardBrand.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.maskedCardNumber,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            if (m.expiry.isNotEmpty)
                              Text(
                                'Expires ${m.expiry}',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (m.isDefault)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Default',
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: const Color(0xFF475569),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),
          ],

          if (!isDomestic && commercialMethods.isNotEmpty) ...[
            ...commercialMethods.map((m) {
              final isSelected = _selectedPaymentMethodId == m.id;
              return GestureDetector(
                onTap: () => setState(() => _selectedPaymentMethodId = m.id),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFF0FDFA) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF0F766E)
                          : const Color(0xFFE2E8F0),
                      width: isSelected ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isSelected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: isSelected
                            ? const Color(0xFF0F766E)
                            : const Color(0xFF94A3B8),
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          m.brand.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.maskedNumber,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              'Expires ${m.expiry}',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (m.isDefault)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Default',
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: const Color(0xFF475569),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),
          ],

          // Option: New Card
          GestureDetector(
            onTap: () => setState(() => _selectedPaymentMethodId = 'new_card'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: _selectedPaymentMethodId == 'new_card'
                    ? const Color(0xFFF0FDFA)
                    : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _selectedPaymentMethodId == 'new_card'
                      ? const Color(0xFF0F766E)
                      : const Color(0xFFE2E8F0),
                  width: _selectedPaymentMethodId == 'new_card' ? 1.5 : 1.0,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _selectedPaymentMethodId == 'new_card'
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: _selectedPaymentMethodId == 'new_card'
                        ? const Color(0xFF0F766E)
                        : const Color(0xFF94A3B8),
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  const Icon(
                    Icons.credit_card_outlined,
                    color: Color(0xFF0F766E),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    hasSavedMethods
                        ? 'Use Another Card'
                        : 'Credit or Debit Card',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_selectedPaymentMethodId == 'new_card') ...[
            const SizedBox(height: 16),
            TextField(
              controller: _cardHolderController,
              decoration: InputDecoration(
                labelText: 'Cardholder Name',
                labelStyle: GoogleFonts.poppins(
                  fontSize: 13,
                  color: const Color(0xFF64748B),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: Color(0xFF0F766E),
                    width: 1.5,
                  ),
                ),
              ),
              style: GoogleFonts.poppins(fontSize: 13),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _cardNumberController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Card Number',
                hintText: '4242 •••• •••• 4242',
                labelStyle: GoogleFonts.poppins(
                  fontSize: 13,
                  color: const Color(0xFF64748B),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                prefixIcon: const Icon(
                  Icons.credit_card,
                  size: 20,
                  color: Color(0xFF64748B),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: Color(0xFF0F766E),
                    width: 1.5,
                  ),
                ),
              ),
              style: GoogleFonts.poppins(fontSize: 13),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _expiryController,
                    keyboardType: TextInputType.datetime,
                    decoration: InputDecoration(
                      labelText: 'Expiry Date',
                      hintText: 'MM/YY',
                      labelStyle: GoogleFonts.poppins(
                        fontSize: 13,
                        color: const Color(0xFF64748B),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: Color(0xFF0F766E),
                          width: 1.5,
                        ),
                      ),
                    ),
                    style: GoogleFonts.poppins(fontSize: 13),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _cvvController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'CVV',
                      hintText: '•••',
                      labelStyle: GoogleFonts.poppins(
                        fontSize: 13,
                        color: const Color(0xFF64748B),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: Color(0xFF0F766E),
                          width: 1.5,
                        ),
                      ),
                    ),
                    style: GoogleFonts.poppins(fontSize: 13),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),

          // Escrow Notice
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  size: 18,
                  color: Color(0xFF16A34A),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Fixora Escrow Guarantee: Payment is released to provider only after you confirm service satisfaction.',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF15803D),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickFixBottomButton() {
    final subtotal = widget.draft!.quickFixSubtotal;
    final primaryCurrency = widget.draft!.selectedQuickFixServices.isNotEmpty
        ? widget.draft!.selectedQuickFixServices.first.currency
        : 'GBP';
    final formattedTotal = QuickFixServiceModel.formatPrice(
      subtotal,
      primaryCurrency,
    );
    final currencySymbol = QuickFixServiceModel.getCurrencySymbol(
      primaryCurrency,
    );
    final displayTotal = (subtotal % 1 == 0)
        ? '$currencySymbol${subtotal.toInt()}'
        : formattedTotal;

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : _processQuickFixPayment,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF005C55),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              elevation: 0,
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(
                    'Pay $displayTotal & Confirm Booking',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Text(
            'Cancel Payment',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF64748B),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _processQuickFixPayment() async {
    if (_isSubmitting) return;

    if (_selectedPaymentMethodId == 'new_card') {
      final cardNum = _cardNumberController.text.trim().replaceAll(' ', '');
      if (cardNum.length < 15) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid card number.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      if (_cardHolderController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter the cardholder name.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      if (_expiryController.text.trim().isEmpty ||
          !_expiryController.text.contains('/')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid expiry date (MM/YY).'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      if (_cvvController.text.trim().length < 3) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid CVV (3-4 digits).'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      PaymentProvider? paymentProvider;
      try {
        paymentProvider = Provider.of<PaymentProvider>(context, listen: false);
      } catch (_) {}
      paymentProvider ??= PaymentProvider(PaymentRepository(PaymentService()));

      final paymentSuccess = await paymentProvider.processPayment();
      if (!mounted) return;

      if (!paymentSuccess) {
        setState(() => _isSubmitting = false);
        final error =
            paymentProvider.error ??
            'Payment processing failed. Please try again.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: Colors.red),
        );
        return;
      }

      // Submit project request to finalize booking
      if (widget.draft?.projectRequestId != null &&
          widget.draft!.projectRequestId!.isNotEmpty) {
        final submitProvider = Provider.of<SubmitProvider>(
          context,
          listen: false,
        );
        final requestNumber = await submitProvider.submitProject(
          widget.draft!.projectRequestId!,
        );

        if (!mounted) return;

        if (requestNumber == null || requestNumber.isEmpty) {
          setState(() => _isSubmitting = false);
          final error =
              submitProvider.errorMessage ??
              'Submission failed. Please try again.';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error), backgroundColor: Colors.red),
          );
          return;
        }

        widget.draft!.requestNumber = requestNumber;

        try {
          Provider.of<RfqListProvider>(
            context,
            listen: false,
          ).fetchRfqs(force: true);
        } catch (_) {}

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => RfqSubmittedScreen(draft: widget.draft!),
          ),
        );
      }
    } catch (e) {
      debugPrint('Quick Fix Payment error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }
}
