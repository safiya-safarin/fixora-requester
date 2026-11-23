import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../shared/constants/app_colors.dart';
import '../../models/site_visit_model.dart';
import '../../providers/site_visit_provider.dart';
import '../../../shared/services/notification_navigation_handler.dart';
import 'site_visit_success_screen.dart';

class SiteVisitSchedulingScreen extends StatefulWidget {
  final SiteVisitModel siteVisit;
  final DateTime? initialDateTime;

  const SiteVisitSchedulingScreen({
    super.key,
    required this.siteVisit,
    this.initialDateTime,
  });

  @override
  State<SiteVisitSchedulingScreen> createState() =>
      SiteVisitSchedulingScreenState();
}

class SiteVisitSchedulingScreenState extends State<SiteVisitSchedulingScreen> {
  late DateTime _displayedMonth;
  DateTime? _selectedDate;

  // Selected time components matching Panel 2 wheel design
  late int _selectedHour;
  late int _selectedMinute;
  late String _selectedPeriod;

  late final FixedExtentScrollController _hourController;
  late final FixedExtentScrollController _minuteController;
  late final FixedExtentScrollController _periodController;
  late final TextEditingController _descriptionController;

  Timer? _errorDismissTimer;
  String? _lastErrorMessage;

  late String _projectRequestId;

  @override
  void initState() {
    super.initState();
    _initDateTime();
    _descriptionController = TextEditingController(
      text: widget.siteVisit.description ?? widget.siteVisit.notes ?? '',
    );

    _hourController = FixedExtentScrollController(
      initialItem: (_selectedHour - 1).clamp(0, 11),
    );
    _minuteController = FixedExtentScrollController(
      initialItem: (_selectedMinute ~/ 5).clamp(0, 11),
    );
    _periodController = FixedExtentScrollController(
      initialItem: _selectedPeriod == 'PM' ? 1 : 0,
    );

    _projectRequestId = widget.siteVisit.projectRequestId;
    _resolveProjectIdIfNeeded();
  }

  @override
  void dispose() {
    _errorDismissTimer?.cancel();
    _errorDismissTimer = null;
    _descriptionController.dispose();
    _hourController.dispose();
    _minuteController.dispose();
    _periodController.dispose();
    super.dispose();
  }

  void _initDateTime() {
    final now = widget.initialDateTime ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _displayedMonth = DateTime(now.year, now.month);

    const int earliestAllowedHour = 9; // 9:00 AM
    const int latestAllowedHour = 18; // 6:00 PM (18:00)

    // Calculate minute rounded up to next 5-minute interval so wheel and state match
    int hour24 = now.hour;
    int minute = ((now.minute + 4) ~/ 5) * 5;
    if (minute >= 60) {
      minute = 0;
      hour24 += 1;
    }

    if (hour24 < earliestAllowedHour) {
      // Early morning before working hours -> earliest valid slot today (09:00 AM)
      _selectedDate = today;
      _selectedHour = earliestAllowedHour;
      _selectedMinute = 0;
      _selectedPeriod = 'AM';
    } else if (hour24 >= latestAllowedHour) {
      // Evening/night after working hours -> earliest valid slot tomorrow (09:00 AM)
      _selectedDate = today.add(const Duration(days: 1));
      _selectedHour = earliestAllowedHour;
      _selectedMinute = 0;
      _selectedPeriod = 'AM';
    } else {
      // Within allowed hours today
      _selectedDate = today;
      _selectedPeriod = hour24 >= 12 ? 'PM' : 'AM';
      _selectedHour = hour24 % 12 == 0 ? 12 : hour24 % 12;
      _selectedMinute = minute;
    }
  }

  bool _isHumanReadableId(String id) {
    final upper = id.toUpperCase().trim();
    return upper.startsWith('FXR-') ||
        upper.startsWith('#FXR-') ||
        upper.startsWith('RFQ-') ||
        upper.startsWith('#RFQ-') ||
        upper.startsWith('JOB-') ||
        upper.startsWith('#JOB-') ||
        upper.startsWith('COMM-') ||
        upper.startsWith('#COMM-');
  }

  Future<void> _resolveProjectIdIfNeeded() async {
    if (!_isHumanReadableId(_projectRequestId) ||
        RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(_projectRequestId)) {
      return;
    }
    final resolver =
        NotificationNavigationHandler.customProjectResolver ??
        NotificationNavigationHandler.defaultProjectResolver;
    try {
      final details = await resolver(_projectRequestId);
      if (details != null && mounted) {
        final resolvedId =
            details['_id']?.toString() ??
            details['id']?.toString() ??
            details['projectRequestId']?.toString() ??
            details['rfqId']?.toString();
        if (resolvedId != null &&
            RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(resolvedId)) {
          setState(() {
            _projectRequestId = resolvedId;
          });
        }
      }
    } catch (e) {
      debugPrint(
        'Error resolving project request ID in SiteVisitSchedulingScreen: $e',
      );
    }
  }

