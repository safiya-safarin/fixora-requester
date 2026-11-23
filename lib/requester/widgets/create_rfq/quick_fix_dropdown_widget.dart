import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/quick_fix_service_model.dart';

class QuickFixItem {
  final String id;
  final String title;
  final double price;
  final String unitSuffix;
  final String currency;

  const QuickFixItem({
    required this.id,
    required this.title,
    required this.price,
    required this.unitSuffix,
    this.currency = 'GBP',
  });

  String get name => title;
  double get fixedUnitPrice => price;
  String get pricingUnit => unitSuffix;

  factory QuickFixItem.fromServiceModel(QuickFixServiceModel model) {
    return QuickFixItem(
      id: model.id,
      title: model.name,
      price: model.fixedUnitPrice,
      unitSuffix: model.pricingUnit,
      currency: model.currency,
    );
  }
}

class QuickFixDropdownWidget extends StatelessWidget {
  final bool isExpanded;
  final VoidCallback onToggleExpand;
  final Map<String, int> quantities;
  final void Function(String itemId, int newQuantity) onQuantityChanged;
  final VoidCallback? onProceed;
  final List<QuickFixItem> items;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;
  final VoidCallback? onRetry;

  static const List<QuickFixItem> defaultItems = [
    QuickFixItem(
      id: 'ac_fitting',
      title: 'AC Fitting & Dismantle',
      price: 45.00,
      unitSuffix: 'per unit',
      currency: 'GBP',
    ),
    QuickFixItem(
      id: 'bulb_replacement',
      title: 'Bulb / Fixture Replacement',
      price: 15.00,
      unitSuffix: 'per fixture',
      currency: 'GBP',
    ),
    QuickFixItem(
      id: 'tap_washer_fix',
      title: 'Tap & Leak Washer Fix',
      price: 25.00,
      unitSuffix: 'fixed rate',
      currency: 'GBP',
    ),
    QuickFixItem(
      id: 'door_handle_repair',
      title: 'Door Handle & Latch Repair',
      price: 20.00,
      unitSuffix: 'per door',
      currency: 'GBP',
    ),
    QuickFixItem(
      id: 'socket_repair',
      title: 'Socket / Switchboard Repair',
      price: 18.00,
      unitSuffix: 'fixed',
      currency: 'GBP',
    ),
  ];

  const QuickFixDropdownWidget({
    super.key,
    required this.isExpanded,
    required this.onToggleExpand,
    required this.quantities,
    required this.onQuantityChanged,
    this.onProceed,
    this.items = defaultItems,
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
    this.onRetry,
  });

  int get totalItems => quantities.values.fold(0, (sum, count) => sum + count);

  double get subtotal => items.fold(0.0, (sum, item) {
    final qty = quantities[item.id] ?? 0;
    return sum + (item.price * qty);
  });

  String get primaryCurrency {
    for (final item in items) {
      if ((quantities[item.id] ?? 0) > 0) {
        return item.currency;
      }
    }
    if (items.isNotEmpty) {
      return items.first.currency;
    }
    return 'GBP';
  }

