import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../shared/constants/app_colors.dart';

class PrioritySelectorWidget extends StatelessWidget {
  final String selectedPriority;
  final Function(String) onPriorityChanged;

  const PrioritySelectorWidget({
    super.key,
    required this.selectedPriority,
    required this.onPriorityChanged,
  });

  Widget _buildSegment(String label) {
    final isSelected = selectedPriority == label;
    return Expanded(
      child: GestureDetector(
        onTap: () => onPriorityChanged(label),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [],
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? AppColors.primary : Colors.grey[600],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9), // Light greyish blue
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildSegment('Low'),
              _buildSegment('Medium'),
              _buildSegment('High'),
            ],
          ),
          const SizedBox(height: 4),
          GestureDetector(
            onTap: () => onPriorityChanged('Emergency'),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: selectedPriority == 'Emergency'
                    ? Colors.white
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                boxShadow: selectedPriority == 'Emergency'
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : [],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: selectedPriority == 'Emergency'
                        ? Colors.red
                        : Colors.grey[600],
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Emergency',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: selectedPriority == 'Emergency'
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: selectedPriority == 'Emergency'
                          ? Colors.red
                          : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