  String get formattedTimeSlot => _formattedTimeSlot;
  String get formattedVisitingTime24h => _formattedVisitingTime24h;
  DateTime? get selectedDate => _selectedDate;
  int get selectedHour => _selectedHour;
  int get selectedMinute => _selectedMinute;
  String get selectedPeriod => _selectedPeriod;
  TextEditingController get descriptionController => _descriptionController;
  Timer? get errorDismissTimer => _errorDismissTimer;

  String get _formattedTimeSlot {
    final minStr = _selectedMinute.toString().padLeft(2, '0');
    return '$_selectedHour:$minStr $_selectedPeriod';
  }

  String get _formattedVisitingTime24h {
    return SiteVisitModel.formatVisitingTime24h(
      _selectedHour,
      _selectedMinute,
      _selectedPeriod,
    );
  }

  bool _isPastDate(DateTime date) {
    final now = widget.initialDateTime ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return date.isBefore(today);
  }

  bool get _isSelectionValid {
    if (_selectedDate == null) return false;
    if (_isPastDate(_selectedDate!)) return false;
    final time = _formattedVisitingTime24h;
    final parts = time.split(':');
    if (parts.length != 2) return false;
    final hour = int.tryParse(parts[0]);
    final min = int.tryParse(parts[1]);
    if (hour == null || min == null) return false;
    if (hour < 0 || hour > 23 || min < 0 || min > 59) return false;

    // Allowed hours: 09:00 to 18:00
    if (hour < 9 || hour > 18 || (hour == 18 && min > 0)) {
      return false;
    }

    // Must not be in the past for today's date
    final now = widget.initialDateTime ?? DateTime.now();
    final isToday =
        _selectedDate!.year == now.year &&
        _selectedDate!.month == now.month &&
        _selectedDate!.day == now.day;
    if (isToday) {
      if (hour < now.hour || (hour == now.hour && min < now.minute)) {
        return false;
      }
    }

    return true;
  }

