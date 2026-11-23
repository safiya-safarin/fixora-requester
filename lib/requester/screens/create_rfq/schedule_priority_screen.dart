import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../shared/constants/app_colors.dart';
import '../../models/rfq_draft.dart';
import '../../models/schedule_request_model.dart';
import '../../providers/schedule_provider.dart';
import '../../widgets/create_rfq/rfq_step_header_widget.dart';
import '../../widgets/create_rfq/teal_time_wheel_picker.dart';
import '../payment/choose_payment_method_screen.dart';
import 'attachments_screen.dart';

class SchedulePriorityScreen extends StatefulWidget {
  final RfqDraft draft;

  const SchedulePriorityScreen({super.key, required this.draft});

  @override
  State<SchedulePriorityScreen> createState() => _SchedulePriorityScreenState();
}

class _SchedulePriorityScreenState extends State<SchedulePriorityScreen> {
  DateTime? _selectedDate;
  late String _selectedTime;
  String _selectedPriority = 'High';
  bool _canReschedule = true;
  String _selectedDuration = 'Half Day';
  bool _dateError = false;

  final GlobalKey _dateKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _selectedDate =
        widget.draft.serviceDate ?? DateTime.now().add(const Duration(days: 1));
    if (widget.draft.serviceTime != null &&
        widget.draft.serviceTime!.trim().isNotEmpty) {
      _selectedTime = widget.draft.serviceTime!;
    } else {
      _selectedTime = DateFormat('hh:mm a').format(DateTime.now());
    }
    if (widget.draft.requestPriority != null) {
      _selectedPriority = widget.draft.requestPriority!;
    }
    _canReschedule = widget.draft.canBeRescheduled;
    if (widget.draft.estimatedDuration != null) {
      _selectedDuration = widget.draft.estimatedDuration!;
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateError = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: const RfqStepHeaderWidget(
        title: 'Schedule',
        stepText: 'STEP 4 OF 6',
        currentStep: 4,
        titleColor: Color(0xFF005C55),
        showNotificationIcon: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Preferred Service Date Card
              Container(
                key: _dateKey,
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
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 18,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Preferred Service Date',
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    InkWell(
                      onTap: () => _selectDate(context),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 52,
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.centerLeft,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _dateError
                                ? Colors.red
                                : const Color(0xFFCBD5E1),
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          _selectedDate == null
                              ? 'Select date'
                              : DateFormat('MM/dd/yyyy').format(_selectedDate!),
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: _selectedDate == null
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF0F172A),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Schedule Flexibility Card
              Container(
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
                    Text(
                      'Schedule Flexibility',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Allowing flexible scheduling may result in more competitive quotations.',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF64748B),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Transform.scale(
                          scale: 0.85,
                          child: Switch(
                            value: _canReschedule,
                            activeThumbColor: Colors.white,
                            activeTrackColor: const Color(0xFF005C55),
                            inactiveThumbColor: Colors.white,
                            inactiveTrackColor: const Color(0xFFCBD5E1),
                            onChanged: (val) {
                              setState(() {
                                _canReschedule = val;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Can be rescheduled',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Large Teal Time Picker Panel (Matching Reference UI)
              TealTimeWheelPicker(
                initialTime: _selectedTime,
                onTimeChanged: (formattedTime) {
                  setState(() {
                    _selectedTime = formattedTime;
                  });
                },
              ),
              const SizedBox(height: 28),

              // Bottom Continue Button (Full-width teal rounded button)
              Consumer<ScheduleProvider>(
                builder: (context, provider, child) {
                  return SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: provider.isLoading
                          ? null
                          : () async {
                              if (_selectedDate == null) {
                                setState(() {
                                  _dateError = true;
                                });
                                if (_dateKey.currentContext != null) {
                                  Scrollable.ensureVisible(
                                    _dateKey.currentContext!,
                                    duration: const Duration(milliseconds: 350),
                                    curve: Curves.easeInOut,
                                    alignment: 0.1,
                                  );
                                }
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Please select a preferred service date.',
                                    ),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                                return;
                              }

                              if (widget.draft.projectRequestId == null ||
                                  widget.draft.projectRequestId!.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Invalid project request. Please restart the request flow.',
                                    ),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                                return;
                              }

                              final backendServiceTime =
                                  ScheduleRequestModel.mapTimeToBackendSlot(
                                    _selectedTime,
                                  );

                              final request = ScheduleRequestModel(
                                preferredDate: DateFormat(
                                  'yyyy-MM-dd',
                                ).format(_selectedDate!),
                                serviceTime: backendServiceTime,
                                flexibleSchedule: _canReschedule,
                                estimatedDuration: _selectedDuration,
                              );

                              final success = await provider.updateSchedule(
                                widget.draft.projectRequestId!,
                                request,
                              );

                              if (!context.mounted) return;

                              if (success) {
                                widget.draft.serviceDate = _selectedDate;
                                widget.draft.serviceTime = _selectedTime;
                                widget.draft.requestPriority =
                                    _selectedPriority;
                                widget.draft.canBeRescheduled = _canReschedule;
                                widget.draft.estimatedDuration =
                                    _selectedDuration;

                                if (widget.draft.isQuickFix) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ChoosePaymentMethodScreen(
                                        proposalId:
                                            widget.draft.projectRequestId ?? '',
                                        requiresAdvancePayment: false,
                                        draft: widget.draft,
                                      ),
                                    ),
                                  );
                                } else {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => AttachmentsScreen(
                                        draft: widget.draft,
                                      ),
                                    ),
                                  );
                                }
                              } else {
                                final error =
                                    provider.errorMessage ??
                                    'Failed to save schedule. Please try again.';
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(error),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF005C55),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        elevation: 0,
                      ),
                      child: provider.isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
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
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
