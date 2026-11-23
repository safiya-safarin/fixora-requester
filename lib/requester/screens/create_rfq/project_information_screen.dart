import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../shared/constants/app_colors.dart';
import '../../widgets/create_rfq/rfq_step_header_widget.dart';
import '../../widgets/create_rfq/priority_selector_widget.dart';
import '../../widgets/create_rfq/information_card_widget.dart';
import '../../models/rfq_draft.dart';
import '../../../shared/utils/response_time_helper.dart';
import 'package:provider/provider.dart';
import '../../models/project_request_model.dart';
import '../../providers/project_request_provider.dart';
import '../../../shared/utils/shared_preferences_helper.dart';
import 'service_location_screen.dart';

class ProjectInformationScreen extends StatefulWidget {
  final RfqDraft draft;

  const ProjectInformationScreen({super.key, required this.draft});

  @override
  State<ProjectInformationScreen> createState() =>
      _ProjectInformationScreenState();
}

class _ProjectInformationScreenState extends State<ProjectInformationScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final GlobalKey _titleKey = GlobalKey();
  final GlobalKey _descKey = GlobalKey();

  String _selectedPriority = 'High';

  String? _titleError;
  String? _descError;

  bool _validateFields() {
    bool isValid = true;
    setState(() {
      _titleError = null;
      _descError = null;

      if (_titleController.text.trim().isEmpty) {
        _titleError = 'Project Title is required';
        isValid = false;
      }

      if (_descController.text.trim().isEmpty ||
          _descController.text.trim().length < 3) {
        _descError = 'Please provide a meaningful description';
        isValid = false;
      }
    });

    if (!isValid) {
      GlobalKey? firstInvalidKey = _titleError != null ? _titleKey : _descKey;
      if (firstInvalidKey.currentContext != null) {
        Scrollable.ensureVisible(
          firstInvalidKey.currentContext!,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
          alignment: 0.1,
        );
      }
    }

    return isValid;
  }

  @override
  void initState() {
    super.initState();
    _resolveAccountType();
    final initialTitle =
        (widget.draft.projectTitle != null &&
            widget.draft.projectTitle!.trim().isNotEmpty)
        ? widget.draft.projectTitle!
        : (widget.draft.selectedCategory?.name ?? '');
    _titleController.text = initialTitle;
    _descController.text = widget.draft.projectDescription ?? '';
    if (widget.draft.priorityLevel != null) {
      _selectedPriority = widget.draft.priorityLevel!;
    }

    _titleController.addListener(() {
      if (_titleError != null && _titleController.text.trim().isNotEmpty) {
        setState(() {
          _titleError = null;
        });
      }
    });

    _descController.addListener(() {
      if (_descError != null && _descController.text.trim().length >= 3) {
        setState(() {
          _descError = null;
        });
      }
    });
  }

  Future<void> _resolveAccountType() async {
    if (widget.draft.accountType == null || widget.draft.accountType!.isEmpty) {
      final isDom = await SharedPreferencesHelper.isDomesticUser();
      final accType =
          await SharedPreferencesHelper.getAccountType() ??
          (isDom ? 'Home' : 'Commercial');
      if (mounted) {
        setState(() {
          widget.draft.isDomestic = isDom;
          widget.draft.accountType = accType;
        });
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: const Color(0xFF1F2937),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Scaffold(
        backgroundColor: Colors
            .grey[50], // Slightly off-white background as per typical modern design
        appBar: const RfqStepHeaderWidget(
          title: 'Project Information',
          stepText: 'Step 2 of 6',
          currentStep: 2,
          showNotificationIcon: false,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 24.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Project Details Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFFE6EDF8)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 20.0),
                          child: Text(
                            'Project Details',
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF1F2937),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: RichText(
                            text: TextSpan(
                              text: 'Project Title ',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF374151),
                              ),
                              children: [
                                TextSpan(
                                  text: '*',
                                  style: GoogleFonts.poppins(color: Colors.red),
                                ),
                              ],
                            ),
                          ),
                        ),
                        KeyedSubtree(
                          key: _titleKey,
                          child: TextFormField(
                            controller: _titleController,
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              color: Colors.black87,
                            ),
                            decoration: InputDecoration(
                              hintText: widget.draft.isDomestic
                                  ? 'e.g. Living Room AC Repair'
                                  : 'e.g. Office Deep Cleaning – Building A',
                              errorText: _titleError,
                              hintStyle: GoogleFonts.poppins(
                                color: const Color(0xFF6B7280),
                                fontSize: 16,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 16,
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(
                                  color: Color(0xFFD9E4F5),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(
                                  color: AppColors.primary,
                                  width: 1.5,
                                ),
                              ),
                              errorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(color: Colors.red),
                              ),
                              focusedErrorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(
                                  color: Colors.red,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: RichText(
                            text: TextSpan(
                              text: 'Project Description ',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF374151),
                              ),
                              children: [
                                TextSpan(
                                  text: '*',
                                  style: GoogleFonts.poppins(color: Colors.red),
                                ),
                              ],
                            ),
                          ),
                        ),
                        KeyedSubtree(
                          key: _descKey,
                          child: TextFormField(
                            controller: _descController,
                            minLines: 4,
                            maxLines: 6,
                            textAlignVertical: TextAlignVertical.top,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                            decoration: InputDecoration(
                              hintText:
                                  'Describe the work required,\nareas to be serviced,\nspecial instructions and expected outcome.',
                              errorText: _descError,
                              hintStyle: GoogleFonts.poppins(
                                color: const Color(0xFF6B7280),
                                fontSize: 14,
                              ),
                              contentPadding: const EdgeInsets.all(16),
                              filled: true,
                              fillColor: Colors.white,
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(
                                  color: Color(0xFFD9E4F5),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(
                                  color: AppColors.primary,
                                  width: 1.5,
                                ),
                              ),
                              errorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(color: Colors.red),
                              ),
                              focusedErrorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(
                                  color: Colors.red,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Priority Level Card
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionTitle('Priority Level'),
                        PrioritySelectorWidget(
                          selectedPriority: _selectedPriority,
                          onPriorityChanged: (val) {
                            setState(() {
                              _selectedPriority = val;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Current Request Scope Card
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CURRENT REQUEST SCOPE',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[500],
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child:
                                    widget
                                            .draft
                                            .selectedCategory!
                                            .icon
                                            .isNotEmpty &&
                                        widget.draft.selectedCategory!.icon
                                            .endsWith('.svg')
                                    ? SvgPicture.asset(
                                        widget.draft.selectedCategory!.icon,
                                        width: 20,
                                        height: 20,
                                        colorFilter: const ColorFilter.mode(
                                          AppColors.primary,
                                          BlendMode.srcIn,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.handyman_outlined,
                                        color: AppColors.primary,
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
                                    'Service',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  Text(
                                    '${widget.draft.selectedCategory!.name} Services',
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Request Type',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                Text(
                                  widget.draft.requestTypeLabel,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'Provider Response',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                Container(
                                  margin: const EdgeInsets.only(top: 2),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.blue[50],
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    EstimatedResponseHelper.getEstimatedResponseTime(
                                      _selectedPriority,
                                    ),
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue[700],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Information Card
                  const InformationCardWidget(
                    text:
                        'Provide clear project details to help providers submit accurate quotations.',
                  ),
                  const SizedBox(height: 24),

                  // Continue Button placed naturally AFTER content
                  Consumer<ProjectRequestProvider>(
                    builder: (context, provider, child) {
                      return SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: provider.isLoading
                              ? null
                              : () async {
                                  if (!_validateFields()) return;

                                  final request = ProjectRequestModel(
                                    categoryId:
                                        widget.draft.selectedCategory?.id ?? '',
                                    title: _titleController.text.trim(),
                                    description: _descController.text.trim(),
                                    priority: _selectedPriority,
                                  );

                                  final requestId = await provider
                                      .submitRequest(request);

                                  if (requestId != null) {
                                    debugPrint(
                                      'PROJECT REQUEST CREATED: $requestId',
                                    );
                                    widget.draft.projectTitle = _titleController
                                        .text
                                        .trim();
                                    widget.draft.projectDescription =
                                        _descController.text.trim();
                                    widget.draft.priorityLevel =
                                        _selectedPriority;
                                    widget.draft.projectRequestId = requestId;

                                    if (context.mounted) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ServiceLocationScreen(
                                            draft: widget.draft,
                                          ),
                                        ),
                                      );
                                    }
                                  } else if (provider.errorMessage != null &&
                                      context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(provider.errorMessage!),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            disabledBackgroundColor: Colors.grey[300],
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: provider.isLoading
                              ? const SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : Text(
                                  'Continue',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
