import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:fixora_requester/requester/models/profile_model.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/providers/category_provider.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/shared/providers/auth_provider.dart';
import 'package:fixora_requester/requester/providers/domestic_property_provider.dart';
import 'package:fixora_requester/requester/repositories/category_repository.dart';
import 'package:fixora_requester/shared/repositories/notification_repository.dart';
import 'package:fixora_requester/shared/repositories/auth_repository.dart';
import 'package:fixora_requester/shared/api/api_client.dart';
import 'package:fixora_requester/shared/services/auth_service.dart';
import 'package:fixora_requester/requester/services/category_service.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/profile/profile_account_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/company/company_information_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/company/edit_company_profile_screen.dart';
import 'package:fixora_requester/requester/screens/profile/domestic/profile/domestic_profile_screen.dart';
import 'package:fixora_requester/requester/widgets/home/requester_bottom_nav_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fixora_requester/shared/utils/shared_preferences_helper.dart';

void initTestLocalization(String langCode) {
  try {
    final file = File('assets/translations/$langCode.json');
    if (file.existsSync()) {
      final map = json.decode(file.readAsStringSync()) as Map<String, dynamic>;
      final stringMap = map.map((k, v) => MapEntry(k, v.toString()));
      Localization.load(
        Locale(langCode),
        translations: Translations(stringMap),
      );
    }
  } catch (_) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProfileModel mockCommercialProfile;

  setUp(() {
    initTestLocalization('en');
    SharedPreferences.setMockInitialValues({'is_domestic': false});
    mockCommercialProfile = ProfileModel(
      userId: 'comm_user_1',
      fullName: 'Jonathan Sterling',
      email: 'admin@versalaxis.com',
      phoneNumber: '+1 (555) 900-4050',
      companyName: 'VERSAL AXIS Ltd.',
      businessCategory: 'Asset Management',
      address: 'Level 42, Axis Tower, 100 Financial Way, London, EC2A 2BB',
      city: 'London',
      country: 'United Kingdom',
      pincode: 'EC2A 2BB',
      designation: 'Facility Director',
      registrationNumber: 'REG-AX-99283745',
      industry: 'Asset Management',
      website: 'www.versalaxis.com',
      companyType: 'Limited Liability',
      isVerified: true,
      notificationPreferences: NotificationPreferences(),
    );
  });

  group('ProfileModel Commercial Fields Serialization', () {
    test('ProfileModel parses commercial fields and serializes cleanly', () {
      final json = mockCommercialProfile.toJson();
      expect(json['companyName'], 'VERSAL AXIS Ltd.');
      expect(json['registrationNumber'], 'REG-AX-99283745');
      expect(json['industry'], 'Asset Management');
      expect(json['website'], 'www.versalaxis.com');
      expect(json['companyType'], 'Limited Liability');
      expect(json['isVerified'], true);

      final fromJson = ProfileModel.fromJson(json);
      expect(fromJson.companyName, 'VERSAL AXIS Ltd.');
      expect(fromJson.registrationNumber, 'REG-AX-99283745');
      expect(fromJson.industry, 'Asset Management');
      expect(fromJson.website, 'www.versalaxis.com');
      expect(fromJson.companyType, 'Limited Liability');
      expect(fromJson.isVerified, true);
    });

    test('ProfileModel copyWith updates fields without data loss', () {
      final updated = mockCommercialProfile.copyWith(
        companyName: 'Updated VERSAL AXIS',
        website: 'www.updated.com',
      );
      expect(updated.companyName, 'Updated VERSAL AXIS');
      expect(updated.website, 'www.updated.com');
      expect(updated.registrationNumber, 'REG-AX-99283745');
      expect(updated.industry, 'Asset Management');
    });
  });

  group('Commercial Profile Navigation Flow Tests', () {
    testWidgets(
      'Navigation Flow: Dashboard -> Company Information -> Edit Screen -> Save',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final profileProvider = ProfileProvider();
        profileProvider.setProfileForTesting(mockCommercialProfile);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<ProfileProvider>.value(
                value: profileProvider,
              ),
              ChangeNotifierProvider<CategoryProvider>(
                create: (_) => CategoryProvider(
                  CategoryRepository(CategoryService(ApiClient())),
                ),
              ),
              ChangeNotifierProvider<NotificationProvider>(
                create: (_) =>
                    NotificationProvider(NotificationRepository(ApiClient())),
              ),
              ChangeNotifierProvider<AuthProvider>(
                create: (_) => AuthProvider(
                  AuthRepository(AuthService(ApiClient())),
                  NotificationRepository(ApiClient()),
                ),
              ),
            ],
            child: const MaterialApp(home: AccountScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Step 1: In Dashboard, verify Company Information card is present
        expect(find.text('Company Information'), findsWidgets);
        expect(find.text('VERSAL AXIS Ltd.'), findsOneWidget);

        // Step 2: Tap Company Information card -> Navigates to CompanyInformationScreen
        await tester.tap(
          find.widgetWithText(InkWell, 'Company Information').first,
        );
        await tester.pumpAndSettle();

        // Verify CompanyInformationScreen is now displayed (NOT Edit screen)
        expect(find.byType(CompanyInformationScreen), findsOneWidget);
        expect(find.byType(EditCompanyProfileScreen), findsNothing);
        expect(find.text('Basic Info'), findsOneWidget);
        expect(find.text('COMPANY NAME'), findsOneWidget);
        expect(find.text('VERSAL AXIS Ltd.'), findsOneWidget);
        expect(find.text('REG-AX-99283745'), findsOneWidget);
        expect(find.text('Asset Management'), findsOneWidget);
        expect(find.text('Contact Details'), findsOneWidget);
        expect(find.text('admin@versalaxis.com'), findsOneWidget);
        expect(find.text('+1 (555) 900-4050'), findsOneWidget);
        expect(find.text('www.versalaxis.com'), findsOneWidget);
        expect(find.text('Address Details'), findsOneWidget);
        expect(find.text('REGISTERED ADDRESS'), findsOneWidget);
        expect(find.text('MAILING ADDRESS'), findsOneWidget);
        expect(find.text('Edit Information'), findsOneWidget);

        // Step 3: Tap 'Edit Information' button -> Navigates to EditCompanyProfileScreen
        await tester.tap(find.text('Edit Information'));
        await tester.pumpAndSettle();

        // Verify EditCompanyProfileScreen is now displayed
        expect(find.byType(EditCompanyProfileScreen), findsOneWidget);
        expect(find.text('Edit Company Profile'), findsOneWidget);
        expect(find.text('Company Identity'), findsOneWidget);
        expect(find.text('Cancel'), findsOneWidget);
        expect(find.text('Save Changes'), findsOneWidget);

        // Step 4: Tap Cancel -> returns to CompanyInformationScreen without saving
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(CompanyInformationScreen), findsOneWidget);

        // Step 5: Tap Back -> returns to AccountScreen
        await tester.tap(find.byIcon(Icons.chevron_left));
        await tester.pumpAndSettle();
        expect(find.byType(AccountScreen), findsOneWidget);

        // Step 6: Header direct 'Edit Company Profile' button directly opens EditCompanyProfileScreen
        await tester.tap(find.text('Edit Company Profile'));
        await tester.pumpAndSettle();
        expect(find.byType(EditCompanyProfileScreen), findsOneWidget);
      },
    );
  });

  group('Commercial Bottom Navigation Bar Tests', () {
    testWidgets(
      'Displays Home, Jobs, (+), Chat, Profile for commercial accounts',
      (tester) async {
        final commercialProvider = ProfileProvider();
        commercialProvider.setDomestic(false);

        int tappedIndex = -1;

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<ProfileProvider>.value(
                value: commercialProvider,
              ),
            ],
            child: MaterialApp(
              home: Scaffold(
                bottomNavigationBar: RequesterBottomNavWidget(
                  currentIndex: 3,
                  onTap: (index) => tappedIndex = index,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Jobs'), findsOneWidget);
        expect(find.text('Chat'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);
        expect(find.byKey(const ValueKey('bottom_nav_request_fab')), findsOneWidget);

        await tester.tap(find.text('Jobs'));
        expect(tappedIndex, 1);
      },
    );
  });

  group('Profile Separation Assurance Tests', () {
    testWidgets('Domestic vs Commercial profile routing separation', (
      tester,
    ) async {
      // 1. Domestic profile
      await SharedPreferencesHelper.saveAccountType('home');
      final domesticProvider = ProfileProvider();
      await domesticProvider.checkDomesticStatus();
      domesticProvider.setDomestic(true);
      domesticProvider.setProfileForTesting(
        ProfileModel(
          fullName: 'Domestic User',
          email: 'domestic@example.com',
          phoneNumber: '+44 1234567890',
          notificationPreferences: NotificationPreferences(),
        ),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ProfileProvider>.value(
              value: domesticProvider,
            ),
            ChangeNotifierProvider<DomesticPropertyProvider>(
              create: (_) => DomesticPropertyProvider(),
            ),
            ChangeNotifierProvider<AuthProvider>(
              create: (_) => AuthProvider(
                AuthRepository(AuthService(ApiClient())),
                NotificationRepository(ApiClient()),
              ),
            ),
            ChangeNotifierProvider<NotificationProvider>(
              create: (_) =>
                  NotificationProvider(NotificationRepository(ApiClient())),
            ),
          ],
          child: MaterialApp(
            home: Consumer<ProfileProvider>(
              builder: (_, p, __) {
                if (p.isDomestic) return const DomesticProfileScreen();
                return const AccountScreen();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DomesticProfileScreen), findsOneWidget);
      expect(find.byType(AccountScreen), findsNothing);

      // 2. Commercial profile
      await SharedPreferencesHelper.saveAccountType('commercial');
      final commercialProvider = ProfileProvider();
      await commercialProvider.checkDomesticStatus();
      commercialProvider.setDomestic(false);
      commercialProvider.setProfileForTesting(mockCommercialProfile);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ProfileProvider>.value(
              value: commercialProvider,
            ),
            ChangeNotifierProvider<CategoryProvider>(
              create: (_) => CategoryProvider(
                CategoryRepository(CategoryService(ApiClient())),
              ),
            ),
            ChangeNotifierProvider<AuthProvider>(
              create: (_) => AuthProvider(
                AuthRepository(AuthService(ApiClient())),
                NotificationRepository(ApiClient()),
              ),
            ),
          ],
          child: MaterialApp(
            home: Consumer<ProfileProvider>(
              builder: (_, p, __) {
                if (p.isDomestic) return const DomesticProfileScreen();
                return const AccountScreen();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AccountScreen), findsOneWidget);
      expect(find.byType(DomesticProfileScreen), findsNothing);
    });
  });
}
