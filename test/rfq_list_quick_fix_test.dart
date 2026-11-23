import 'package:flutter_test/flutter_test.dart';
import 'package:fixora_requester/requester/models/rfq_list_model.dart';
import 'package:fixora_requester/requester/providers/rfq_list_provider.dart';

void main() {
  group('Quick Fix RFQ List & Requests Screen Tests', () {
    test('1. RfqListModel.fromJson correctly parses backend project-request JSON', () {
      final backendJson = {
        '_id': '6ae1db2b9de7894b8185e81f',
        'requestNumber': 'FXR-2026-000080',
        'status': 'Submitted',
        'priority': 'High',
        'categoryId': '6a6ad8c78185ca645777872a',
        'categoryName': 'AC Technician',
        'title': 'Quick Fix & Minor Maintenance',
        'description': 'Leak repair · Total: £45.00',
        'isQuickFix': true,
        'quickFixSubtotal': 45.0,
        'quickFixCurrency': 'GBP',
        'submittedAt': '2026-10-28T11:23:27.724Z',
        'createdAt': '2026-10-28T11:23:23.474Z',
      };

      final model = RfqListModel.fromJson(backendJson);

      expect(model.rfqId, equals('6ae1db2b9de7894b8185e81f'));
      expect(model.requestNumber, equals('FXR-2026-000080'));
      expect(model.rfqNumber, equals('FXR-2026-000080'));
      expect(model.service, equals('AC Technician'));
      expect(model.projectTitle, equals('Quick Fix & Minor Maintenance'));
      expect(model.status, equals('Submitted'));
      expect(model.isHighPriority, isTrue);
      expect(model.isQuickFix, isTrue);
      expect(model.amount, equals(45.0));
      expect(model.currency, equals('GBP'));
      expect(model.sentAt, equals(DateTime.parse('2026-10-28T11:23:27.724Z')));
    });

    test('2. RfqListModel.fromJson correctly handles fallback service name when categoryName is absent', () {
      final backendJson = {
        '_id': '6ae1db2b9de7894b8185e820',
        'requestNumber': 'FXR-2026-000081',
        'status': 'Submitted',
        'isQuickFix': true,
        'title': 'Minor electrical fix',
        'quickFixSubtotal': 30.0,
      };

      final model = RfqListModel.fromJson(backendJson);
      expect(model.service, equals('Quick Fix & Minor Maintenance'));
      expect(model.projectTitle, equals('Minor electrical fix'));
      expect(model.amount, equals(30.0));
    });

    test('3. RfqListProvider maps "Submitted" status explicitly to "Requests" tab', () {
      final provider = RfqListProvider();

      expect(provider.uiCategoryForStatus('Submitted'), equals('Requests'));
      expect(provider.uiCategoryForStatus('submitted'), equals('Requests'));
      expect(provider.uiCategoryForStatus('open'), equals('Requests'));
      expect(provider.uiCategoryForStatus('sent'), equals('Requests'));
      expect(provider.uiCategoryForStatus('Quotes Received'), equals('Received'));
      expect(provider.uiCategoryForStatus('Accepted'), equals('Accepted'));
      expect(provider.uiCategoryForStatus('Completed'), equals('Completed'));
    });

    test('4. RfqListProvider filters include Quick Fix under "All" and "Requests" tabs', () {
      final provider = RfqListProvider();

      final quickFixRequest = RfqListModel(
        rfqId: 'qf-123',
        requestNumber: 'FXR-2026-000080',
        rfqNumber: 'FXR-2026-000080',
        service: 'AC Technician',
        projectTitle: 'Quick Fix & Minor Maintenance',
        status: 'Submitted',
        amount: 45.0,
        currency: 'GBP',
        sentAt: DateTime.now(),
        isQuickFix: true,
      );

      final normalRfq = RfqListModel(
        rfqId: 'rfq-456',
        requestNumber: 'FXR-2026-000078',
        rfqNumber: 'FXR-2026-000078',
        service: 'Plumbing',
        projectTitle: 'Kitchen sink pipe leak',
        status: 'Quotes Received',
        amount: 150.0,
        currency: 'GBP',
        sentAt: DateTime.now().subtract(const Duration(hours: 1)),
        isQuickFix: false,
      );

      // Inject into provider's allRfqs via mock or filter simulation
      provider.allRfqs.addAll([quickFixRequest, normalRfq]);

      // All tab
      provider.setFilter('All');
      expect(provider.filteredRfqs.length, equals(2));
      expect(provider.getCountForFilter('All'), equals(2));

      // Requests tab
      provider.setFilter('Requests');
      expect(provider.filteredRfqs.length, equals(1));
      expect(provider.filteredRfqs.first.rfqId, equals('qf-123'));
      expect(provider.filteredRfqs.first.isQuickFix, isTrue);
      expect(provider.getCountForFilter('Requests'), equals(1));

      // Received tab
      provider.setFilter('Received');
      expect(provider.filteredRfqs.length, equals(1));
      expect(provider.filteredRfqs.first.rfqId, equals('rfq-456'));

      // Accepted tab
      provider.setFilter('Accepted');
      expect(provider.filteredRfqs.isEmpty, isTrue);

      // Search functionality
      provider.setFilter('All');
      provider.setSearchQuery('Quick Fix');
      expect(provider.filteredRfqs.length, equals(1));
      expect(provider.filteredRfqs.first.rfqId, equals('qf-123'));

      provider.setSearchQuery('FXR-2026-000080');
      expect(provider.filteredRfqs.length, equals(1));
      expect(provider.filteredRfqs.first.rfqId, equals('qf-123'));
    });

    test('5. RfqListProvider invalidateCache resets _hasLoadedRfqs', () {
      final provider = RfqListProvider();
      provider.invalidateCache();
      expect(provider.hasLoadedRfqs, isFalse);
    });
  });
}
