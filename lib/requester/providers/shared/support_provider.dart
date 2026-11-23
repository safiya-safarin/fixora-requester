import 'package:flutter/material.dart';
import '../../../shared/api/api_client.dart';
import '../../../shared/api/api_exception.dart';
import '../../constants/domestic_api_list.dart';
import '../../models/domestic/domestic_support_model.dart';
import '../../models/shared/faq_model.dart';
import '../../models/shared/support_ticket_model.dart';
import '../../../shared/utils/shared_preferences_helper.dart';

class SupportProvider extends ChangeNotifier {
  final ApiClient? apiClient;

  String _searchQuery = '';
  String? _selectedCategory;
  bool _isSubmittingTicket = false;
  String? _ticketError;
  String? _submittedTicketNumber;

  DomesticSupportContactModel? _domesticSupportContact;
  List<DomesticSupportTicketModel> _domesticTickets = [];
  bool _isLoadingDomesticTickets = false;

  // Track user feedback for FAQs locally: faqId -> isHelpful (true/false)
  final Map<String, bool> _faqFeedback = {};

  String get searchQuery => _searchQuery;
  String? get selectedCategory => _selectedCategory;
  bool get isSubmittingTicket => _isSubmittingTicket;
  String? get ticketError => _ticketError;
  String? get submittedTicketNumber => _submittedTicketNumber;
  Map<String, bool> get faqFeedback => Map.unmodifiable(_faqFeedback);

  DomesticSupportContactModel? get domesticSupportContact =>
      _domesticSupportContact;
  List<DomesticSupportTicketModel> get domesticTickets => _domesticTickets;
  bool get isLoadingDomesticTickets => _isLoadingDomesticTickets;

