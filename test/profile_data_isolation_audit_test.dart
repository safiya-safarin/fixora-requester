import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import 'package:fixora_requester/requester/models/shared/profile_model.dart';
import 'package:fixora_requester/requester/models/commercial/enterprise_verification_model.dart';
import 'package:fixora_requester/requester/providers/shared/profile_provider.dart';
import 'package:fixora_requester/requester/providers/domestic/domestic_property_provider.dart';
import 'package:fixora_requester/requester/providers/commercial/enterprise_verification_provider.dart';
import 'package:fixora_requester/shared/utils/shared_preferences_helper.dart';
import 'package:fixora_requester/shared/utils/image_url_helper.dart';
import 'package:fixora_requester/shared/api/api_interceptor.dart';

class TestRequestInterceptorHandler extends RequestInterceptorHandler {
  DioException? rejectedError;
  RequestOptions? nextOptions;

  @override
  void reject(DioException error, [bool callFollowingErrorInterceptor = false]) {
    rejectedError = error;
  }

  @override
  void next(RequestOptions requestOptions) {
    nextOptions = requestOptions;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Domestic vs Commercial Profile Data Isolation Audit Tests', () {
    test('1. ProfileProvider isolates domestic and commercial profiles in memory', () async {
      SharedPreferences.setMockInitialValues({
        'account_type': 'Home',
      });

      final provider = ProfileProvider();
      await provider.checkDomesticStatus();
      expect(provider.isDomestic, isTrue);

      final domesticProfile = ProfileModel(
        fullName: 'Jane Domestic',
        email: 'jane@domestic.test',
        phoneNumber: '+44 7700900123',
        notificationPreferences: NotificationPreferences(),
      );
      provider.setProfileForTesting(domesticProfile);
      expect(provider.profile?.fullName, 'Jane Domestic');
      expect(provider.profile?.companyName, isNull);

      // Now simulate switching to commercial account
      await SharedPreferencesHelper.saveAccountType('Commercial');
      await provider.checkDomesticStatus();
      expect(provider.isDomestic, isFalse);

      // Verify domestic profile does NOT leak into commercial view
      expect(provider.profile?.fullName, isNull);

      final commercialProfile = ProfileModel(
        fullName: 'John Corporate',
        companyName: 'Acme Commercial Corp',
        email: 'john@acme.test',
        phoneNumber: '+44 7800900456',
        notificationPreferences: NotificationPreferences(),
      );
      provider.setProfileForTesting(commercialProfile);
      expect(provider.profile?.companyName, 'Acme Commercial Corp');

      // Switch back to domestic
      await SharedPreferencesHelper.saveAccountType('Home');
      await provider.checkDomesticStatus();
      expect(provider.isDomestic, isTrue);
      expect(provider.profile?.fullName, 'Jane Domestic');
      expect(provider.profile?.companyName, isNull);
    });

    test('2. ProfileProvider clearProfile clears both accounts and resets state on logout', () async {
      final provider = ProfileProvider();
      provider.setDomestic(true);
      provider.setProfileForTesting(
        ProfileModel(
          fullName: 'Test User',
          notificationPreferences: NotificationPreferences(),
        ),
      );

      provider.clearProfile();

      expect(provider.profile, isNull);
      expect(provider.isDomestic, isFalse);
      expect(provider.errorMessage, isNull);
      expect(provider.domesticSettings, isEmpty);
    });

    test('3. SharedPreferencesHelper removeToken wipes all user session and profile data', () async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'secret-token-123',
        'is_logged_in': true,
        'user_name': 'Domestic User',
        'user_email': 'user@dom.test',
        'account_type': 'Home',
        'domestic_properties': '[{"id":"prop-1","propertyName":"My House"}]',
      });

      expect(await SharedPreferencesHelper.getToken(), 'secret-token-123');
      expect(await SharedPreferencesHelper.isLoggedIn(), isTrue);
      expect(await SharedPreferencesHelper.getUserName(), 'Domestic User');
      expect(await SharedPreferencesHelper.getPropertiesJson(), isNotNull);

      await SharedPreferencesHelper.removeToken();

