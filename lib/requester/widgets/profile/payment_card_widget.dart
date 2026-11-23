import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PaymentCardWidget extends StatelessWidget {
  final String cardType;
  final String lastFour;
  final String expiry;
  final bool isDefault;
  final VoidCallback onSetDefault;
  final VoidCallback onDelete;

  const PaymentCardWidget({
    super.key,
    required this.cardType,
    required this.lastFour,
    required this.expiry,
    this.isDefault = false,
    required this.onSetDefault,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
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
            width: 48,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B), // Dark blue for Visa placeholder
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Center(
              child: Text(
                'VISA',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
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
                  '**** $lastFour',
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (isDefault) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F766E),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'DEFAULT',
                          style: GoogleFonts.poppins(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      'Expires $expiry',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (isDefault)
            IconButton(
              icon: const Icon(Icons.more_vert, color: Color(0xFF64748B)),
              onPressed: () {},
            )
          else ...[
            TextButton(
              onPressed: onSetDefault,
              child: Text(
                'Set Default',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF0F766E),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(
                Icons.delete_outline_outlined,
                color: Color(0xFFEF4444),
              ),
              onPressed: onDelete,
            ),
          ],
        ],
      ),
    );
  }
}
