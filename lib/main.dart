import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'shared/constants/app_languages.dart';
import 'shared/screens/auth/splash_screen.dart';
import 'shared/constants/app_colors.dart';
import 'shared/api/api_client.dart';
import 'shared/services/auth_service.dart';
import 'shared/repositories/auth_repository.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'shared/providers/auth_provider.dart';
import 'requester/services/category_service.dart';
import 'requester/repositories/category_repository.dart';
import 'requester/providers/category_provider.dart';
import 'requester/services/quick_fix_service.dart';
import 'requester/repositories/quick_fix_repository.dart';
import 'requester/providers/quick_fix_provider.dart';
import 'requester/services/project_request_service.dart';
import 'requester/repositories/project_request_repository.dart';
import 'requester/providers/project_request_provider.dart';
import 'requester/services/schedule_service.dart';
import 'requester/repositories/schedule_repository.dart';
import 'requester/providers/schedule_provider.dart';
import 'requester/services/attachment_upload_service.dart';
import 'requester/repositories/attachment_upload_repository.dart';
import 'requester/providers/attachment_upload_provider.dart';
import 'requester/services/submit_service.dart';
import 'requester/repositories/submit_repository.dart';
import 'requester/providers/submit_provider.dart';
import 'requester/services/quotation_service.dart';
import 'requester/repositories/quotation_repository.dart';
import 'requester/providers/quotation_provider.dart';
import 'requester/services/proposal_detail_service.dart';
import 'requester/repositories/proposal_detail_repository.dart';
import 'requester/providers/proposal_detail_provider.dart';
import 'requester/providers/rfq_details_provider.dart';
import 'requester/providers/rfq_list_provider.dart';
import 'requester/providers/profile_provider.dart';
import 'requester/providers/enterprise_verification_provider.dart';
import 'requester/services/payment_service.dart';
import 'requester/repositories/payment_repository.dart';
import 'requester/providers/payment_provider.dart';
import 'shared/repositories/notification_repository.dart';
import 'shared/services/notification_service.dart';
import 'shared/providers/notification_provider.dart';
import 'shared/services/notification_poller.dart';
import 'shared/utils/shared_preferences_helper.dart';
import 'requester/services/site_visit_service.dart';
import 'requester/repositories/site_visit_repository.dart';
import 'requester/providers/site_visit_provider.dart';
import 'requester/providers/domestic_property_provider.dart';
import 'requester/providers/domestic_payment_provider.dart';
import 'requester/providers/domestic_invoice_provider.dart';
import 'requester/providers/commercial_payment_provider.dart';
import 'requester/providers/commercial_invoice_provider.dart';
import 'requester/providers/support_provider.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

