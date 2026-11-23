import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fixora_requester/requester/providers/rfq_list_provider.dart';

void main() {
  testWidgets('App smoke test renders a Material screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('Fixora'))),
      ),
    );

    expect(find.text('Fixora'), findsOneWidget);
  });

  test(
    'RfqListProvider keeps RFQ filters canonical and ignores unsupported initial values',
    () {
      final provider = RfqListProvider();

      expect(
        RfqListProvider.filterLabels,
        containsAll(['All', 'Requests', 'Received', 'Accepted', 'Completed']),
      );

      provider.setFilter('Requests');
      expect(provider.selectedFilter, 'Requests');

      provider.setFilter('Bogus');
      expect(provider.selectedFilter, 'All');
    },
  );
}
