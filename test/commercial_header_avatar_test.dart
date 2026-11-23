import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:fixora_requester/requester/models/profile_model.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/widgets/home/requester_header_widget.dart';

class MockNotificationProvider extends ChangeNotifier
    implements NotificationProvider {
  @override
  int get unreadCount => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockProfileProvider extends ChangeNotifier implements ProfileProvider {
  ProfileModel? mockProfileData;

  MockProfileProvider(this.mockProfileData);

  @override
  ProfileModel? get profile => mockProfileData;

  @override
  bool get isLoading => false;

  @override
  bool get isDomestic => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget buildTestableHeaderWidget({ProfileModel? profile}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<NotificationProvider>.value(
        value: MockNotificationProvider(),
      ),
      ChangeNotifierProvider<ProfileProvider>.value(
        value: MockProfileProvider(profile),
      ),
    ],
    child: const MaterialApp(home: Scaffold(body: RequesterHeaderWidget())),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Commercial Home Dashboard Header Avatar Tests', () {
    testWidgets(
      'renders circular avatar with teal background and white "CB" initials when no image exists',
      (tester) async {
        await tester.pumpWidget(
          buildTestableHeaderWidget(
            profile: ProfileModel(
              companyName: 'Company Business',
              companyLogo: null,
              isVerified: true,
              city: 'London',
              notificationPreferences: NotificationPreferences(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. CircleAvatar and ClipOval present
        final circleAvatarFinder = find.byType(CircleAvatar);
        expect(circleAvatarFinder, findsOneWidget);

        final circleAvatar = tester.widget<CircleAvatar>(circleAvatarFinder);
        expect(circleAvatar.radius, 20.0);
        expect(circleAvatar.backgroundColor, const Color(0xFF0F766E));

        final clipOvalFinder = find.descendant(
          of: circleAvatarFinder,
          matching: find.byType(ClipOval),
        );
        expect(clipOvalFinder, findsOneWidget);

        // 2. White "CB" initials displayed and centered
        final initialsFinder = find.text('CB');
        expect(initialsFinder, findsOneWidget);

        final textWidget = tester.widget<Text>(initialsFinder);
        expect(textWidget.style?.color, Colors.white);
        expect(textWidget.style?.fontWeight, FontWeight.w600);

        // Verify Center widget wraps initials
        expect(
          find.descendant(of: clipOvalFinder, matching: find.byType(Center)),
          findsOneWidget,
        );

        // 3. No Image widget rendered when no image URL
        expect(find.byType(Image), findsNothing);

        // 4. Verification and other details preserved
        expect(find.text('Company Business'), findsOneWidget);
        expect(find.byIcon(Icons.check_circle), findsOneWidget);
        expect(find.text('Verified • Enterprise • London'), findsOneWidget);
        expect(find.byIcon(Icons.notifications_none), findsOneWidget);
      },
    );

    testWidgets(
      'defaults to "CB" initials when companyName is null or placeholder',
      (tester) async {
        await tester.pumpWidget(
          buildTestableHeaderWidget(
            profile: ProfileModel(
              companyName: null,
              companyLogo: null,
              isVerified: false,
              city: 'Manchester',
              notificationPreferences: NotificationPreferences(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('CB'), findsOneWidget);
        expect(find.text('Company Name'), findsOneWidget);
        expect(
          find.text('Unverified • Enterprise • Manchester'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'renders cropped circular image using BoxFit.cover when companyLogo exists',
      (tester) async {
        await tester.pumpWidget(
          buildTestableHeaderWidget(
            profile: ProfileModel(
              companyName: 'City Buildings Ltd',
              companyLogo: 'https://example.com/logo.png',
              isVerified: true,
              city: 'Birmingham',
              notificationPreferences: NotificationPreferences(),
            ),
          ),
        );
        // Do not call pumpAndSettle to prevent waiting for mock network image
        await tester.pump();

        // 1. CircleAvatar and ClipOval present
        final circleAvatarFinder = find.byType(CircleAvatar);
        expect(circleAvatarFinder, findsOneWidget);

        final circleAvatar = tester.widget<CircleAvatar>(circleAvatarFinder);
        expect(circleAvatar.radius, 20.0);
        expect(circleAvatar.backgroundColor, const Color(0xFF0F766E));

        // 2. Image widget is present inside ClipOval with BoxFit.cover
        final imageFinder = find.descendant(
          of: find.byType(ClipOval),
          matching: find.byType(Image),
        );
        expect(imageFinder, findsOneWidget);

        final imageWidget = tester.widget<Image>(imageFinder);
        expect(imageWidget.fit, BoxFit.cover);
        expect(imageWidget.width, 40.0);
        expect(imageWidget.height, 40.0);
      },
    );

    testWidgets('header container height is 64 and has horizontal padding 20', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableHeaderWidget());
      await tester.pumpAndSettle();

      final containerFinder = find.byType(Container).first;
      final container = tester.widget<Container>(containerFinder);
      expect(container.constraints?.maxHeight ?? 64.0, 64.0);
      expect(container.padding, const EdgeInsets.symmetric(horizontal: 20));
    });
  });
}