final GlobalKey<NavigatorState> globalNavigatorKey =
    GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint("Firebase already initialized: $e");
  }

  // Set FCM Background Message Handler
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  final apiClient = ApiClient();
  final authService = AuthService(apiClient);
  final authRepository = AuthRepository(authService);
  final categoryService = CategoryService(apiClient);
  final categoryRepository = CategoryRepository(categoryService);
  final projectRequestService = ProjectRequestService(apiClient);
  final projectRequestRepository = ProjectRequestRepository(
    projectRequestService,
  );
  final scheduleService = ScheduleService(apiClient);
  final scheduleRepository = ScheduleRepository(scheduleService);
  final attachmentUploadService = AttachmentUploadService(apiClient);
  final attachmentUploadRepository = AttachmentUploadRepository(
    attachmentUploadService,
  );
  final submitService = SubmitService(apiClient);
  final submitRepository = SubmitRepository(submitService);
  final quotationService = QuotationService(apiClient);
  final quotationRepository = QuotationRepository(quotationService);
  final proposalDetailService = ProposalDetailService(apiClient);
  final proposalDetailRepository = ProposalDetailRepository(
    proposalDetailService,
  );
  final paymentService = PaymentService();
  final paymentRepository = PaymentRepository(paymentService);
  final notificationRepository = NotificationRepository(apiClient);

  // Quick Fix Services
  final quickFixService = QuickFixService(apiClient);
  final quickFixRepository = QuickFixRepository(quickFixService);

  // Site Visit
  final siteVisitService = SiteVisitService(apiClient: apiClient);
  final siteVisitRepository = SiteVisitRepository(service: siteVisitService);

  // Initialize Notification Service
  await NotificationService.initialize(
    repository: notificationRepository,
    navigatorKey: globalNavigatorKey,
  );

  // Single lifecycle-aware poller for the notification list / unread badge.
  final notificationProvider = NotificationProvider(notificationRepository);
  NotificationPoller.instance.attach(notificationProvider);
  final savedToken = await SharedPreferencesHelper.getToken();
  if ((savedToken != null && savedToken.isNotEmpty) ||
      await SharedPreferencesHelper.isLoggedIn()) {
    NotificationPoller.instance.start();
  }

  runApp(
    EasyLocalization(
      supportedLocales: AppLanguages.supportedLocales,
      path: 'assets/translations',
      fallbackLocale: AppLanguages.defaultLocale,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => AuthProvider(authRepository, notificationRepository),
          ),
          ChangeNotifierProvider<NotificationProvider>.value(
            value: notificationProvider,
          ),
          ChangeNotifierProvider(
            create: (_) => CategoryProvider(categoryRepository),
          ),
          ChangeNotifierProvider(
            create: (_) => QuickFixProvider(quickFixRepository),
          ),
          ChangeNotifierProvider(
            create: (_) => ProjectRequestProvider(projectRequestRepository),
          ),
          ChangeNotifierProvider(
            create: (_) => ScheduleProvider(scheduleRepository),
          ),
          ChangeNotifierProvider(
            create: (_) => AttachmentUploadProvider(attachmentUploadRepository),
          ),
          ChangeNotifierProvider(
            create: (_) => SubmitProvider(submitRepository),
          ),
          ChangeNotifierProvider(
            create: (_) => QuotationProvider(quotationRepository),
          ),
          ChangeNotifierProvider(
            create: (_) => ProposalDetailProvider(proposalDetailRepository),
          ),
          ChangeNotifierProvider(create: (_) => RfqDetailsProvider()),
          ChangeNotifierProvider(create: (_) => RfqListProvider()),
          ChangeNotifierProvider(
            create: (_) => PaymentProvider(paymentRepository),
          ),
          ChangeNotifierProvider(
            create: (_) => ProfileProvider()
              ..fetchProfile()
              ..checkDomesticStatus(),
          ),
          ChangeNotifierProvider(
            create: (_) => DomesticPropertyProvider()..loadProperties(),
          ),
          ChangeNotifierProvider(
            create: (_) => DomesticPaymentProvider(apiClient: apiClient),
          ),
          ChangeNotifierProvider(
            create: (_) => DomesticInvoiceProvider(apiClient: apiClient),
          ),
          ChangeNotifierProvider(
            create: (_) => CommercialPaymentProvider(apiClient: apiClient),
          ),
          ChangeNotifierProvider(
            create: (_) => CommercialInvoiceProvider(apiClient: apiClient),
          ),
          ChangeNotifierProvider(
            create: (_) => EnterpriseVerificationProvider(apiClient: apiClient),
          ),
          ChangeNotifierProvider(
            create: (_) => SiteVisitProvider(repository: siteVisitRepository),
          ),
          ChangeNotifierProvider(
            create: (_) => SupportProvider(apiClient: apiClient),
          ),
        ],
        child: const FixoraApp(),
      ),
    ),
  );
}

class FixoraApp extends StatelessWidget {
  const FixoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: globalNavigatorKey,
      title: 'Fixora',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          surface: AppColors.background,
        ),
        scaffoldBackgroundColor: AppColors.background,
        textTheme: GoogleFonts.poppinsTextTheme(Theme.of(context).textTheme),
        useMaterial3: true,
      ),
      builder: (context, child) {
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const SplashScreen(),
    );
  }
}
