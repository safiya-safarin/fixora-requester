import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/rfq_draft.dart';
import '../../providers/submit_provider.dart';
import '../../providers/rfq_list_provider.dart';
import '../home/requester_home_screen.dart';

class RfqSubmittedScreen extends StatefulWidget {
  final RfqDraft draft;

  const RfqSubmittedScreen({super.key, required this.draft});

  @override
  State<RfqSubmittedScreen> createState() => _RfqSubmittedScreenState();
}

class _RfqSubmittedScreenState extends State<RfqSubmittedScreen>
    with TickerProviderStateMixin {
  late AnimationController _mainController;
  late AnimationController _pulseController;

  bool _isExiting = false;
  bool _hasStartedAnimation = false;

  late Animation<double> _circleScaleAnim;
  late Animation<double> _circleFadeAnim;
  late Animation<double> _checkScaleAnim;
  late Animation<double> _checkFadeAnim;
  late Animation<double> _glowFadeAnim;

  late Animation<double> _pulseAnim;

  // Staggered cards
  late Animation<double> _titleFade;
  late Animation<Offset> _titleSlide;
  late Animation<double> _card2Fade;
  late Animation<Offset> _card2Slide;
  late Animation<double> _card3Fade;
  late Animation<Offset> _card3Slide;
  late Animation<double> _card4Fade;
  late Animation<Offset> _card4Slide;
  late Animation<double> _buttonsFade;
  late Animation<Offset> _buttonsSlide;

  @override
  void initState() {
    super.initState();
    // 1520ms total duration for main sequence
    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1520),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    // Circle (0 to 700ms)
    _circleScaleAnim = Tween<double>(begin: 0.2, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.0, 700 / 1520, curve: Curves.easeOutBack),
      ),
    );
    _circleFadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.0, 700 / 1520, curve: Curves.easeIn),
      ),
    );
    _glowFadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.0, 700 / 1520, curve: Curves.easeIn),
      ),
    );

    // Check Icon (250ms to 600ms)
    _checkScaleAnim = Tween<double>(begin: 0.2, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(250 / 1520, 600 / 1520, curve: Curves.easeOut),
      ),
    );
    _checkFadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(250 / 1520, 600 / 1520, curve: Curves.easeOut),
      ),
    );

    // Pulse (1200ms)
    _pulseAnim = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: 1.05,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.05,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeIn)),
        weight: 50,
      ),
    ]).animate(_pulseController);

    // Cards (duration 400ms, easeOutCubic)
    Animation<double> buildFade(int startDelay) {
      return Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _mainController,
          curve: Interval(
            (700 + startDelay) / 1520,
            (700 + startDelay + 400) / 1520,
            curve: Curves.easeOutCubic,
          ),
        ),
      );
    }

    Animation<Offset> buildSlide(int startDelay) {
      return Tween<Offset>(
        begin: const Offset(0, 0.08),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: _mainController,
          curve: Interval(
            (700 + startDelay) / 1520,
            (700 + startDelay + 400) / 1520,
            curve: Curves.easeOutCubic,
          ),
        ),
      );
    }

    _titleFade = buildFade(20);
    _titleSlide = buildSlide(20);

    _card2Fade = buildFade(180);
    _card2Slide = buildSlide(180);

    _card3Fade = buildFade(260);
    _card3Slide = buildSlide(260);

    _card4Fade = buildFade(340);
    _card4Slide = buildSlide(340);

    _buttonsFade = buildFade(420);
    _buttonsSlide = buildSlide(420);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.draft.requestNumber != null &&
          widget.draft.requestNumber!.isNotEmpty) {
        _startAnimations();
      } else {
        _submitRfq();
      }
    });
  }

  Future<void> _submitRfq() async {
    final provider = context.read<SubmitProvider>();
    final projectId = widget.draft.projectRequestId;

    if (projectId != null && projectId.isNotEmpty) {
      final requestNumber = await provider.submitProject(projectId);
      if (requestNumber != null && mounted) {
        try {
          context.read<RfqListProvider>().fetchRfqs(force: true);
        } catch (_) {}
        setState(() {
          widget.draft.requestNumber = requestNumber;
        });
        _startAnimations();
      }
    }
  }

  void _startAnimations() {
    if (_hasStartedAnimation) return;
    _hasStartedAnimation = true;
    _mainController.forward();

    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) {
        _playPulseTwice();
      }
    });
  }

  void _playPulseTwice() async {
    for (int i = 0; i < 2; i++) {
      if (!mounted) break;
      await _pulseController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _mainController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _handleExit(VoidCallback navigate) async {
    setState(() {
      _isExiting = true;
    });
    await Future.delayed(const Duration(milliseconds: 250));
    if (mounted) navigate();
  }

  Widget _buildAppBar() {
    return Container(
      height: 56,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.close, color: Color(0xFF111827), size: 20),
            onPressed: () => _handleExit(() {
              Navigator.popUntil(context, (route) => route.isFirst);
            }),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          Text(
            'Job Submitted',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF111827),
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.help_outline,
              color: Color(0xFF111827),
              size: 20,
            ),
            onPressed: () {},
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    Widget valueWidget, {
    bool showDivider = true,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF6B7280),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: valueWidget,
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          const Divider(color: Color(0xFFE5E7EB), height: 1, thickness: 1),
      ],
    );
  }

  Widget _buildRequestDetailsCard() {
    final priority = (widget.draft.requestPriority?.isNotEmpty == true
        ? widget.draft.requestPriority!
        : (widget.draft.priorityLevel?.isNotEmpty == true
              ? widget.draft.priorityLevel!
              : 'High'));

    Color badgeBg;
    Color badgeText;
    switch (priority.toLowerCase()) {
      case 'low':
        badgeBg = const Color(0xFFDCFCE7);
        badgeText = const Color(0xFF16A34A);
        break;
      case 'medium':
        badgeBg = const Color(0xFFFEF3C7);
        badgeText = const Color(0xFFD97706);
        break;
      case 'emergency':
      case 'high':
      default:
        badgeBg = const Color(0xFFFEE2E2);
        badgeText = const Color(0xFFDC2626);
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text(
            'Request Details',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 8),
          _buildDetailRow(
            'Job ID',
            Text(
              widget.draft.requestNumber?.isNotEmpty == true
                  ? widget.draft.requestNumber!
                  : (widget.draft.projectRequestId?.isNotEmpty == true
                        ? widget.draft.projectRequestId!
                        : 'N/A'),
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF111827),
              ),
            ),
          ),
          _buildDetailRow(
            'Service',
            Text(
              widget.draft.selectedCategory?.name.isNotEmpty == true
                  ? widget.draft.selectedCategory!.name
                  : 'N/A',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF111827),
              ),
            ),
          ),
          _buildDetailRow(
            'Project',
            Text(
              widget.draft.projectTitle?.trim().isNotEmpty == true
                  ? widget.draft.projectTitle!
                  : 'N/A',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF111827),
              ),
            ),
          ),
          _buildDetailRow(
            'Submitted',
            Text(
              'Today • ${DateFormat('h:mm a').format(DateTime.now())}',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF111827),
              ),
            ),
          ),
          _buildDetailRow(
            'Priority',
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                priority.toUpperCase(),
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: badgeText,
                ),
              ),
            ),
            showDivider: false,
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildEstimatedResponseCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.access_time,
              color: Color(0xFF0F766E),
              size: 22,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ESTIMATED RESPONSE',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF6B7280),
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Within 24 Hours',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF111827),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineStep(
    String text, {
    bool isCompleted = false,
    bool isCurrent = false,
    bool isLast = false,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                if (isCompleted)
                  const Icon(
                    Icons.check_circle,
                    color: Color(0xFF0F766E),
                    size: 20,
                  )
                else if (isCurrent)
                  Container(
                    width: 20,
                    height: 20,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFDFF5F1),
                    ),
                    child: Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF0F766E),
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF9CA3AF),
                        width: 2,
                      ),
                      color: Colors.white,
                    ),
                  ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1,
                      color: const Color(0xFFE5E7EB),
                      margin: const EdgeInsets.symmetric(vertical: 4),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 28.0),
              child: Text(
                text,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: isCompleted || isCurrent
                      ? FontWeight.w500
                      : FontWeight.w400,
                  color: isCompleted || isCurrent
                      ? const Color(0xFF111827)
                      : const Color(0xFF6B7280),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWhatHappensNextCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'What Happens Next',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 24),
          _buildTimelineStep('Job Submitted', isCompleted: true),
          _buildTimelineStep('We are reviewing your request', isCurrent: true),
          _buildTimelineStep('Quotes will start arriving'),
          _buildTimelineStep('Award your preferred provider', isLast: true),
        ],
      ),
    );
  }

  Widget _buildSkeletonBox(double height) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
    );
  }

  Widget _buildLoadingState() {
    return SafeArea(
      child: Column(
        children: [
          _buildAppBar(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                children: [
                  const SizedBox(height: 32),
                  const CircularProgressIndicator(color: Color(0xFF0F766E)),
                  const SizedBox(height: 24),
                  Text(
                    'Submitting Request...',
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 32),
                  _buildSkeletonBox(350),
                  const SizedBox(height: 24),
                  _buildSkeletonBox(100),
                  const SizedBox(height: 24),
                  _buildSkeletonBox(280),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(SubmitProvider provider) {
    return SafeArea(
      child: Column(
        children: [
          _buildAppBar(),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 64,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Submission Failed',
                      style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      provider.errorMessage ?? 'An unknown error occurred.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: _submitRfq,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F766E),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        'Retry',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessState() {
    return SafeArea(
      child: Column(
        children: [
          _buildAppBar(),
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  children: [
                    const SizedBox(height: 24),
                    // Success Icon with Glow and Pulse
                    AnimatedBuilder(
                      animation: Listenable.merge([
                        _mainController,
                        _pulseController,
                      ]),
                      builder: (context, child) {
                        final currentScale =
                            _circleScaleAnim.value * _pulseAnim.value;
                        return Transform.scale(
                          scale: currentScale,
                          child: Opacity(
                            opacity: _circleFadeAnim.value,
                            child: Container(
                              width: 88,
                              height: 88,
                              decoration: BoxDecoration(
                                color: const Color(0xFFB7F28B),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFA3E635).withValues(
                                      alpha: 0.2 * _glowFadeAnim.value,
                                    ),
                                    blurRadius: 30,
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Transform.scale(
                                  scale: _checkScaleAnim.value,
                                  child: Opacity(
                                    opacity: _checkFadeAnim.value,
                                    child: const Icon(
                                      Icons.check,
                                      color: Color(0xFF365314),
                                      size: 42,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 32),

                    FadeTransition(
                      opacity: _titleFade,
                      child: SlideTransition(
                        position: _titleSlide,
                        child: Column(
                          children: [
                            Text(
                              'Job Submitted Successfully',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF111827),
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Your request has been securely submitted and is now being shared with verified service providers across the Fixora network.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                                color: const Color(0xFF4B5563),
                                height: 1.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    FadeTransition(
                      opacity: _card2Fade,
                      child: SlideTransition(
                        position: _card2Slide,
                        child: _buildRequestDetailsCard(),
                      ),
                    ),
                    const SizedBox(height: 24),

                    FadeTransition(
                      opacity: _card3Fade,
                      child: SlideTransition(
                        position: _card3Slide,
                        child: _buildEstimatedResponseCard(),
                      ),
                    ),
                    const SizedBox(height: 24),

                    FadeTransition(
                      opacity: _card4Fade,
                      child: SlideTransition(
                        position: _card4Slide,
                        child: _buildWhatHappensNextCard(),
                      ),
                    ),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
          ),

          // Bottom Buttons
          FadeTransition(
            opacity: _buttonsFade,
            child: SlideTransition(
              position: _buttonsSlide,
              child: Container(
                padding: const EdgeInsets.all(24.0),
                color: Colors.white,
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () => _handleExit(() {
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ServiceRequesterHomeScreen(
                                initialIndex: 1,
                                initialRfqFilter: 'Requests',
                              ),
                            ),
                            (route) => false,
                          );
                        }),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F766E),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(100),
                          ),
                        ),
                        child: Text(
                          'Go to My Requests',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: OutlinedButton(
                        onPressed: () => _handleExit(() {
                          Navigator.popUntil(context, (route) => route.isFirst);
                        }),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFFD1D5DB)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(100),
                          ),
                        ),
                        child: Text(
                          'Back to Dashboard',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF374151),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFBFC),
      body: AnimatedOpacity(
        opacity: _isExiting ? 0.0 : 1.0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        child: AnimatedScale(
          scale: _isExiting ? 0.98 : 1.0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          child: Consumer<SubmitProvider>(
            builder: (context, provider, child) {
              if (provider.isSubmitting) {
                return _buildLoadingState();
              } else if (provider.errorMessage != null &&
                  widget.draft.requestNumber == null) {
                return _buildErrorState(provider);
              } else {
                return _buildSuccessState();
              }
            },
          ),
        ),
      ),
    );
  }
}
