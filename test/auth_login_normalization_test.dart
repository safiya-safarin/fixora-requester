import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fixora_requester/shared/api/api_exception.dart';
import 'package:fixora_requester/shared/models/login_response.dart';
import 'package:fixora_requester/requester/models/requester_login_request.dart';
import 'package:fixora_requester/requester/models/home_signup_request.dart';
import 'package:fixora_requester/requester/models/requester_signup_request.dart';
import 'package:fixora_requester/shared/providers/auth_provider.dart';
import 'package:fixora_requester/shared/repositories/auth_repository.dart';
import 'package:fixora_requester/shared/repositories/notification_repository.dart';

class MockTestAuthRepository implements AuthRepository {
  List<dynamic> loginRequests = [];
  LoginResponse? successResponse;
  Map<String, Exception> emailExceptions = {};

  @override
  Future<LoginResponse> login(dynamic request, {bool isProvider = false}) async {
    loginRequests.add(request);
    final email = request.toJson()['email'] as String?;
    if (email != null && emailExceptions.containsKey(email)) {
      throw emailExceptions[email]!;
    }
    return successResponse ??
        LoginResponse(
          success: true,
          message: 'Login successful',
          token: 'mock-valid-token',
          accountType: 'Home',
          user: {'accountType': 'Home', 'email': email},
        );
  }

  @override
  Future<String?> resolveAccountType(String token) async => 'Home';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockTestNotificationRepository implements NotificationRepository {
  @override
  Future<void> registerFcmToken(String token) async {}

  @override
  Future<void> unregisterFcmToken() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  group('Fixora – Login Normalization & Provider Payload Fix Tests', () {
    test('3. RequesterLoginRequest trims email whitespace', () {
      final req = RequesterLoginRequest(
        companyEmail: '  user@example.com   ',
        password: 'Password123!',
      );
      final json = req.toJson();
      expect(json['email'], 'user@example.com');
      expect(json['password'], 'Password123!');
    });

    test('4. HomeSignupRequest trims and lowercases email', () {
      final req = HomeSignupRequest(
        fullName: '  Jane Doe  ',
        email: '  Jane.Doe@EXAMPLE.COM  ',
        countryCode: '+44',
        mobileNumber: '7999111222',
        password: 'Password123!',
        confirmPassword: 'Password123!',
        termsAccepted: true,
      );
      final json = req.toJson();
      expect(json['fullName'], 'Jane Doe');
      expect(json['email'], 'jane.doe@example.com');
    });

    test('5. RequesterSignupRequest trims and lowercases email', () {
      final req = RequesterSignupRequest(
        companyName: 'Acme Commercial',
        phone: '+447999888777',
        companyEmail: '  Acme@COMMERCIAL.COM  ',
        password: 'Password123!',
      );
      final json = req.toJson();
      expect(json['email'], 'acme@commercial.com');
    });

    test('6. AuthProvider.login sends lowercase email by default', () async {
      final mockRepo = MockTestAuthRepository();
      final mockNotif = MockTestNotificationRepository();
      final authProvider = AuthProvider(mockRepo, mockNotif);

      final success = await authProvider.login(
        '  User.Test@Example.COM  ',
        'Password123!',
        isHome: true,
      );

      expect(success, isTrue);
      expect(mockRepo.loginRequests.length, 1);
      final sentJson = mockRepo.loginRequests[0].toJson();
      expect(sentJson['email'], 'user.test@example.com');
    });

    test('7. AuthProvider.login retries with exact casing if lowercase fails on legacy account', () async {
      final mockRepo = MockTestAuthRepository();
      final mockNotif = MockTestNotificationRepository();

      // Lowercase returns 401 (not found in DB), but exact uppercase casing succeeds
      mockRepo.emailExceptions['legacy.user@example.com'] = ApiException(
        'Invalid Email or Password',
        401,
      );

      final authProvider = AuthProvider(mockRepo, mockNotif);

      final success = await authProvider.login(
        'Legacy.User@Example.COM',
        'Password123!',
        isHome: true,
      );

      expect(success, isTrue);
      expect(mockRepo.loginRequests.length, 2);
      expect(mockRepo.loginRequests[0].toJson()['email'], 'legacy.user@example.com');
      expect(mockRepo.loginRequests[1].toJson()['email'], 'Legacy.User@Example.COM');
    });

    test('8. AuthProvider.login does not retry if entered email is already lowercase', () async {
      final mockRepo = MockTestAuthRepository();
      final mockNotif = MockTestNotificationRepository();

      mockRepo.emailExceptions['bad.user@example.com'] = ApiException(
        'Invalid Email or Password',
        401,
      );

      final authProvider = AuthProvider(mockRepo, mockNotif);

      final success = await authProvider.login(
        'bad.user@example.com',
        'WrongPassword!',
        isHome: true,
      );

      expect(success, isFalse);
      expect(mockRepo.loginRequests.length, 1);
      expect(authProvider.errorMessage, contains('Invalid Email or Password'));
    });
  });
}

