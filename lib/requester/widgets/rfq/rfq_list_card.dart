import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/rfq_list_model.dart';
import '../../../shared/constants/app_colors.dart';

class RfqListCard extends StatelessWidget {
  final RfqListModel rfq;
  final VoidCallback onTap;

  const RfqListCard({super.key, required this.rfq, required this.onTap});

  String _getLowerStatus() => (rfq.status ?? '').toLowerCase();

  bool get _isOpen =>
      _getLowerStatus() == 'open' ||
      _getLowerStatus() == 'sent' ||
      _getLowerStatus() == 'submitted';
  bool get _isQuotesReceived =>
      _getLowerStatus() == 'quotes received' || _getLowerStatus() == 'received';
  bool get _isAwarded =>
      _getLowerStatus() == 'awarded' || _getLowerStatus() == 'accepted';
  bool get _isWaiting => _getLowerStatus() == 'waiting';
  bool get _isCompleted => _getLowerStatus() == 'completed';

  Color _getStatusColor() {
    if (_isOpen) return const Color(0xFF2962FF); // Blue
    if (_isQuotesReceived) return const Color(0xFF0F766E); // Dark Teal
    if (_isAwarded) return const Color(0xFF0F766E); // Green/Teal
    if (_isWaiting) return const Color(0xFFFF9800); // Orange
    if (_isCompleted) return const Color(0xFF9E9E9E); // Grey
    return const Color(0xFF2962FF); // Default to Blue
  }

  String _getStatusText() {
    final s = rfq.status ?? 'OPEN';
    return s.toUpperCase();
  }

  Widget _buildStatusBadge() {
    final color = _getStatusColor();
    final bgColor = color.withValues(alpha: 0.1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        _getStatusText(),
        style: GoogleFonts.poppins(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Widget _buildActionText(String text, Color color) {
    return Text(
      text,
      style: GoogleFonts.poppins(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: color,
      ),
    );
  }

  Widget _buildPrimaryButton(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E), // Dark nearly black
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Text(
          text,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  String _formatCurrency(double? amount, String? currency) {
    if (amount == null) return '';
    final curr = currency ?? '£';
    // Just a basic formatter
    final formatted = NumberFormat.currency(
      symbol: curr == 'GBP' ? '£' : curr,
      decimalDigits: 0,
    ).format(amount);
    return formatted;
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    return DateFormat('dd MMM yyyy • HH:mm').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor();
    final isHighPriority = rfq.isHighPriority;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: isHighPriority
              ? Border.all(color: const Color(0xFF1E1E1E), width: 1.5)
              : Border.all(color: Colors.black.withValues(alpha: 0.05)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.hardEdge,
        child: Stack(
          children: [
            // Left color accent
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(
                width: 4,
                color: _isCompleted ? Colors.grey.shade300 : statusColor,
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rfq.service ?? 'Service',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                if (rfq.rfqNumber != null &&
                                    rfq.rfqNumber!.isNotEmpty)
                                  rfq.rfqNumber,
                                if (rfq.projectTitle != null &&
                                    rfq.projectTitle!.isNotEmpty)
                                  rfq.projectTitle,
                              ].join(' • '),
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _buildStatusBadge(),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Dynamic Content based on status
                  if (_isOpen)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.people_outline,
                            size: 16,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${rfq.companyName ?? "Providers"} are preparing quotations',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  if (_isQuotesReceived)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.star,
                              size: 16,
                              color: Color(0xFFE65100),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Quotations received',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4F5F7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Amount',
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                _formatCurrency(rfq.amount, rfq.currency),
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                  if (_isAwarded)
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.verified_outlined,
                            size: 16,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rfq.companyName ?? '',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              'Duration: ${rfq.estimatedDuration ?? "N/A"}',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                  if (_isWaiting)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.history,
                            size: 16,
                            color: Colors.orange.shade700,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Waiting for provider response',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.orange.shade800,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 16),

                  // Footer (Action + Timestamp)
                  if (_isOpen || _isWaiting)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          rfq.sentAt != null
                              ? 'Sent: ${_formatDate(rfq.sentAt)}'
                              : '',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.grey.shade400,
                          ),
                        ),
                        _buildActionText(
                          'View Request',
                          const Color(0xFF0F766E),
                        ), // Teal text button
                      ],
                    ),

                  if (_isQuotesReceived) _buildPrimaryButton('Compare Quotes'),

                  if (_isAwarded)
                    Align(
                      alignment: Alignment.centerRight,
                      child: _buildActionText(
                        'View Project',
                        const Color(0xFF0F766E),
                      ),
                    ),

                  if (_isCompleted)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          rfq.sentAt != null
                              ? 'Completed: ${_formatDate(rfq.sentAt)}'
                              : '',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.grey.shade400,
                          ),
                        ),
                        _buildActionText('View Summary', Colors.grey.shade600),
                      ],
                    ),
                ],
              ),
            ),

            // High Priority Badge overlay
            if (isHighPriority)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: const BoxDecoration(
                    color: Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(8),
                    ),
                  ),
                  child: Text(
                    'HIGH PRIORITY',
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
