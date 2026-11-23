import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:fixora_requester/shared/constants/app_colors.dart';
import 'package:fixora_requester/shared/screens/onboarding/onboarding_screen.dart';
import 'package:fixora_requester/requester/screens/auth/login_screen.dart';
import 'package:fixora_requester/shared/providers/auth_provider.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/shared/repositories/auth_repository.dart';
import 'package:fixora_requester/shared/repositories/notification_repository.dart';
import 'package:fixora_requester/shared/utils/shared_preferences_helper.dart';

class _MockOnboardingAuthRepo implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockOnboardingNotifRepo implements NotificationRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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

Widget buildOnboardingTestApp() {
  final authRepo = _MockOnboardingAuthRepo();
  final notifRepo = _MockOnboardingNotifRepo();
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(authRepo, notifRepo),
      ),
      ChangeNotifierProvider<NotificationProvider>(
        create: (_) => NotificationProvider(notifRepo),
      ),
    ],
    child: const MaterialApp(home: OnboardingScreen()),
  );
}

/// Build the onboarding app with injectable timing parameters
/// so timer-based tests finish in milliseconds rather than 30 seconds.
Widget buildOnboardingTestAppWithDuration({
  Duration autoAdvanceDuration = const Duration(milliseconds: 1000),
  Duration animationDuration = const Duration(milliseconds: 300),
}) {
  final authRepo = _MockOnboardingAuthRepo();
  final notifRepo = _MockOnboardingNotifRepo();
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(authRepo, notifRepo),
      ),
      ChangeNotifierProvider<NotificationProvider>(
        create: (_) => NotificationProvider(notifRepo),
      ),
    ],
    child: MaterialApp(
      home: OnboardingScreen(
        autoAdvanceDuration: autoAdvanceDuration,
        animationDuration: animationDuration,
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    initTestLocalization('en');
    SharedPreferences.setMockInitialValues({'onboarding_completed': false});
  });

  group('Onboarding UI & Content Rendering Tests', () {
    testWidgets('Renders Page 1 with correct typography and highlighted text', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildOnboardingTestApp());
      await tester.pumpAndSettle();

      // Verify Page 1 texts
      expect(find.textContaining('Every Service.'), findsOneWidget);
      expect(find.textContaining('One Connected'), findsOneWidget);
      expect(find.textContaining('Network.'), findsOneWidget);
      expect(
        find.text('Empowering service providers to manage, connect and grow.'),
        findsOneWidget,
      );

      // Verify Skip button is present
      expect(find.byKey(const Key('onboarding_skip_button')), findsOneWidget);

      // Verify Get Started button is NOT shown on page 1
      expect(
        find.byKey(const Key('onboarding_get_started_button')),
        findsNothing,
      );
    });

    testWidgets('Swiping to Page 2 updates content and active indicator', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildOnboardingTestApp());
      await tester.pumpAndSettle();

      // Swipe horizontally to Page 2
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();

      // Verify Page 2 texts
      expect(find.textContaining('Get More Quality'), findsOneWidget);
      expect(find.textContaining('Projects.'), findsOneWidget);
      expect(
        find.text(
          'Discover new opportunities, receive RFQs and connect with trusted businesses.',
        ),
        findsOneWidget,
      );

      // Skip button still accessible
      expect(find.byKey(const Key('onboarding_skip_button')), findsOneWidget);

      // Get Started button still not shown on page 2
      expect(
        find.byKey(const Key('onboarding_get_started_button')),
        findsNothing,
      );
    });

    testWidgets(
      'Swiping to Page 3 renders Get Started button and Sign In navigation',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildOnboardingTestApp());
        await tester.pumpAndSettle();

        // Swipe to Page 2 then Page 3
        await tester.drag(find.byType(PageView), const Offset(-400, 0));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(PageView), const Offset(-400, 0));
        await tester.pumpAndSettle();

        // Verify Page 3 texts
        expect(find.textContaining('Manage.'), findsOneWidget);
        expect(find.textContaining('Deliver.'), findsOneWidget);
        expect(find.textContaining('Grow.'), findsOneWidget);
        expect(
          find.text(
            'Organise your team, track projects and manage payments in one place.',
          ),
          findsOneWidget,
        );

        // Verify Get Started button is rendered
        expect(
          find.byKey(const Key('onboarding_get_started_button')),
          findsOneWidget,
        );
        expect(find.text('Get Started'), findsOneWidget);

        // Verify Sign In link is rendered
        expect(
          find.byKey(const Key('onboarding_sign_in_link')),
          findsOneWidget,
        );
        expect(find.text('Sign In'), findsOneWidget);
        expect(find.textContaining('Already have an account?'), findsOneWidget);
      },
    );
  });

  group('Onboarding Navigation & Completion Logic Tests', () {
    testWidgets(
      'Tapping Skip completes onboarding and navigates to LoginScreen',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildOnboardingTestApp());
        await tester.pumpAndSettle();

        final skipButton = find.byKey(const Key('onboarding_skip_button'));
        expect(skipButton, findsOneWidget);

        await tester.tap(skipButton);
        await tester.pumpAndSettle();

        // Verify navigation to LoginScreen
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byType(OnboardingScreen), findsNothing);

        // Verify onboarding marked completed in SharedPreferences
        final completed =
            await SharedPreferencesHelper.getOnboardingCompleted();
        expect(completed, isTrue);
      },
    );

    testWidgets(
      'Tapping Get Started on Page 3 completes onboarding and navigates to LoginScreen',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildOnboardingTestApp());
        await tester.pumpAndSettle();

        // Navigate to page 3
        await tester.drag(find.byType(PageView), const Offset(-400, 0));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(PageView), const Offset(-400, 0));
        await tester.pumpAndSettle();

        final getStartedButton = find.byKey(
          const Key('onboarding_get_started_button'),
        );
        expect(getStartedButton, findsOneWidget);

        await tester.tap(getStartedButton);
        await tester.pumpAndSettle();

        // Verify navigation to LoginScreen
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byType(OnboardingScreen), findsNothing);

        // Verify onboarding marked completed
        final completed =
            await SharedPreferencesHelper.getOnboardingCompleted();
        expect(completed, isTrue);
      },
    );

    testWidgets(
      'Tapping Sign In on Page 3 completes onboarding and navigates to LoginScreen',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildOnboardingTestApp());
        await tester.pumpAndSettle();

        // Navigate to page 3
        await tester.drag(find.byType(PageView), const Offset(-400, 0));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(PageView), const Offset(-400, 0));
        await tester.pumpAndSettle();

        final signInLink = find.byKey(const Key('onboarding_sign_in_link'));
        expect(signInLink, findsOneWidget);

        await tester.tap(signInLink);
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
        final completed =
            await SharedPreferencesHelper.getOnboardingCompleted();
        expect(completed, isTrue);
      },
    );
  });

  group('Onboarding Responsive Layout Verification Tests', () {
    testWidgets(
      'Renders cleanly on small mobile (320 x 600) without overflow',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 600));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildOnboardingTestApp());
        await tester.pumpAndSettle();

        // Page 1
        expect(find.textContaining('Every Service.'), findsOneWidget);

        // Page 2
        await tester.drag(find.byType(PageView), const Offset(-330, 0));
        await tester.pumpAndSettle();
        expect(find.textContaining('Get More Quality'), findsOneWidget);

        // Page 3
        await tester.drag(find.byType(PageView), const Offset(-330, 0));
        await tester.pumpAndSettle();
        expect(find.textContaining('Manage.'), findsOneWidget);
        expect(
          find.byKey(const Key('onboarding_get_started_button')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Renders cleanly on landscape orientation (800 x 400) without overflow',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildOnboardingTestApp());
        await tester.pumpAndSettle();

        // Page 1
        expect(find.textContaining('Every Service.'), findsOneWidget);

        // Page 2
        await tester.drag(find.byType(PageView), const Offset(-810, 0));
        await tester.pumpAndSettle();
        expect(find.textContaining('Get More Quality'), findsOneWidget);

        // Page 3
        await tester.drag(find.byType(PageView), const Offset(-810, 0));
        await tester.pumpAndSettle();
        expect(find.textContaining('Manage.'), findsOneWidget);
        expect(
          find.byKey(const Key('onboarding_get_started_button')),
          findsOneWidget,
        );
      },
    );

    testWidgets('Renders cleanly on tablet screen (800 x 1200)', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildOnboardingTestApp());
      await tester.pumpAndSettle();

      expect(find.textContaining('Every Service.'), findsOneWidget);

      await tester.drag(find.byType(PageView), const Offset(-810, 0));
      await tester.pumpAndSettle();
      expect(find.textContaining('Get More Quality'), findsOneWidget);

      await tester.drag(find.byType(PageView), const Offset(-810, 0));
      await tester.pumpAndSettle();
      expect(find.textContaining('Manage.'), findsOneWidget);
      expect(
        find.byKey(const Key('onboarding_get_started_button')),
        findsOneWidget,
      );
    });
  });

  group('Onboarding Theme Color Consistency Tests', () {
    testWidgets(
      'Page 1: Highlighted title & active indicator use AppColors.primary (no lime green)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildOnboardingTestApp());
        await tester.pumpAndSettle();

        // 1. Check title TextSpan color
        final richTextFinder = find.byType(RichText);
        bool foundHighlightedPrimary = false;
        bool foundOldLimeGreen = false;

        for (final element in richTextFinder.evaluate()) {
          final widget = element.widget as RichText;
          widget.text.visitChildren((span) {
            if (span is TextSpan) {
              if (span.text != null && span.text!.contains('One Connected')) {
                if (span.style?.color == AppColors.primary) {
                  foundHighlightedPrimary = true;
                }
                if (span.style?.color == const Color(0xFF9AE66E)) {
                  foundOldLimeGreen = true;
                }
              }
            }
            return true;
          });
        }

        expect(foundHighlightedPrimary, isTrue);
        expect(foundOldLimeGreen, isFalse);

        // 2. Check active indicator color
        final indicators = tester.widgetList<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        final firstIndicator = indicators.first;
        final decoration = firstIndicator.decoration as BoxDecoration;
        expect(decoration.color, AppColors.primary);
      },
    );

    testWidgets(
      'Page 2: Highlighted title & active indicator use AppColors.primary',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildOnboardingTestApp());
        await tester.pumpAndSettle();

        // Swipe to Page 2
        await tester.drag(find.byType(PageView), const Offset(-400, 0));
        await tester.pumpAndSettle();

        // 1. Check title TextSpan color
        final richTextFinder = find.byType(RichText);
        bool foundHighlightedPrimary = false;
        bool foundOldLimeGreen = false;

        for (final element in richTextFinder.evaluate()) {
          final widget = element.widget as RichText;
          widget.text.visitChildren((span) {
            if (span is TextSpan) {
              if (span.text != null && span.text!.contains('Projects.')) {
                if (span.style?.color == AppColors.primary) {
                  foundHighlightedPrimary = true;
                }
                if (span.style?.color == const Color(0xFF9AE66E)) {
                  foundOldLimeGreen = true;
                }
              }
            }
            return true;
          });
        }

        expect(foundHighlightedPrimary, isTrue);
        expect(foundOldLimeGreen, isFalse);

        // 2. Check active indicator (second bar is active)
        final indicators = tester
            .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
            .toList();
        final secondIndicator = indicators[1];
        final decoration = secondIndicator.decoration as BoxDecoration;
        expect(decoration.color, AppColors.primary);
      },
    );

    testWidgets(
      'Page 3: Highlighted title, indicator, Get Started button & Sign In link use AppColors.primary',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildOnboardingTestApp());
        await tester.pumpAndSettle();

        // Swipe to Page 3
        await tester.drag(find.byType(PageView), const Offset(-400, 0));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(PageView), const Offset(-400, 0));
        await tester.pumpAndSettle();

        // 1. Check title TextSpan color
        final richTextFinder = find.byType(RichText);
        bool foundHighlightedPrimary = false;
        bool foundOldLimeGreen = false;

        for (final element in richTextFinder.evaluate()) {
          final widget = element.widget as RichText;
          widget.text.visitChildren((span) {
            if (span is TextSpan) {
              if (span.text != null && span.text!.contains('Grow.')) {
                if (span.style?.color == AppColors.primary) {
                  foundHighlightedPrimary = true;
                }
                if (span.style?.color == const Color(0xFF9AE66E)) {
                  foundOldLimeGreen = true;
                }
              }
            }
            return true;
          });
        }

        expect(foundHighlightedPrimary, isTrue);
        expect(foundOldLimeGreen, isFalse);

        // 2. Check active indicator (third bar is active)
        final indicators = tester
            .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
            .toList();
        final thirdIndicator = indicators[2];
        final decoration = thirdIndicator.decoration as BoxDecoration;
        expect(decoration.color, AppColors.primary);

        // 3. Check Get Started button border and text color
        final getStartedGesture = tester.widget<GestureDetector>(
          find.byKey(const Key('onboarding_get_started_button')),
        );
        final getStartedContainer = getStartedGesture.child as Container;
        final btnDec = getStartedContainer.decoration as BoxDecoration;
        final border = btnDec.border as Border;
        expect(border.top.color, AppColors.primary);

        final getStartedText = tester.widget<Text>(find.text('Get Started'));
        expect(getStartedText.style?.color, AppColors.primary);

        // 4. Check Sign In link text and underline color
        final signInText = tester.widget<Text>(find.text('Sign In'));
        expect(signInText.style?.color, AppColors.primary);
        expect(signInText.style?.decorationColor, AppColors.primary);
      },
    );
  });

  // ════════════════════════════════════════════════════════════════════════════
  // Centered Pill & Dot Indicator Tests
  // ════════════════════════════════════════════════════════════════════════════
  group('Onboarding Centered Pill & Dot Indicators Tests', () {
    testWidgets(
      'Page 1: Indicator group is centered; dot 0 is teal pill, dots 1 & 2 are dark teal circles',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildOnboardingTestApp());
        await tester.pumpAndSettle();

        // 1. Center alignment verification
        final indicatorGroupFinder = find.byKey(
          const Key('onboarding_page_indicators'),
        );
        expect(indicatorGroupFinder, findsOneWidget);
        final center = tester.getCenter(indicatorGroupFinder);
        expect((center.dx - 390 / 2).abs(), lessThan(1.0));

        // 2. Active pill vs inactive dots dimensions & colors
        final indicators = tester
            .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
            .toList();
        expect(indicators.length, 3);

        // Indicator 0: Active pill (width: 26, height: 6, color: primary teal)
        expect(
          indicators[0].constraints,
          const BoxConstraints.tightFor(width: 26.0, height: 6.0),
        );
        final dec0 = indicators[0].decoration as BoxDecoration;
        expect(dec0.color, AppColors.primary);

        // Indicator 1: Inactive circular dot (width: 6, height: 6, color: muted teal)
        expect(
          indicators[1].constraints,
          const BoxConstraints.tightFor(width: 6.0, height: 6.0),
        );
        final dec1 = indicators[1].decoration as BoxDecoration;
        expect(dec1.color, const Color(0xFF1E3A37));

        // Indicator 2: Inactive circular dot (width: 6, height: 6, color: muted teal)
        expect(
          indicators[2].constraints,
          const BoxConstraints.tightFor(width: 6.0, height: 6.0),
        );
        final dec2 = indicators[2].decoration as BoxDecoration;
        expect(dec2.color, const Color(0xFF1E3A37));
      },
    );

    testWidgets(
      'Page 2: Indicator group is centered; dot 1 is teal pill, dots 0 & 2 are dark teal circles',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildOnboardingTestApp());
        await tester.pumpAndSettle();

        // Swipe to Page 2
        await tester.drag(find.byType(PageView), const Offset(-400, 0));
        await tester.pumpAndSettle();

        // Center alignment
        final center = tester.getCenter(
          find.byKey(const Key('onboarding_page_indicators')),
        );
        expect((center.dx - 390 / 2).abs(), lessThan(1.0));

        final indicators = tester
            .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
            .toList();

        // Indicator 0: Inactive dot
        expect(
          indicators[0].constraints,
          const BoxConstraints.tightFor(width: 6.0, height: 6.0),
        );
        expect(
          (indicators[0].decoration as BoxDecoration).color,
          const Color(0xFF1E3A37),
        );

        // Indicator 1: Active pill
        expect(
          indicators[1].constraints,
          const BoxConstraints.tightFor(width: 26.0, height: 6.0),
        );
        expect(
          (indicators[1].decoration as BoxDecoration).color,
          AppColors.primary,
        );

        // Indicator 2: Inactive dot
        expect(
          indicators[2].constraints,
          const BoxConstraints.tightFor(width: 6.0, height: 6.0),
        );
        expect(
          (indicators[2].decoration as BoxDecoration).color,
          const Color(0xFF1E3A37),
        );
      },
    );

    testWidgets(
      'Page 3: Indicator group is centered; dot 2 is teal pill, dots 0 & 1 are dark teal circles',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildOnboardingTestApp());
        await tester.pumpAndSettle();

        // Swipe to Page 3
        await tester.drag(find.byType(PageView), const Offset(-400, 0));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(PageView), const Offset(-400, 0));
        await tester.pumpAndSettle();

        // Center alignment
        final center = tester.getCenter(
          find.byKey(const Key('onboarding_page_indicators')),
        );
        expect((center.dx - 390 / 2).abs(), lessThan(1.0));

        final indicators = tester
            .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
            .toList();

        // Indicator 0: Inactive dot
        expect(
          indicators[0].constraints,
          const BoxConstraints.tightFor(width: 6.0, height: 6.0),
        );
        expect(
          (indicators[0].decoration as BoxDecoration).color,
          const Color(0xFF1E3A37),
        );

        // Indicator 1: Inactive dot
        expect(
          indicators[1].constraints,
          const BoxConstraints.tightFor(width: 6.0, height: 6.0),
        );
        expect(
          (indicators[1].decoration as BoxDecoration).color,
          const Color(0xFF1E3A37),
        );

        // Indicator 2: Active pill
        expect(
          indicators[2].constraints,
          const BoxConstraints.tightFor(width: 26.0, height: 6.0),
        );
        expect(
          (indicators[2].decoration as BoxDecoration).color,
          AppColors.primary,
        );
      },
    );

    testWidgets(
      'Responsive centering across small mobile, tablet and landscape layouts',
      (tester) async {
        const screens = [
          Size(320, 600), // Small mobile
          Size(390, 844), // Standard mobile
          Size(768, 1024), // Tablet portrait
          Size(800, 400), // Landscape mobile
        ];

        for (final size in screens) {
          await tester.binding.setSurfaceSize(size);
          await tester.pumpWidget(buildOnboardingTestApp());
          await tester.pumpAndSettle();

          final center = tester.getCenter(
            find.byKey(const Key('onboarding_page_indicators')),
          );
          expect(
            (center.dx - size.width / 2).abs(),
            lessThan(1.0),
            reason:
                'Indicators must be centered horizontally on screen width ${size.width}',
          );
        }
        await tester.binding.setSurfaceSize(null);
      },
    );
  });

  // ════════════════════════════════════════════════════════════════════════════
  // Auto-Advance Timer Behaviour Tests
  // ════════════════════════════════════════════════════════════════════════════
  group('Onboarding Auto-Advance Timer Tests', () {
    const kAutoAdvance = Duration(milliseconds: 1000);
    const kAnimDuration = Duration(milliseconds: 300);
    const kAnimSettle = Duration(milliseconds: 350);

    test(
      'Default autoAdvanceDuration is exactly 10 seconds with 500ms animation',
      () {
        const screen = OnboardingScreen();
        expect(screen.autoAdvanceDuration, const Duration(seconds: 10));
        expect(screen.animationDuration, const Duration(milliseconds: 500));
      },
    );

    // Helper: returns the index (0-based) of the active indicator bar.
    // The active bar is the AnimatedContainer whose BoxDecoration color equals AppColors.primary.
    int activeIndicatorIndex(WidgetTester tester) {
      final bars = tester
          .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
          .toList();
      for (int i = 0; i < bars.length; i++) {
        final dec = bars[i].decoration as BoxDecoration;
        if (dec.color == AppColors.primary) return i;
      }
      return -1;
    }

    testWidgets('1. Auto-advances from Page 1 → Page 2 after one interval', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildOnboardingTestAppWithDuration(
          autoAdvanceDuration: kAutoAdvance,
          animationDuration: kAnimDuration,
        ),
      );
      await tester.pump();

      // Page 1 is active initially: indicator 0 lit.
      expect(activeIndicatorIndex(tester), 0);

      // Fire timer tick
      await tester.pump(kAutoAdvance);
      // Settle animation
      await tester.pump(kAnimSettle);

      // Page 2 is now active: indicator 1 lit.
      expect(activeIndicatorIndex(tester), 1);
    });

    testWidgets(
      '2. Auto-advances from Page 2 → Page 3 after a second interval',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          buildOnboardingTestAppWithDuration(
            autoAdvanceDuration: kAutoAdvance,
            animationDuration: kAnimDuration,
          ),
        );
        await tester.pump();

        // Interval 1 → Page 2
        await tester.pump(kAutoAdvance);
        await tester.pump(kAnimSettle);
        expect(activeIndicatorIndex(tester), 1);

        // Interval 2 → Page 3
        await tester.pump(kAutoAdvance);
        await tester.pump(kAnimSettle);
        expect(activeIndicatorIndex(tester), 2);

        // Get Started button rendered on Page 3
        expect(
          find.byKey(const Key('onboarding_get_started_button')),
          findsOneWidget,
        );
      },
    );

    testWidgets('3. Auto-advances from Page 3 → Page 1 (continuous loop)', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildOnboardingTestAppWithDuration(
          autoAdvanceDuration: kAutoAdvance,
          animationDuration: kAnimDuration,
        ),
      );
      await tester.pump();

      // Three intervals: 0 → 1 → 2 → 0 (continuous loop)
      for (int i = 0; i < 3; i++) {
        await tester.pump(kAutoAdvance);
        await tester.pump(kAnimSettle);
      }

      // Back on Page 1
      expect(activeIndicatorIndex(tester), 0);
    });

    testWidgets('4. Manual swipe resets the timer — no premature advance', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildOnboardingTestAppWithDuration(
          autoAdvanceDuration: kAutoAdvance,
          animationDuration: kAnimDuration,
        ),
      );
      await tester.pump();
      expect(activeIndicatorIndex(tester), 0); // Page 1

      // Wait 60% of the interval then swipe manually to Page 2
      await tester.pump(const Duration(milliseconds: 600));
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pump(kAnimSettle);
      expect(activeIndicatorIndex(tester), 1); // Page 2

      // Wait 60% of interval again — timer was reset, so still on Page 2
      await tester.pump(const Duration(milliseconds: 600));
      expect(activeIndicatorIndex(tester), 1); // still Page 2

      // Complete full interval from the swipe — auto-advances to Page 3
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(kAnimSettle);
      expect(activeIndicatorIndex(tester), 2); // Page 3
    });

    testWidgets('5. Active page indicator stays in sync after auto-advance', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildOnboardingTestAppWithDuration(
          autoAdvanceDuration: kAutoAdvance,
          animationDuration: kAnimDuration,
        ),
      );
      await tester.pump();

      // Indicator 0 active on Page 1
      expect(activeIndicatorIndex(tester), 0);

      // Advance to Page 2
      await tester.pump(kAutoAdvance);
      await tester.pump(kAnimSettle);
      expect(activeIndicatorIndex(tester), 1);

      // Advance to Page 3
      await tester.pump(kAutoAdvance);
      await tester.pump(kAnimSettle);
      expect(activeIndicatorIndex(tester), 2);
    });

    testWidgets(
      '6. Background lifecycle pauses timer; foreground resumes countdown',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          buildOnboardingTestAppWithDuration(
            autoAdvanceDuration: kAutoAdvance,
            animationDuration: kAnimDuration,
          ),
        );
        await tester.pump();
        expect(activeIndicatorIndex(tester), 0); // Page 1

        // App goes to background
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();

        // Advance fake time while paused — page should NOT change
        await tester.pump(kAutoAdvance * 2);
        await tester.pump(kAnimSettle);
        expect(activeIndicatorIndex(tester), 0); // Still Page 1

        // App returns to foreground
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();

        // Now countdown runs: one interval advances to Page 2
        await tester.pump(kAutoAdvance);
        await tester.pump(kAnimSettle);
        expect(activeIndicatorIndex(tester), 1); // Page 2
      },
    );

    testWidgets(
      '7. Timer is cancelled on dispose — no post-dispose page changes',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          buildOnboardingTestAppWithDuration(
            autoAdvanceDuration: kAutoAdvance,
            animationDuration: kAnimDuration,
          ),
        );
        await tester.pump();

        // Tap Skip → navigates away and disposes OnboardingScreen
        await tester.tap(find.byKey(const Key('onboarding_skip_button')));
        await tester.pump(); // Start transition
        await tester.pump(
          const Duration(milliseconds: 500),
        ); // Finish transition

        // OnboardingScreen is removed and disposed
        expect(find.byType(OnboardingScreen), findsNothing);
        expect(find.byType(LoginScreen), findsOneWidget);

        // Advance time significantly — cancelled timer must not fire
        await tester.pump(kAutoAdvance * 5);
        expect(find.byType(LoginScreen), findsOneWidget);
      },
    );
  });
}