  @override
  Widget build(BuildContext context) {
    final backgroundColor = Colors.white;
    final borderColor = isExpanded
        ? const Color(0xFFA7F3D0)
        : const Color(0xFFE2E8F0);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOutCubic,
      width: double.infinity,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isExpanded ? 0.04 : 0.02),
            blurRadius: isExpanded ? 16 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header Row (Always visible, tap to toggle)
          InkWell(
            onTap: onToggleExpand,
            borderRadius: BorderRadius.circular(16),
            splashColor: const Color(0xFF005C55).withValues(alpha: 0.05),
            highlightColor: Colors.transparent,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Left Icon
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: Color(0xFF005C55),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.handyman_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Title, Instant Badge & Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Quick Fix & Minor\nMaintenance',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF0F172A),
                                height: 1.2,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD1FAE5),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Instant',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF007A65),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Fixed-price quick jobs · No Job bidding wait',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          color: const Color(0xFF64748B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Expand / Collapse Chevron Button
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9).withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: const Color(0xFF334155),
                    size: 22,
                  ),
                ),
              ],
            ),
          ),

          // Smoothly Animated Expanded Body
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: isExpanded
                ? _buildExpandedSection(context)
                : const SizedBox.shrink(),
            crossFadeState: isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 300),
            sizeCurve: Curves.easeInOutCubic,
          ),
        ],
      ),
    );
  }

  Widget _buildExpandedSection(BuildContext context) {
    if (isLoading) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 28.0),
        alignment: Alignment.center,
        child: const SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: Color(0xFF005C55),
          ),
        ),
      );
    }

    if (errorMessage != null && errorMessage!.isNotEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 20.0, horizontal: 8.0),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Colors.redAccent,
              size: 28,
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage!,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 12),
            if (onRetry != null)
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(
                  'Retry',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF005C55),
                  side: const BorderSide(color: Color(0xFF005C55)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 12.0),
        alignment: Alignment.center,
        child: Text(
          'No quick fix services available at the moment.',
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: const Color(0xFF64748B),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 14),

        // Info Banner
        Container(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF005C55),
                size: 15,
              ),
              const SizedBox(width: 6),
              Text(
                'Fixed Price Guaranteed',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const Spacer(),
              Text(
                'Fast 60-min arrival',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        // Items List
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            return _buildItemRow(items[index]);
          },
        ),

        // Summary Bar (Always shown when expanded, updates dynamically)
        _buildSummaryBar(),

        const SizedBox(height: 14),

        // Quick Fix Inner Continue Button (matches reference panel 3)
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: isSubmitting ? null : onProceed,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF005C55),
              disabledBackgroundColor: const Color(
                0xFF005C55,
              ).withValues(alpha: 0.6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: isSubmitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Continue',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildItemRow(QuickFixItem item) {
    final qty = quantities[item.id] ?? 0;

    return Row(
      children: [
        // Title & Price
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: QuickFixServiceModel.formatPrice(
                        item.price,
                        item.currency,
                      ),
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF005C55),
                      ),
                    ),
                    TextSpan(
                      text: '  ${item.unitSuffix}',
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
        ),

        // Stepper or + Add Button
        if (qty > 0)
          Container(
            height: 32,
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFA7F3D0), width: 1.2),
              borderRadius: BorderRadius.circular(8),
              color: const Color(0xFFF8FCFA),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () => onQuantityChanged(item.id, qty - 1),
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(7),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.0,
                      vertical: 4.0,
                    ),
                    child: Icon(
                      Icons.remove,
                      size: 14,
                      color: Color(0xFF005C55),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6.0),
                  child: Text(
                    '$qty',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => onQuantityChanged(item.id, qty + 1),
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(7),
                  ),
                  child: Container(
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 10.0),
                    decoration: const BoxDecoration(
                      color: Color(0xFF005C55),
                      borderRadius: BorderRadius.horizontal(
                        right: Radius.circular(7),
                      ),
                    ),
                    child: const Icon(Icons.add, size: 14, color: Colors.white),
                  ),
                ),
              ],
            ),
          )
        else
          InkWell(
            onTap: () => onQuantityChanged(item.id, 1),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 14.0),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF005C55), width: 1.2),
                borderRadius: BorderRadius.circular(8),
                color: Colors.white,
              ),
              alignment: Alignment.center,
              child: Text(
                '+ Add',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF005C55),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSummaryBar() {
    final count = totalItems;
    final total = subtotal;
    final formattedSubtotal = QuickFixServiceModel.formatPrice(
      total,
      primaryCurrency,
    );

    return InkWell(
      onTap: isSubmitting ? null : onProceed,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(top: 14.0),
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFFA7F3D0).withValues(alpha: 0.7),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                color: Color(0xFF005C55),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                '$count',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$count quick jobs added',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF0F172A),
              ),
            ),
            const Spacer(),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'Subtotal: ',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  TextSpan(
                    text: formattedSubtotal,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF005C55),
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