  final List<FaqItemModel> _faqs = [
    const FaqItemModel(
      id: 'faq_1',
      question: 'How do I update my company info?',
      shortDescription:
          'Go to Profile > Edit Company Profile to modify your business details...',
      answer:
          'Go to Profile > Edit Company Profile to modify your business details including company name, registration number, address, and contact information. Changes will reflect across all active RFQs and invoices.',
      category: 'Account & Security',
      icon: Icons.article_outlined,
      iconBgColor: Color(0xFFDBEAFE),
      iconColor: Color(0xFF2563EB),
      steps: [
        'Navigate to the Profile tab in the bottom navigation bar.',
        'Tap on the Edit Company Profile button located near your avatar.',
        'Modify your business name, registration, or address as needed.',
        'Press the Save Changes button at the bottom to confirm.',
      ],
    ),
    const FaqItemModel(
      id: 'faq_2',
      question: 'Where can I see my invoices?',
      shortDescription:
          'You can access and download your monthly invoices directly from the Billing tab...',
      answer:
          'You can access all past, paid, and pending invoices by navigating to Profile > My Invoices. From there, you can view invoice details, track payment statuses, and review itemized service charges.',
      category: 'Payments & Billing',
      icon: Icons.receipt_long_outlined,
      iconBgColor: Color(0xFFF3E8FF),
      iconColor: Color(0xFFA855F7),
    ),
    const FaqItemModel(
      id: 'faq_3',
      question: 'Verification process status?',
      shortDescription:
          'Track your company verification under Profile > Enterprise Verification...',
      answer:
          'Track your company verification under Profile > Enterprise Verification. Upload the requested business registration and tax documents. Our compliance team verifies details within 24-48 business hours.',
      category: 'Account & Security',
      icon: Icons.verified_user_outlined,
      iconBgColor: Color(0xFFDCFCE7),
      iconColor: Color(0xFF10B981),
    ),
    const FaqItemModel(
      id: 'faq_4',
      question: 'App notification settings?',
      shortDescription:
          'Manage push notifications, billing alerts, and service updates...',
      answer:
          'Manage push notifications, billing alerts, and service updates in Profile > App Settings > Notification Preferences. You can toggle booking updates, payment notifications, and promotional emails.',
      category: 'Service Management',
      icon: Icons.settings_outlined,
      iconBgColor: Color(0xFFF1F5F9),
      iconColor: Color(0xFF64748B),
    ),
    const FaqItemModel(
      id: 'faq_download_invoices',
      question: 'How to download invoices',
      shortDescription:
          'You can access and download your monthly invoices directly from the Billing tab in your account dashboard...',
      answer:
          'You can access and download your monthly invoices directly from the Billing tab in your account dashboard. Invoices are generated in PDF format with complete VAT breakdowns for enterprise auditing.',
      category: 'Payments & Billing',
      icon: Icons.file_download_outlined,
      iconBgColor: Color(0xFFDCFCE7),
      iconColor: Color(0xFF10B981),
      steps: [
        'Open Profile > My Invoices.',
        'Select the target invoice from the list.',
        'Tap the Download PDF button on the top right.',
        'Save the invoice document directly to your device storage.',
      ],
    ),
    const FaqItemModel(
      id: 'faq_payment_failure',
      question: 'Payment failure issues',
      shortDescription:
          'If your invoice payment failed, please ensure your card details are up to date. Common causes include expired cards or...',
      answer:
          'If your invoice payment failed, please ensure your card details are up to date. Common causes include expired cards, bank authorization limits, or automated direct debit timeouts.',
      category: 'Payments & Billing',
      icon: Icons.credit_card_off_outlined,
      iconBgColor: Color(0xFFFFEDD5),
      iconColor: Color(0xFFF97316),
    ),
    const FaqItemModel(
      id: 'faq_managing_payment_methods',
      question: 'Managing payment methods',
      shortDescription:
          'Add, remove, or update your payment details. All invoices are generated automatically once the payment method is verified..',
      answer:
          'Add, remove, or update your payment details. All invoices are generated automatically once the payment method is verified and configured for monthly corporate settlement.',
      category: 'Payments & Billing',
      icon: Icons.credit_card_outlined,
      iconBgColor: Color(0xFFDBEAFE),
      iconColor: Color(0xFF2563EB),
    ),
    const FaqItemModel(
      id: 'faq_update_profile',
      question: 'How to update my profile?',
      shortDescription:
          'Updating your personal information is simple. Follow step-by-step instructions to keep your account current.',
      answer:
          'Updating your personal information is simple. Follow these step-by-step instructions to keep your account current:',
      category: 'Account & Security',
      icon: Icons.person_outline,
      iconBgColor: Color(0xFFCCFBF1),
      iconColor: Color(0xFF0F766E),
      steps: [
        'Navigate to the Profile tab in the bottom navigation bar.',
        'Tap on the Edit Profile button located near your avatar.',
        'Modify your name, phone number, or address as needed.',
        'Press the Save Changes button at the bottom to confirm.',
      ],
    ),
    const FaqItemModel(
      id: 'faq_resetting_password',
      question: 'Resetting your password',
      shortDescription:
          'Follow these steps if you\'ve forgotten your password or want to improve security.',
      answer:
          'Follow these steps if you have forgotten your password or want to improve security. Go to App Settings > Change Password, verify your current password, and choose a new secure password.',
      category: 'Account & Security',
      icon: Icons.lock_outline,
      iconBgColor: Color(0xFFDBEAFE),
      iconColor: Color(0xFF2563EB),
      steps: [
        'Open Profile > App Settings.',
        'Select Change Password from the Security section.',
        'Enter your current password and specify a strong new password.',
        'Tap Update Password to apply the change.',
      ],
    ),
    const FaqItemModel(
      id: 'faq_2fa',
      question: 'Two-factor authentication',
      shortDescription:
          'Enable an extra layer of security for your account with 2FA verification codes.',
      answer:
          'Enable an extra layer of security for your account with 2FA verification codes sent via SMS or authenticator app before sensitive billing or contract changes.',
      category: 'Account & Security',
      icon: Icons.security_outlined,
      iconBgColor: Color(0xFFDCFCE7),
      iconColor: Color(0xFF10B981),
    ),
    const FaqItemModel(
      id: 'faq_account_verification',
      question: 'Account verification process',
      shortDescription:
          'Understand the identity verification steps required for high-limit access.',
      answer:
          'Understand the identity verification steps required for high-limit access. Submit your registered company number, VAT certificate, and authorized signatory identification.',
      category: 'Account & Security',
      icon: Icons.assignment_turned_in_outlined,
      iconBgColor: Color(0xFFF3E8FF),
      iconColor: Color(0xFFA855F7),
    ),
    const FaqItemModel(
      id: 'faq_changing_password',
      question: 'Changing your password',
      shortDescription:
          'Keep your login credentials secure by regularly changing your account password.',
      answer:
          'Keep your login credentials secure by regularly changing your account password under Profile > App Settings > Change Password.',
      category: 'Account & Security',
      icon: Icons.key_outlined,
      iconBgColor: Color(0xFFFFEDD5),
      iconColor: Color(0xFFF97316),
    ),
    const FaqItemModel(
      id: 'faq_verify_phone',
      question: 'Verify your phone number',
      shortDescription:
          'A verified phone number ensures you receive emergency service dispatch SMS and urgent contractor arrival alerts.',
      answer:
          'A verified phone number ensures you receive emergency service dispatch SMS and urgent contractor arrival alerts.',
      category: 'Account & Security',
      icon: Icons.phone_android_outlined,
      iconBgColor: Color(0xFFCCFBF1),
      iconColor: Color(0xFF0F766E),
    ),
  ];

