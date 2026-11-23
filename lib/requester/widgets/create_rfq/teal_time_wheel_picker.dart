import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class TealTimeWheelPicker extends StatefulWidget {
  final String? initialTime;
  final ValueChanged<String> onTimeChanged;

  const TealTimeWheelPicker({
    super.key,
    this.initialTime,
    required this.onTimeChanged,
  });

  @override
  State<TealTimeWheelPicker> createState() => _TealTimeWheelPickerState();
}

class _TealTimeWheelPickerState extends State<TealTimeWheelPicker> {
  late int _selectedHour; // 1 - 12
  late int _selectedMinute; // 0 - 59
  late String _selectedPeriod; // 'AM' or 'PM'

  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;
  late FixedExtentScrollController _periodController;

  static const List<String> _periods = ['AM', 'PM'];

  @override
  void initState() {
    super.initState();
    _parseInitialTime();

    _hourController = FixedExtentScrollController(
      initialItem: _selectedHour - 1,
    );
    _minuteController = FixedExtentScrollController(
      initialItem: _selectedMinute,
    );
    _periodController = FixedExtentScrollController(
      initialItem: _periods.indexOf(_selectedPeriod).clamp(0, 1),
    );
  }

  void _parseInitialTime() {
    // Default to the device's current local time
    final now = DateTime.now();
    int defaultHour = now.hour;
    final defaultMinute = now.minute;
    final defaultPeriod = defaultHour >= 12 ? 'PM' : 'AM';
    if (defaultHour > 12) {
      defaultHour -= 12;
    } else if (defaultHour == 0) {
      defaultHour = 12;
    }

    _selectedHour = defaultHour;
    _selectedMinute = defaultMinute;
    _selectedPeriod = defaultPeriod;

    final raw = widget.initialTime?.trim() ?? '';
    if (raw.isEmpty) return;

    try {
      // Matches "11:36 AM" or "02:28 PM" or "2:28 PM" or "14:30"
      final parts = raw.split(' ');
      if (parts.isNotEmpty && parts[0].contains(':')) {
        final timeParts = parts[0].split(':');
        int hour = int.tryParse(timeParts[0]) ?? defaultHour;
        final minute = int.tryParse(timeParts[1]) ?? defaultMinute;
        String period = parts.length > 1
            ? parts[1].toUpperCase()
            : defaultPeriod;

        if (hour > 12) {
          hour -= 12;
          period = 'PM';
        } else if (hour == 0) {
          hour = 12;
        }

        _selectedHour = hour.clamp(1, 12);
        _selectedMinute = minute.clamp(0, 59);
        _selectedPeriod = (period == 'PM') ? 'PM' : 'AM';
      } else if (raw.toLowerCase() == 'morning') {
        _selectedHour = 9;
        _selectedMinute = 0;
        _selectedPeriod = 'AM';
      } else if (raw.toLowerCase() == 'afternoon') {
        _selectedHour = 12;
        _selectedMinute = 0;
        _selectedPeriod = 'PM';
      } else if (raw.toLowerCase() == 'evening') {
        _selectedHour = 5;
        _selectedMinute = 0;
        _selectedPeriod = 'PM';
      }
    } catch (_) {
      // Fallback already assigned
    }
  }

  void _notifyTimeChanged() {
    final hourStr = _selectedHour.toString().padLeft(2, '0');
    final minuteStr = _selectedMinute.toString().padLeft(2, '0');
    final formatted = '$hourStr:$minuteStr $_selectedPeriod';
    widget.onTimeChanged(formatted);
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    _periodController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const double itemHeight = 44.0;
    const double pickerHeight = 196.0;

    return Container(
      width: double.infinity,
      height: pickerHeight,
      decoration: BoxDecoration(
        color: const Color(0xFF005C55), // Fixora teal
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF005C55).withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Center Selection Strip (Matches reference screenshot's lighter teal strip)
            Positioned(
              left: 12,
              right: 12,
              child: Container(
                height: itemHeight,
                decoration: BoxDecoration(
                  color: const Color(0xFF0D9488).withValues(alpha: 0.38),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF2DD4BF).withValues(alpha: 0.25),
                    width: 1,
                  ),
                ),
              ),
            ),

            // Scrollable Columns (Hour, Minute, Period)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  // Hour Column (1 to 12)
                  Expanded(
                    child: ListWheelScrollView.useDelegate(
                      controller: _hourController,
                      itemExtent: itemHeight,
                      physics: const FixedExtentScrollPhysics(),
                      diameterRatio: 1.5,
                      perspective: 0.003,
                      onSelectedItemChanged: (index) {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _selectedHour = (((index % 12) + 12) % 12) + 1;
                        });
                        _notifyTimeChanged();
                      },
                      childDelegate: ListWheelChildLoopingListDelegate(
                        children: List.generate(12, (index) {
                          final hour = index + 1;
                          final isSelected = hour == _selectedHour;
                          final hourStr = hour.toString().padLeft(2, '0');
                          return Center(
                            child: Text(
                              hourStr,
                              style: GoogleFonts.poppins(
                                fontSize: isSelected ? 22 : 16,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.45),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),

                  // Minute Column (00 to 59)
                  Expanded(
                    child: ListWheelScrollView.useDelegate(
                      controller: _minuteController,
                      itemExtent: itemHeight,
                      physics: const FixedExtentScrollPhysics(),
                      diameterRatio: 1.5,
                      perspective: 0.003,
                      onSelectedItemChanged: (index) {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _selectedMinute = ((index % 60) + 60) % 60;
                        });
                        _notifyTimeChanged();
                      },
                      childDelegate: ListWheelChildLoopingListDelegate(
                        children: List.generate(60, (index) {
                          final minuteStr = index.toString().padLeft(2, '0');
                          final isSelected = index == _selectedMinute;
                          return Center(
                            child: Text(
                              minuteStr,
                              style: GoogleFonts.poppins(
                                fontSize: isSelected ? 22 : 16,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.45),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),

                  // Period Column (AM / PM)
                  Expanded(
                    child: ListWheelScrollView.useDelegate(
                      controller: _periodController,
                      itemExtent: itemHeight,
                      physics: const FixedExtentScrollPhysics(),
                      diameterRatio: 1.5,
                      perspective: 0.003,
                      onSelectedItemChanged: (index) {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _selectedPeriod = _periods[index.clamp(0, 1)];
                        });
                        _notifyTimeChanged();
                      },
                      childDelegate: ListWheelChildBuilderDelegate(
                        childCount: _periods.length,
                        builder: (context, index) {
                          final period = _periods[index];
                          final isSelected = period == _selectedPeriod;
                          return Center(
                            child: Text(
                              period,
                              style: GoogleFonts.poppins(
                                fontSize: isSelected ? 18 : 15,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.45),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