  void _previousMonth() {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month - 1,
      );
    });
  }

  void _nextMonth() {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + 1,
      );
    });
  }

  Future<void> _handleSubmit() async {
    if (context.read<SiteVisitProvider>().isSubmitting) return;

    if (!_isSelectionValid) {
      String validationMsg = 'Please select a valid visit date and time.';
      final time = _formattedVisitingTime24h;
      final parts = time.split(':');
      if (parts.length == 2) {
        final hour = int.tryParse(parts[0]);
        final min = int.tryParse(parts[1]);
        if (hour != null && min != null) {
          if (hour < 9 || hour > 18 || (hour == 18 && min > 0)) {
            validationMsg =
                'Please select a time between 09:00 AM and 06:00 PM.';
          } else if (_selectedDate != null) {
            final now = widget.initialDateTime ?? DateTime.now();
            final isToday =
                _selectedDate!.year == now.year &&
                _selectedDate!.month == now.month &&
                _selectedDate!.day == now.day;
            if (isToday &&
                (hour < now.hour || (hour == now.hour && min < now.minute))) {
              validationMsg = 'Please select a future time slot.';
            }
          }
        }
      }
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(validationMsg),
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }

    // Dismiss previous temporary error if any before starting new submit
    _errorDismissTimer?.cancel();
    _errorDismissTimer = null;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    context.read<SiteVisitProvider>().clearError();

    // Resolve project request ID if still human-readable
    if (_isHumanReadableId(_projectRequestId) &&
        !RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(_projectRequestId)) {
      final resolver =
          NotificationNavigationHandler.customProjectResolver ??
          NotificationNavigationHandler.defaultProjectResolver;
      try {
        final details = await resolver(_projectRequestId);
        final resolvedId =
            details?['_id']?.toString() ??
            details?['id']?.toString() ??
            details?['projectRequestId']?.toString() ??
            details?['rfqId']?.toString();
        if (resolvedId != null &&
            RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(resolvedId)) {
          _projectRequestId = resolvedId;
        }
      } catch (e) {
        debugPrint('Error resolving project request ID during submit: $e');
      }

      if (!mounted) return;

      if (_isHumanReadableId(_projectRequestId) &&
          !RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(_projectRequestId)) {
        _showTemporaryError(
          'Could not resolve project request details for $_projectRequestId.',
          allowRetry: true,
        );
        return;
      }
    }

    final provider = context.read<SiteVisitProvider>();
    final enteredDescription = _descriptionController.text.trim();
    final effectiveDescription = enteredDescription.isNotEmpty
        ? enteredDescription
        : null;

    final success = await provider.submitVisitingSchedule(
      projectRequestId: _projectRequestId,
      selectedDate: _selectedDate!,
      timeSlot: _formattedTimeSlot,
      visitingTime: _formattedVisitingTime24h,
      serviceName: widget.siteVisit.serviceName,
      requestNumber: widget.siteVisit.requestNumber,
      providerName: widget.siteVisit.providerName,
      location: widget.siteVisit.location,
      notes: effectiveDescription,
      description: effectiveDescription,
    );

    if (!mounted) return;

    if (success) {
      final updatedVisit = widget.siteVisit.copyWith(
        projectRequestId: _projectRequestId,
        selectedDate: _selectedDate,
        selectedTimeSlot: _formattedTimeSlot,
        visitingTime: _formattedVisitingTime24h,
        notes: effectiveDescription,
        description: effectiveDescription,
        status:
            provider.scheduledUpcomingVisit?.status ??
            'Awaiting Provider Confirmation',
        submittedAt: DateTime.now(),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => SiteVisitSuccessScreen(siteVisit: updatedVisit),
        ),
      );
    } else {
      // Show backend error while preserving selections for retry
      final err =
          provider.errorMessage ?? 'Submission failed. Please try again.';
      _showTemporaryError(err, allowRetry: true);
    }
  }

  String _formatDisplayError(String error) {
    final trimmed = error.trim();
    final lower = trimmed.toLowerCase();
    if (lower == 'invalid value' || lower == 'bad request: invalid value') {
      return 'Please select a valid visit date and time.';
    }
    return error;
  }

  void _showTemporaryError(String message, {bool allowRetry = true}) {
    _errorDismissTimer?.cancel();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    final displayMsg = _formatDisplayError(message);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(displayMsg),
        backgroundColor: Colors.red.shade700,
        duration: const Duration(seconds: 4),
        action: allowRetry
            ? SnackBarAction(
                label: 'Retry',
                textColor: Colors.white,
                onPressed: () {
                  _errorDismissTimer?.cancel();
                  _errorDismissTimer = null;
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  if (mounted) {
                    context.read<SiteVisitProvider>().clearError();
                  }
                  _handleSubmit();
                },
              )
            : null,
      ),
    );

    _errorDismissTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) {
        context.read<SiteVisitProvider>().clearError();
      }
    });
  }

  void _manageErrorDismissal(SiteVisitProvider provider) {
    if (provider.errorMessage != null &&
        provider.errorMessage != _lastErrorMessage) {
      _lastErrorMessage = provider.errorMessage;
      _errorDismissTimer?.cancel();
      _errorDismissTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) {
          _lastErrorMessage = null;
          context.read<SiteVisitProvider>().clearError();
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
        }
      });
    } else if (provider.errorMessage == null && _lastErrorMessage != null) {
      _lastErrorMessage = null;
      _errorDismissTimer?.cancel();
      _errorDismissTimer = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SiteVisitProvider>();
    final isSubmitting = provider.isSubmitting;

    _manageErrorDismissal(provider);

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  size: 14,
                  color: Color(0xFF1F2937),
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
        ),
        title: Text(
          'Select Visit Date & Time',
          style: GoogleFonts.poppins(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Service Details Card
              _buildServiceDetailsCard(),
              const SizedBox(height: 20),

              // Error banner if any (with retry capability)
              if (provider.errorMessage != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: Colors.red.shade700,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _formatDisplayError(provider.errorMessage!),
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.red.shade900,
                          ),
                        ),
                      ),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () {
                          _errorDismissTimer?.cancel();
                          _errorDismissTimer = null;
                          _lastErrorMessage = null;
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                          provider.clearError();
                        },
                      ),
                    ],
                  ),
                ),

              // Calendar Month Header & Grid
              _buildCalendarCard(),
              const SizedBox(height: 24),

              // Available Time Slots Header
              Text(
                'Available Time Slots',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),

              // Panel 2 Time Slot / Wheel Selector (Dark Teal curved box)
              _buildTimeWheelContainer(),
              const SizedBox(height: 24),

              // Description Section Header
              Text(
                'Description',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),

              // Description Input Container
              _buildDescriptionContainer(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomActionButton(isSubmitting),
    );
  }

  Widget _buildServiceDetailsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Teal icon circle
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F766E).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.bolt_rounded,
                    color: Color(0xFF0F766E),
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            widget.siteVisit.serviceName,
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            widget.siteVisit.requestNumber ??
                                (widget.siteVisit.projectRequestId.isNotEmpty
                                    ? '#${widget.siteVisit.projectRequestId.length >= 8 ? widget.siteVisit.projectRequestId.substring(0, 8) : widget.siteVisit.projectRequestId}'
                                    : 'N/A'),
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.siteVisit.providerName ?? 'Service Provider',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Location row
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 15,
                color: Colors.grey,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  widget.siteVisit.location?.isNotEmpty == true
                      ? widget.siteVisit.location!
                      : 'Location on file',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: Colors.grey.shade600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarCard() {
    final monthTitle = DateFormat('MMMM yyyy').format(_displayedMonth);

    // Days in current displayed month
    final firstDayOfMonth = DateTime(
      _displayedMonth.year,
      _displayedMonth.month,
      1,
    );
    final lastDayOfMonth = DateTime(
      _displayedMonth.year,
      _displayedMonth.month + 1,
      0,
    );
    // Weekday: DateTime Monday is 1, Sunday is 7. In our design MO TU WE TH FR SA SU
    final int leadingEmptyDays = (firstDayOfMonth.weekday - 1) % 7;
    final int totalDaysInMonth = lastDayOfMonth.day;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          // Month Header + Navigation
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                monthTitle,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Row(
                children: [
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(
                      Icons.chevron_left,
                      size: 20,
                      color: Colors.grey,
                    ),
                    onPressed: _previousMonth,
                  ),
                  const SizedBox(width: 14),
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: Colors.grey,
                    ),
                    onPressed: _nextMonth,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Days of Week Headings
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'].map((d) {
              return SizedBox(
                width: 32,
                child: Text(
                  d,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade400,
                  ),
                  textAlign: TextAlign.center,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),

          // Calendar Days Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: leadingEmptyDays + totalDaysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 4,
              mainAxisSpacing: 6,
            ),
            itemBuilder: (context, index) {
              if (index < leadingEmptyDays) {
                return const SizedBox.shrink();
              }

              final dayNum = index - leadingEmptyDays + 1;
              final cellDate = DateTime(
                _displayedMonth.year,
                _displayedMonth.month,
                dayNum,
              );
              final isPast = _isPastDate(cellDate);
              final isSelected =
                  _selectedDate != null &&
                  _selectedDate!.year == cellDate.year &&
                  _selectedDate!.month == cellDate.month &&
                  _selectedDate!.day == cellDate.day;

              return GestureDetector(
                onTap: isPast
                    ? null
                    : () {
                        setState(() {
                          _selectedDate = cellDate;
                        });
                      },
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF0F766E)
                        : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '$dayNum',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isPast
                            ? Colors.grey.shade300
                            : (isSelected
                                  ? Colors.white
                                  : AppColors.textPrimary),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Dark Teal container with scrollable wheel / picker matching Panel 2
  Widget _buildTimeWheelContainer() {
    return Container(
      width: double.infinity,
      height: 130,
      decoration: BoxDecoration(
        color: const Color(0xFF005C55), // Dark teal from Panel 2
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Middle selection bar overlay
          Container(
            height: 38,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
          ),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Hour Picker
              SizedBox(
                width: 60,
                child: CupertinoPicker(
                  itemExtent: 36,
                  scrollController: _hourController,
                  onSelectedItemChanged: (index) {
                    setState(() {
                      _selectedHour = index + 1;
                    });
                  },
                  children: List.generate(12, (index) {
                    final h = index + 1;
                    return Center(
                      child: Text(
                        '$h',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    );
                  }),
                ),
              ),

              Text(
                ':',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white70,
                ),
              ),

              // Minute Picker
              SizedBox(
                width: 60,
                child: CupertinoPicker(
                  itemExtent: 36,
                  scrollController: _minuteController,
                  onSelectedItemChanged: (index) {
                    setState(() {
                      _selectedMinute = index * 5;
                    });
                  },
                  children: List.generate(12, (index) {
                    final m = (index * 5).toString().padLeft(2, '0');
                    return Center(
                      child: Text(
                        m,
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    );
                  }),
                ),
              ),

              const SizedBox(width: 8),

              // AM / PM Picker
              SizedBox(
                width: 60,
                child: CupertinoPicker(
                  itemExtent: 36,
                  scrollController: _periodController,
                  onSelectedItemChanged: (index) {
                    setState(() {
                      _selectedPeriod = index == 1 ? 'PM' : 'AM';
                    });
                  },
                  children: [
                    Center(
                      child: Text(
                        'AM',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Center(
                      child: Text(
                        'PM',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionContainer() {
    return Container(
      constraints: const BoxConstraints(minHeight: 110),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: TextField(
        controller: _descriptionController,
        minLines: 4,
        maxLines: null,
        keyboardType: TextInputType.multiline,
        style: GoogleFonts.poppins(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.zero,
          border: InputBorder.none,
          hintText: 'Enter additional details for the service provider...',
          hintStyle: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: Colors.grey.shade400,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomActionButton(bool isSubmitting) {
    final bool isEnabled = _isSelectionValid && !isSubmitting;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton(
          onPressed: isEnabled ? _handleSubmit : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0F766E),
            disabledBackgroundColor: Colors.grey.shade300,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(100),
            ),
          ),
          child: isSubmitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Send to Requester',
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: Colors.white,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