  List<FaqItemModel> get allFaqs => List.unmodifiable(_faqs);

  List<FaqItemModel> get filteredFaqs {
    final query = _searchQuery.trim().toLowerCase();
    return _faqs.where((faq) {
      final matchesCategory =
          _selectedCategory == null ||
          faq.category.toLowerCase() == _selectedCategory!.toLowerCase();
      if (!matchesCategory) return false;

      if (query.isEmpty) return true;
      return faq.question.toLowerCase().contains(query) ||
          faq.answer.toLowerCase().contains(query) ||
          (faq.shortDescription != null &&
              faq.shortDescription!.toLowerCase().contains(query));
    }).toList();
  }

  SupportProvider({this.apiClient});

  void setSearchQuery(String query) {
    if (_searchQuery != query) {
      _searchQuery = query;
      notifyListeners();
    }
  }

  void selectCategory(String? category) {
    if (_selectedCategory != category) {
      _selectedCategory = category;
      notifyListeners();
    }
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategory = null;
    notifyListeners();
  }

  void resetTicketState() {
    _ticketError = null;
    _submittedTicketNumber = null;
    _isSubmittingTicket = false;
    notifyListeners();
  }

  /// Records FAQ feedback. If an API endpoint exists, it calls it; otherwise records locally.
  Future<bool> submitFaqFeedback(String faqId, bool isHelpful) async {
    _faqFeedback[faqId] = isHelpful;
    notifyListeners();

    final client = apiClient;
    if (client != null) {
      try {
        await client.post(
          '/api/support/faqs/$faqId/feedback',
          data: {'is_helpful': isHelpful},
        );
        return true;
      } catch (_) {
        // Endpoint does not exist in backend
        return false;
      }
    }
    return false;
  }

  // -------------------------------------------------------------
  // DOMESTIC HELP & SUPPORT APIS
  // -------------------------------------------------------------

  /// GET /api/home/support
  Future<DomesticSupportContactModel?> fetchDomesticSupportContact() async {
    final client = apiClient;
    if (client == null) return _domesticSupportContact;
    try {
      final response = await client.get(DomesticApiList.support);
      if (response != null && response is Map<String, dynamic>) {
        _domesticSupportContact = DomesticSupportContactModel.fromJson(
          response,
        );
        notifyListeners();
        return _domesticSupportContact;
      }
    } catch (e) {
      debugPrint('[SupportProvider] fetchDomesticSupportContact error: $e');
    }
    return _domesticSupportContact;
  }

  /// POST /api/home/support/tickets
  Future<DomesticSupportTicketModel?> submitDomesticTicket({
    required String subject,
    required String description,
  }) async {
    if (subject.trim().isEmpty || description.trim().isEmpty) {
      _ticketError = 'Please fill out all required fields.';
      notifyListeners();
      return null;
    }

    _isSubmittingTicket = true;
    _ticketError = null;
    _submittedTicketNumber = null;
    notifyListeners();

    try {
      final client = apiClient;
      if (client != null) {
        final response = await client.post(
          DomesticApiList.supportTickets,
          data: {'subject': subject.trim(), 'description': description.trim()},
        );

        if (response != null) {
          final ticketData = response['data'] is Map<String, dynamic>
              ? response['data'] as Map<String, dynamic>
              : (response is Map<String, dynamic>
                    ? response
                    : <String, dynamic>{});
          final ticket = DomesticSupportTicketModel.fromJson(ticketData);
          _submittedTicketNumber = ticket.ticketNumber ?? ticket.id;
          _domesticTickets.insert(0, ticket);
          _isSubmittingTicket = false;
          notifyListeners();
          return ticket;
        }
      }
      _ticketError = 'Failed to submit domestic support ticket.';
    } on ApiException catch (e) {
      _ticketError = e.message;
    } catch (e) {
      _ticketError = e.toString();
    }
    _isSubmittingTicket = false;
    notifyListeners();
    return null;
  }

