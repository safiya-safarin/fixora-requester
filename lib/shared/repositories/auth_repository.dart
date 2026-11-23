import '../api/api_client.dart';
import '../api/api_exception.dart';
import '../models/login_response.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/signup_response.dart';
import '../../requester/models/home_signup_response.dart';
import '../services/auth_service.dart';
import '../services/firebase_auth_service.dart';

class AuthRepository {
  final AuthService _authService;
  final FirebaseAuthService _firebaseAuthService = FirebaseAuthService();

  AuthRepository([AuthService? authService])
    : _authService = authService ?? AuthService(ApiClient());

  Future<LoginResponse> login(
    dynamic request, {
    bool isProvider = false,
  }) async {
    try {
      final responseData = await _authService.login(
        request,
        isProvider: isProvider,
      );
      var response = LoginResponse.fromJson(responseData);

      if (!isProvider &&
          response.success &&
          response.token != null &&
          (response.accountType == null || response.accountType!.isEmpty)) {
        final verifiedType = await resolveAccountType(response.token!);
        if (verifiedType != null) {
          final updatedUser = Map<String, dynamic>.from(response.user ?? {});
          updatedUser['accountType'] = verifiedType;
          if (verifiedType == 'Home') {
            updatedUser['requesterPropertyType'] = 'Domestic';
          } else if (verifiedType == 'Commercial') {
            updatedUser['requesterPropertyType'] = 'Commercial';
          }
          response = response.copyWith(
            accountType: verifiedType,
            requesterPropertyType: verifiedType == 'Home'
                ? 'Domestic'
                : (verifiedType == 'Commercial'
                      ? 'Commercial'
                      : response.requesterPropertyType),
            user: updatedUser,
          );
        }
      }

      return response;
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to parse login response: $e');
    }
  }

  Future<String?> resolveAccountType(String token) async {
    try {
      final res = await _authService.getHomeProfile(token);
      if (res is Map<String, dynamic>) {
        final data = res['data'];
        if (data is Map<String, dynamic>) {
          final type = data['accountType'] as String?;
          if (type != null &&
              (type.trim().toLowerCase() == 'home' ||
                  type.trim().toLowerCase() == 'domestic')) {
            return 'Home';
          }
        }
        if (res['success'] == true) {
          return 'Home';
        }
      }
      return 'Home';
    } on ApiException catch (e) {
      if (e.statusCode == 403 ||
          e.statusCode == 401 ||
          e.message.toLowerCase().contains(
            'domestic account access is required',
          )) {
        return 'Commercial';
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<SignupResponse> signup(
    dynamic request, {
    bool isProvider = false,
  }) async {
    try {
      final responseData = await _authService.signup(
        request,
        isProvider: isProvider,
      );
      return SignupResponse.fromJson(responseData);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to parse signup response: $e');
    }
  }

  Future<HomeSignupResponse> homeSignup(dynamic request) async {
    try {
      final responseData = await _authService.homeSignup(request);
      if (responseData is Map<String, dynamic>) {
        return HomeSignupResponse.fromJson(responseData);
      }
      throw ApiException('Invalid response format from home signup');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to parse home signup response: $e');
    }
  }

  Future<UserCredential?> googleLogin() async {
    try {
      return await _firebaseAuthService.signInWithGoogle();
    } catch (e) {
      throw ApiException('Google sign in failed: $e');
    }
  }

  Future<void> googleLogout() async {
    try {
      await _firebaseAuthService.signOut();
    } catch (e) {
      throw ApiException('Google sign out failed: $e');
    }
  }
}
