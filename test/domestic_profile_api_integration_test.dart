import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fixora_requester/shared/api/api_client.dart';
import 'package:fixora_requester/shared/api/api_exception.dart';
import 'package:fixora_requester/requester/constants/domestic_api_list.dart';
import 'package:fixora_requester/requester/models/property_model.dart';
import 'package:fixora_requester/requester/providers/domestic_property_provider.dart';
import 'package:fixora_requester/requester/providers/domestic_invoice_provider.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/requester/providers/support_provider.dart';
import 'package:fixora_requester/shared/repositories/notification_repository.dart';
import 'package:fixora_requester/requester/services/domestic_profile_service.dart';
import 'package:fixora_requester/requester/services/domestic_settings_service.dart';

class MockDomesticApiClient extends ApiClient {
  String? lastGetPath;
  List<String> allGetPaths = [];
  Map<String, dynamic>? lastGetQueryParams;
  String? lastPostPath;
  dynamic lastPostData;
  String? lastPutPath;
  dynamic lastPutData;
  String? lastPatchPath;
  dynamic lastPatchData;
  String? lastDeletePath;

  dynamic getReturnValue;
  dynamic postReturnValue;
  dynamic putReturnValue;
  dynamic patchReturnValue;
  dynamic deleteReturnValue;

  Exception? errorToThrow;

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool returnFullResponse = false,
    dynamic options,
  }) async {
    lastGetPath = path;
    allGetPaths.add(path);
    lastGetQueryParams = queryParameters;
    if (errorToThrow != null) throw errorToThrow!;
    return getReturnValue ?? {'success': true, 'data': {}};
  }

  @override
  Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    bool returnFullResponse = false,
    dynamic onSendProgress,
    dynamic options,
  }) async {
    lastPostPath = path;
    lastPostData = data;
    if (errorToThrow != null) throw errorToThrow!;
    return postReturnValue ?? {'success': true, 'data': {}};
  }

  @override
  Future<dynamic> put(
    String path, {
    dynamic data,
    bool returnFullResponse = false,
  }) async {
    lastPutPath = path;
    lastPutData = data;
    if (errorToThrow != null) throw errorToThrow!;
    return putReturnValue ?? {'success': true, 'data': {}};
  }

  @override
  Future<dynamic> patch(String path, {dynamic data}) async {
    lastPatchPath = path;
    lastPatchData = data;
    if (errorToThrow != null) throw errorToThrow!;
    return patchReturnValue ?? {'success': true, 'data': {}};
  }

  @override
  Future<dynamic> delete(String path, {dynamic data}) async {
    lastDeletePath = path;
    if (errorToThrow != null) throw errorToThrow!;
    return deleteReturnValue ?? {'success': true, 'data': {}};
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({'is_domestic_user': true});
  });

  group('Module 1: Domestic Profile & Photo APIs', () {
    test('GET /api/home/profile fetches profile correctly', () async {
      final mock = MockDomesticApiClient();
      mock.getReturnValue = {
        'success': true,
        'data': {
          'id': 'home_usr_123',
          'fullName': 'Jamie Home',
          'email': 'jamie@example.com',
          'countryCode': '+44',
          'mobileNumber': '7700 900123',
          'profileImage': 'https://fixora.co.uk/avatar.jpg',
        },
      };

      final service = DomesticProfileService(mock);
      final profile = await service.getProfile();

      expect(mock.lastGetPath, equals(DomesticApiList.profile));
      expect(profile.fullName, equals('Jamie Home'));
      expect(profile.email, equals('jamie@example.com'));
      expect(profile.phoneNumber, equals('+44 7700 900123'));
      expect(profile.companyLogo, equals('https://fixora.co.uk/avatar.jpg'));
    });

    test('PUT /api/home/profile sends correct payload', () async {
      final mock = MockDomesticApiClient();
      mock.putReturnValue = {
        'success': true,
        'data': {
          'id': 'home_usr_123',
          'fullName': 'Jamie Home Updated',
          'email': 'jamie.new@example.com',
          'countryCode': '+44',
          'mobileNumber': '7700 999999',
        },
      };

      final service = DomesticProfileService(mock);
      final updated = await service.updateProfile(
        fullName: 'Jamie Home Updated',
        email: 'jamie.new@example.com',
        countryCode: '+44',
        mobileNumber: '7700 999999',
      );

      expect(mock.lastPutPath, equals(DomesticApiList.profile));
      expect(mock.lastPutData, equals({
        'fullName': 'Jamie Home Updated',
        'email': 'jamie.new@example.com',
        'countryCode': '+44',
        'mobileNumber': '7700 999999',
      }));
      expect(updated.fullName, equals('Jamie Home Updated'));
      expect(updated.email, equals('jamie.new@example.com'));
    });
  });

  group('Module 2: Domestic Properties APIs', () {
    test('loadProperties calls GET /api/home/properties?page=1&limit=20', () async {
      final mock = MockDomesticApiClient();
      mock.getReturnValue = {
        'success': true,
        'data': [
          {
            'id': 'prop-101',
            'name': 'Main Cottage',
            'addressLine': '12 Hill Road',
            'city': 'Bristol',
            'postcode': 'BS1 5TL',
            'country': 'UK',
            'type': 'Cottage',
            'isDefault': true,
          },
        ],
      };

      final provider = DomesticPropertyProvider(mock);
      await provider.loadProperties();

      expect(mock.lastGetPath, equals(DomesticApiList.properties));
      expect(mock.lastGetQueryParams, equals({'page': 1, 'limit': 20}));
      expect(provider.properties.length, equals(1));
      expect(provider.properties.first.name, equals('Main Cottage'));
      expect(provider.defaultProperty?.id, equals('prop-101'));
    });

    test('addProperty calls POST /api/home/properties', () async {
      final mock = MockDomesticApiClient();
      mock.postReturnValue = {
        'success': true,
        'data': {
          'id': 'prop-102',
          'propertyName': 'Town Villa',
          'address': '45 Park Ave, London, SW1',
          'propertyType': 'Villa',
          'isDefault': false,
        },
      };

      final provider = DomesticPropertyProvider(mock);
      final prop = PropertyModel(
        id: 'temp-id',
        name: 'Town Villa',
        addressLine: '45 Park Ave',
        city: 'London',
        postcode: 'SW1',
        country: 'UK',
        type: 'Villa',
        isDefault: false,
      );

      final success = await provider.addProperty(prop);
      expect(mock.lastPostPath, equals(DomesticApiList.properties));
      expect(mock.lastPostData, equals({
        'propertyName': 'Town Villa',
        'address': '45 Park Ave, London, SW1, UK',
        'propertyType': 'Villa',
        'isDefault': false,
      }));
      expect(success, isTrue);
    });

    test('updateProperty calls PUT /api/home/properties/:id', () async {
      final mock = MockDomesticApiClient();
      mock.putReturnValue = {
        'success': true,
        'data': {
          'id': 'prop-101',
          'propertyName': 'Renovated Villa',
          'address': '45 Park Ave, London, SW1, UK',
          'propertyType': 'Villa',
          'isDefault': true,
        },
      };

      final provider = DomesticPropertyProvider(mock);
      final success = await provider.updateProperty(
        PropertyModel(
          id: 'prop-101',
          name: 'Renovated Villa',
          addressLine: '45 Park Ave',
          city: 'London',
          postcode: 'SW1',
          country: 'UK',
          type: 'Villa',
          isDefault: true,
        ),
      );

      expect(mock.lastPutPath, equals(DomesticApiList.property('prop-101')));
      expect(success, isTrue);
    });

    test('setDefaultProperty calls PATCH /api/home/properties/:id/default', () async {
      final mock = MockDomesticApiClient();
      mock.patchReturnValue = {'success': true};

      final provider = DomesticPropertyProvider(mock);
      await provider.addProperty(
        PropertyModel(id: 'p1', name: 'Home 1', addressLine: 'Addr 1', city: 'London', postcode: 'SW1', type: 'House', isDefault: true),
      );
      await provider.addProperty(
        PropertyModel(id: 'p2', name: 'Home 2', addressLine: 'Addr 2', city: 'London', postcode: 'SW2', type: 'House', isDefault: false),
      );

      final success = await provider.setDefaultProperty('p2');
      expect(mock.lastPatchPath, equals(DomesticApiList.defaultProperty('p2')));
      expect(success, isTrue);
      expect(provider.defaultProperty?.id, equals('p2'));
    });

    test('deleteProperty calls DELETE /api/home/properties/:id', () async {
      final mock = MockDomesticApiClient();
      mock.deleteReturnValue = {'success': true};

      final provider = DomesticPropertyProvider(mock);
      await provider.addProperty(
        PropertyModel(id: 'p1', name: 'Home 1', addressLine: 'Addr 1', city: 'London', postcode: 'SW1', type: 'House'),
      );

      final success = await provider.deleteProperty('p1');
      expect(mock.lastDeletePath, equals(DomesticApiList.property('p1')));
      expect(success, isTrue);
    });
  });

  group('Module 3: Domestic Invoices 501 Handling', () {
    test('DomesticInvoiceProvider handles HTTP 501 gracefully with clear unavailable message', () async {
      final mock = MockDomesticApiClient();
      mock.errorToThrow = ApiException('Feature not implemented yet', 501);

      final provider = DomesticInvoiceProvider(apiClient: mock);
      await provider.fetchInvoices();

      expect(mock.lastGetPath, equals(DomesticApiList.invoices));
      expect(provider.isLoading, isFalse);
      expect(provider.isFeatureUnavailable, isTrue);
      expect(provider.invoices, isEmpty);
      expect(provider.errorMessage, contains('unavailable'));
    });
  });

  group('Module 4: Domestic Notifications APIs', () {
    test('NotificationRepository calls domestic notification endpoints', () async {
      final mock = MockDomesticApiClient();
      mock.getReturnValue = {
        'success': true,
        'data': [
          {
            'id': 'notif-1',
            'title': 'Service Update',
            'message': 'Plumber assigned',
            'read': false,
            'createdAt': '2026-11-04T12:00:00Z',
          },
        ],
      };

      final repo = NotificationRepository(mock);
      await repo.fetchDomesticNotifications(page: 1, limit: 20);
      expect(mock.lastGetPath, equals(DomesticApiList.notifications));
      expect(mock.lastGetQueryParams, equals({'page': 1, 'limit': 20}));

      mock.patchReturnValue = {'success': true};
      await repo.markDomesticNotificationAsRead('notif-1');
      expect(mock.lastPatchPath, equals(DomesticApiList.markNotificationRead('notif-1')));

      await repo.markAllDomesticNotificationsAsRead();
      expect(mock.lastPatchPath, equals(DomesticApiList.markAllNotificationsRead));

      mock.getReturnValue = {'unreadCount': 5};
      final count = await repo.getDomesticUnreadCount();
      expect(mock.lastGetPath, equals(DomesticApiList.unreadCount));
      expect(count, equals(5));
    });

    test('NotificationProvider routes to domestic repository when isDomestic is true', () async {
      final mock = MockDomesticApiClient();
      mock.getReturnValue = {
        'notifications': [],
        'unreadCount': 0,
      };

      final repo = NotificationRepository(mock);
      final provider = NotificationProvider(repo);
      provider.setDomestic(true);

      await provider.fetchNotifications();
      expect(mock.allGetPaths, contains(DomesticApiList.notifications));
      expect(mock.allGetPaths, contains(DomesticApiList.unreadCount));
    });
  });

  group('Module 5: Domestic Help & Support APIs', () {
    test('fetchDomesticSupportContact calls GET /api/home/support', () async {
      final mock = MockDomesticApiClient();
      mock.getReturnValue = {
        'email': 'support@fixora.co.uk',
        'phone': '+44 20 1234 5678',
        'website': 'https://fixora.co.uk',
      };

      final provider = SupportProvider(apiClient: mock);
      final contact = await provider.fetchDomesticSupportContact();

      expect(mock.lastGetPath, equals(DomesticApiList.support));
      expect(contact?.email, equals('support@fixora.co.uk'));
      expect(contact?.phone, equals('+44 20 1234 5678'));
      expect(contact?.website, equals('https://fixora.co.uk'));
      expect(provider.domesticSupportContact?.phone, equals('+44 20 1234 5678'));
    });

    test('submitDomesticTicket calls POST /api/home/support/tickets', () async {
      final mock = MockDomesticApiClient();
      mock.postReturnValue = {
        'success': true,
        'data': {
          'id': 'tkt_999',
          'subject': 'App Issue',
          'description': 'Facing issue while creating service request.',
          'ticketNumber': 'TKT-2026-999',
          'status': 'Open',
          'createdAt': '2026-11-04T12:00:00Z',
        },
      };

      final provider = SupportProvider(apiClient: mock);
      final ticket = await provider.submitDomesticTicket(
        subject: 'App Issue',
        description: 'Facing issue while creating service request.',
      );

      expect(mock.lastPostPath, equals(DomesticApiList.supportTickets));
      expect(mock.lastPostData, equals({
        'subject': 'App Issue',
        'description': 'Facing issue while creating service request.',
      }));
      expect(ticket?.ticketNumber, equals('TKT-2026-999'));
      expect(provider.submittedTicketNumber, equals('TKT-2026-999'));
      expect(provider.domesticTickets.length, equals(1));
    });

    test('fetchDomesticTickets calls GET /api/home/support/tickets?page=1&limit=20', () async {
      final mock = MockDomesticApiClient();
      mock.getReturnValue = {
        'tickets': [
          {
            'id': 'tkt_1',
            'subject': 'Billing Query',
            'description': 'Need VAT invoice',
            'status': 'Resolved',
            'createdAt': '2026-11-01',
          },
        ],
      };

      final provider = SupportProvider(apiClient: mock);
      final tickets = await provider.fetchDomesticTickets(page: 1, limit: 20);

      expect(mock.lastGetPath, equals(DomesticApiList.supportTickets));
      expect(mock.lastGetQueryParams, equals({'page': 1, 'limit': 20}));
      expect(tickets.length, equals(1));
      expect(tickets.first.subject, equals('Billing Query'));
    });

    test('fetchDomesticTicketDetails calls GET /api/home/support/tickets/:id', () async {
      final mock = MockDomesticApiClient();
      mock.getReturnValue = {
        'data': {
          'id': 'tkt_1',
          'subject': 'Billing Query Details',
          'description': 'Need VAT invoice copy',
          'status': 'Resolved',
          'createdAt': '2026-11-01',
        },
      };

      final provider = SupportProvider(apiClient: mock);
      final details = await provider.fetchDomesticTicketDetails('tkt_1');

      expect(mock.lastGetPath, equals(DomesticApiList.supportTicketDetails('tkt_1')));
      expect(details?.subject, equals('Billing Query Details'));
    });
  });

  group('Module 6: Domestic App Settings APIs', () {
    test('GET /api/home/settings and PUT /api/home/settings', () async {
      final mock = MockDomesticApiClient();
      mock.getReturnValue = {
        'languagePreference': 'en',
        'notificationPreferences': {
          'pushNotifications': true,
          'bookingUpdates': true,
          'paymentUpdates': true,
          'emailNotifications': true,
          'promotionalNotifications': false,
        },
      };

      final service = DomesticSettingsService(mock);
      final settings = await service.getSettings();

      expect(mock.lastGetPath, equals(DomesticApiList.settings));
      expect(settings['languagePreference'], equals('en'));
      expect(settings['notificationPreferences']['bookingUpdates'], isTrue);

      mock.putReturnValue = {
        'success': true,
        'languagePreference': 'ml',
        'notificationPreferences': {
          'pushNotifications': false,
          'bookingUpdates': true,
          'paymentUpdates': false,
          'emailNotifications': true,
          'promotionalNotifications': true,
        },
      };

      final updated = await service.updateSettings({
        'languagePreference': 'ml',
        'pushNotifications': false,
        'bookingUpdates': true,
        'paymentUpdates': false,
        'emailNotifications': true,
        'promotionalNotifications': true,
      });

      expect(mock.lastPutPath, equals(DomesticApiList.settings));
      expect(mock.lastPutData['languagePreference'], equals('ml'));
      expect(updated['languagePreference'], equals('ml'));
    });
  });
}