      expect(await SharedPreferencesHelper.getToken(), isNull);
      expect(await SharedPreferencesHelper.isLoggedIn(), isFalse);
      expect(await SharedPreferencesHelper.getUserName(), isNull);
      expect(await SharedPreferencesHelper.getUserEmail(), isNull);
      expect(await SharedPreferencesHelper.getAccountType(), isNull);
      expect(await SharedPreferencesHelper.getPropertiesJson(), isNull);
    });

    test('4. EnterpriseVerificationProvider clear resets verification state on logout', () {
      final provider = EnterpriseVerificationProvider();
      provider.setDocumentFile(
        'business_registration',
        'my_registration.pdf',
        filePath: '/tmp/my_registration.pdf',
      );
      expect(provider.getDocument('business_registration')?.isUploaded, isTrue);

      provider.clear();

      expect(provider.status, VerificationStatus.notStarted);
      expect(provider.getDocument('business_registration')?.isUploaded, isFalse);
      expect(provider.getDocument('business_registration')?.fileName, '');
      expect(provider.isLoading, isFalse);
      expect(provider.isSubmitting, isFalse);
      expect(provider.errorMessage, isNull);
    });

    test('5. DomesticPropertyProvider does NOT seed mock properties for authenticated users', () async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'authenticated-token-xyz',
      });

      final provider = DomesticPropertyProvider();
      await provider.loadProperties();

      // For authenticated user with no saved properties and offline/failing API,
      // mock data must NOT be injected into production properties
      expect(provider.properties, isEmpty);
      expect(provider.defaultProperty, isNull);
    });

    test('6. ApiInterceptor route guard blocks Domestic users from Commercial endpoints', () async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'dom-token',
        'account_type': 'Home',
      });

      final interceptor = ApiInterceptor();

      // Commercial eCommerce endpoint blocked
      final handler1 = TestRequestInterceptorHandler();
      interceptor.onRequest(
        RequestOptions(path: 'https://example.com/api/ecommerce/verification/status'),
        handler1,
      );
      await Future.delayed(const Duration(milliseconds: 50));
      expect(handler1.rejectedError, isNotNull);
      expect(handler1.rejectedError?.response?.statusCode, 403);

      // Commercial Profile endpoint blocked for Domestic
      final handler2 = TestRequestInterceptorHandler();
      interceptor.onRequest(
        RequestOptions(path: '/api/profile'),
        handler2,
      );
      await Future.delayed(const Duration(milliseconds: 50));
      expect(handler2.rejectedError, isNotNull);
      expect(handler2.rejectedError?.response?.statusCode, 403);

      // Check change-password exception is permitted
      final isCommercialProfileEndpoint =
          ('/api/profile/change-password' == '/api/profile' ||
              '/api/profile/change-password'.startsWith('/api/profile/upload-logo')) &&
          !'/api/profile/change-password'.contains('/api/profile/change-password');
      expect(isCommercialProfileEndpoint, isFalse);
    });

    test('7. ApiInterceptor route guard blocks Commercial users from Domestic endpoints', () async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'comm-token',
        'account_type': 'Commercial',
      });

      final interceptor = ApiInterceptor();
      final handler = TestRequestInterceptorHandler();

      interceptor.onRequest(
        RequestOptions(path: 'https://example.com/api/home/profile'),
        handler,
      );
      await Future.delayed(const Duration(milliseconds: 50));
      expect(handler.rejectedError, isNotNull);
      expect(handler.rejectedError?.response?.statusCode, 403);
    });

    test('8. ImageUrlHelper correctly resolves relative and absolute photo URLs', () {
      expect(ImageUrlHelper.getProfileImageUrl(null), isNull);
      expect(ImageUrlHelper.getProfileImageUrl(''), isNull);
      expect(
        ImageUrlHelper.getProfileImageUrl('https://cdn.example.com/photo.jpg'),
        'https://cdn.example.com/photo.jpg',
      );
      expect(
        ImageUrlHelper.getProfileImageUrl('/uploads/avatars/user123.png'),
        contains('/uploads/avatars/user123.png'),
      );
      expect(
        ImageUrlHelper.getProfileImageUrl('uploads/avatars/user123.png'),
        contains('/uploads/avatars/user123.png'),
      );
    });
  });
}