  /// GET /api/home/support/tickets?page=1&limit=20
  Future<List<DomesticSupportTicketModel>> fetchDomesticTickets({
    int page = 1,
    int limit = 20,
  }) async {
    final client = apiClient;
    if (client == null) return _domesticTickets;

    _isLoadingDomesticTickets = true;
    notifyListeners();

    try {
      final response = await client.get(
        DomesticApiList.supportTickets,
        queryParameters: {'page': page, 'limit': limit},
      );

      if (response != null) {
        final rawList = response['data'] is List
            ? response['data'] as List
            : (response['tickets'] is List
                  ? response['tickets'] as List
                  : (response is List ? response : []));
        final tickets = rawList
            .whereType<Map<String, dynamic>>()
            .map((item) => DomesticSupportTicketModel.fromJson(item))
            .toList();
        if (page == 1) {
          _domesticTickets = tickets;
        } else {
          _domesticTickets.addAll(tickets);
        }
      }
    } catch (e) {
      debugPrint('[SupportProvider] fetchDomesticTickets error: $e');
    } finally {
      _isLoadingDomesticTickets = false;
      notifyListeners();
    }
    return _domesticTickets;
  }

  /// GET /api/home/support/tickets/:id
  Future<DomesticSupportTicketModel?> fetchDomesticTicketDetails(
    String id,
  ) async {
    final client = apiClient;
    if (client == null) return null;

    try {
      final response = await client.get(
        DomesticApiList.supportTicketDetails(id),
      );
      if (response != null) {
        final data = response['data'] is Map<String, dynamic>
            ? response['data'] as Map<String, dynamic>
            : (response is Map<String, dynamic>
                  ? response
                  : <String, dynamic>{});
        return DomesticSupportTicketModel.fromJson(data);
      }
    } catch (e) {
      debugPrint('[SupportProvider] fetchDomesticTicketDetails error: $e');
    }
    return null;
  }

  // -------------------------------------------------------------
  // GENERAL / COMMERCIAL SUPPORT TICKET
  // -------------------------------------------------------------
  Future<bool> submitSupportTicket(SupportTicketRequest request) async {
    if (request.subject.trim().isEmpty ||
        request.category.trim().isEmpty ||
        request.description.trim().isEmpty) {
      _ticketError = 'Please fill out all required fields.';
      notifyListeners();
      return false;
    }

    // Check if logged-in user is Domestic
    final isDomestic = await SharedPreferencesHelper.isDomesticUser();
    if (isDomestic) {
      final ticket = await submitDomesticTicket(
        subject: request.subject,
        description: request.description,
      );
      return ticket != null;
    }

    _isSubmittingTicket = true;
    _ticketError = null;
    _submittedTicketNumber = null;
    notifyListeners();

    try {
      final client = apiClient;
      if (client != null) {
        try {
          final response = await client.post(
            '/api/support/tickets',
            data: request.toJson(),
          );
          if (response != null && response['success'] == true) {
            final parsed = SupportTicketResponse.fromJson(response);
            _submittedTicketNumber =
                parsed.ticketNumber ??
                'TKT-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
            _isSubmittingTicket = false;
            notifyListeners();
            return true;
          }
        } on ApiException catch (e) {
          if (e.statusCode == 404 || e.statusCode == 501) {
            _ticketError =
                'Support ticket endpoint is currently not supported by the backend. Please contact support@fixora.co.uk directly.';
            _isSubmittingTicket = false;
            notifyListeners();
            return false;
          }
          _ticketError = e.message;
          _isSubmittingTicket = false;
          notifyListeners();
          return false;
        } catch (_) {
          // Fall through to unsupported message
        }
      }

      // If backend endpoint is unavailable or not configured in ApiList
      _ticketError =
          'Support ticket endpoint is currently not supported by the backend. Please contact support@fixora.co.uk directly.';
      _isSubmittingTicket = false;
      notifyListeners();
      return false;
    } catch (e) {
      _ticketError = e.toString();
      _isSubmittingTicket = false;
      notifyListeners();
      return false;
    }
  }
}
