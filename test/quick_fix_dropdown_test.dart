import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fixora_requester/requester/widgets/create_rfq/quick_fix_dropdown_widget.dart';
import 'package:fixora_requester/requester/models/rfq_draft.dart';

void main() {
  group('QuickFixDropdownWidget Tests', () {
    testWidgets('renders in collapsed state with title, badge and chevron', (tester) async {
      bool isExpanded = false;
      final quantities = <String, int>{};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return QuickFixDropdownWidget(
                  isExpanded: isExpanded,
                  onToggleExpand: () => setState(() => isExpanded = !isExpanded),
                  quantities: quantities,
                  onQuantityChanged: (id, qty) => setState(() => quantities[id] = qty),
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('Quick Fix & Minor\nMaintenance'), findsOneWidget);
      expect(find.text('Instant'), findsOneWidget);
      expect(find.text('Fixed-price quick jobs · No Job bidding wait'), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);
    });

    testWidgets('expands and displays all 5 quick fix items, banner, and summary bar', (tester) async {
      bool isExpanded = false;
      final quantities = <String, int>{};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StatefulBuilder(
                builder: (context, setState) {
                  return QuickFixDropdownWidget(
                    isExpanded: isExpanded,
                    onToggleExpand: () => setState(() => isExpanded = !isExpanded),
                    quantities: quantities,
                    onQuantityChanged: (id, qty) => setState(() => quantities[id] = qty),
                  );
                },
              ),
            ),
          ),
        ),
      );

      // Tap header to expand
      await tester.tap(find.text('Quick Fix & Minor\nMaintenance'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.keyboard_arrow_up_rounded), findsOneWidget);
      expect(find.text('Fixed Price Guaranteed'), findsOneWidget);
      expect(find.text('Fast 60-min arrival'), findsOneWidget);

      expect(find.text('AC Fitting & Dismantle'), findsOneWidget);
      expect(find.text('Bulb / Fixture Replacement'), findsOneWidget);
      expect(find.text('Tap & Leak Washer Fix'), findsOneWidget);
      expect(find.text('Door Handle & Latch Repair'), findsOneWidget);
      expect(find.text('Socket / Switchboard Repair'), findsOneWidget);

      expect(find.text('0 quick jobs added'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('£0.00'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('adding and incrementing items correctly computes quantity and subtotal', (tester) async {
      bool isExpanded = true;
      final quantities = <String, int>{};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StatefulBuilder(
                builder: (context, setState) {
                  return QuickFixDropdownWidget(
                    isExpanded: isExpanded,
                    onToggleExpand: () => setState(() => isExpanded = !isExpanded),
                    quantities: quantities,
                    onQuantityChanged: (id, qty) {
                      setState(() {
                        if (qty <= 0) {
                          quantities.remove(id);
                        } else {
                          quantities[id] = qty;
                        }
                      });
                    },
                  );
                },
              ),
            ),
          ),
        ),
      );

      // Tap '+ Add' for AC Fitting & Dismantle (item 0, price 45)
      final addButtons = find.text('+ Add');
      expect(addButtons, findsNWidgets(5));
      await tester.tap(addButtons.first);
      await tester.pumpAndSettle();

      // Now 1 quick job added, subtotal £45.00
      expect(find.text('1 quick jobs added'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('Subtotal: £45.00'),
        ),
        findsOneWidget,
      );

      // Tap '+ Add' for Bulb Replacement (next + Add, price 15)
      await tester.tap(find.text('+ Add').first);
      await tester.pumpAndSettle();

      // Now 2 quick jobs added, subtotal 45 + 15 = 60.00
      expect(find.text('2 quick jobs added'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('Subtotal: £60.00'),
        ),
        findsOneWidget,
      );

      // Increment Bulb Replacement quantity with '+' button
      final plusIcons = find.byIcon(Icons.add);
      await tester.tap(plusIcons.last);
      await tester.pumpAndSettle();

      // Now 3 quick jobs added (1 AC + 2 Bulbs), subtotal 45 + 15*2 = 75.00 (Matches Screenshot 2!)
      expect(find.text('3 quick jobs added'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('Subtotal: £75.00'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('collapsing preserves selections in data model', (tester) async {
      bool isExpanded = true;
      final quantities = <String, int>{'ac_fitting': 1, 'bulb_replacement': 2};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StatefulBuilder(
                builder: (context, setState) {
                  return QuickFixDropdownWidget(
                    isExpanded: isExpanded,
                    onToggleExpand: () => setState(() => isExpanded = !isExpanded),
                    quantities: quantities,
                    onQuantityChanged: (id, qty) => setState(() => quantities[id] = qty),
                  );
                },
              ),
            ),
          ),
        ),
      );

      // Verify initial state
      expect(find.text('3 quick jobs added'), findsOneWidget);

      // Collapse
      await tester.tap(find.text('Quick Fix & Minor\nMaintenance'));
      await tester.pumpAndSettle();

      // Re-expand
      await tester.tap(find.text('Quick Fix & Minor\nMaintenance'));
      await tester.pumpAndSettle();

      // Verify selections remain intact
      expect(find.text('3 quick jobs added'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('Subtotal: £75.00'),
        ),
        findsOneWidget,
      );
      expect(quantities['ac_fitting'], 1);
      expect(quantities['bulb_replacement'], 2);
    });

    test('RfqDraft stores quick fix quantities and subtotal correctly', () {
      final draft = RfqDraft()
        ..isQuickFix = true
        ..quickFixQuantities = {'ac_fitting': 1, 'bulb_replacement': 2}
        ..quickFixSubtotal = 75.00;

      expect(draft.isQuickFix, isTrue);
      expect(draft.quickFixQuantities['ac_fitting'], 1);
      expect(draft.quickFixQuantities['bulb_replacement'], 2);
      expect(draft.quickFixSubtotal, 75.00);
    });
  });
}
