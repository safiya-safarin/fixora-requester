import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../widgets/create_rfq/rfq_step_header_widget.dart';
import '../../widgets/create_rfq/quick_fix_dropdown_widget.dart';
import '../../widgets/create_rfq/rfq_continue_button_widget.dart';
import '../../widgets/create_rfq/recent_item_widget.dart';
import 'project_information_screen.dart';
import 'service_location_screen.dart';
import 'recently_booked_services_screen.dart';
import '../../models/rfq_draft.dart';
import '../../models/service_category_model.dart';
import '../../models/quick_fix_service_model.dart';
import '../../models/rfq_list_model.dart';
import '../../providers/category_provider.dart';
import '../../providers/quick_fix_provider.dart';
import '../../providers/rfq_list_provider.dart';
import '../../providers/profile_provider.dart';
import '../../services/quick_fix_service.dart';
import '../../repositories/quick_fix_repository.dart';
import '../../../shared/api/api_exception.dart';
import '../../models/project_request_model.dart';
import '../../providers/project_request_provider.dart';
import '../../repositories/project_request_repository.dart';
import '../../services/project_request_service.dart';
import '../../utils/recent_service_storage.dart';
import '../../../shared/utils/shared_preferences_helper.dart';
import '../../../shared/constants/app_colors.dart';
import 'package:uuid/uuid.dart';

enum CreateRfqFlowState { initial, search, quickFix }

enum _SelectionFlow { none, dropdown, category }

class _CategoryShortcutItem {
  final String title;
  final IconData icon;
  final List<String> matchTerms;

  const _CategoryShortcutItem({
    required this.title,
    required this.icon,
    required this.matchTerms,
  });
}

class CreateRfqScreen extends StatefulWidget {
  const CreateRfqScreen({super.key});

  @override
  State<CreateRfqScreen> createState() => _CreateRfqScreenState();
}

class _CreateRfqScreenState extends State<CreateRfqScreen> {
  // Flow State
  CreateRfqFlowState _flowState = CreateRfqFlowState.initial;

  // Search State
  late final TextEditingController _searchController;
  final FocusNode _searchFocusNode = FocusNode();
  String _searchQuery = '';
  bool _isListCollapsed = false;

  // Dropdown & Selection State
  bool _isDropdownExpanded = false;
  final Map<String, int> _quickFixQuantities = {};
  String? _selectedCategory;
  ServiceCategoryModel? _selectedCategoryObject;
  _SelectionFlow _activeFlow = _SelectionFlow.none;

  bool _isProcessing = false;
  bool _isQuickFixSubmitting = false;
  String? _quickFixSubmissionIdempotencyKey;

  static const List<_CategoryShortcutItem> _shortcuts = [
    _CategoryShortcutItem(
      title: 'Plumber',
      icon: Icons.plumbing_rounded,
      matchTerms: ['plumber', 'plumbing', 'drainage'],
    ),
    _CategoryShortcutItem(
      title: 'Electrician',
      icon: Icons.bolt_rounded,
      matchTerms: ['electrician', 'electrical', 'electric'],
    ),
    _CategoryShortcutItem(
      title: 'AC & Fridge',
      icon: Icons.ac_unit_rounded,
      matchTerms: [
        'ac & fridge',
        'hvac',
        'air condition',
        'ac',
        'fridge',
        'refrigerat',
      ],
    ),
    _CategoryShortcutItem(
      title: 'Cleaning',
      icon: Icons.cleaning_services_rounded,
      matchTerms: ['cleaning', 'clean'],
    ),
    _CategoryShortcutItem(
      title: 'Painting',
      icon: Icons.format_paint_rounded,
      matchTerms: ['painting', 'painter', 'paint'],
    ),
    _CategoryShortcutItem(
      title: 'Carpenter',
      icon: Icons.handyman_rounded,
      matchTerms: ['carpenter', 'carpentry', 'woodwork'],
    ),
  ];

  static String? _getCategorySubtitle(String name, {bool isDomestic = false}) {
    final n = name.trim().toLowerCase();
    if (n.contains('electrical testing') || n.contains('eicr')) {
      return isDomestic
          ? 'Home & residential periodic safety report'
          : 'Commercial & Landlord periodic safety report';
    }
    if (n.contains('pat testing')) {
      return 'Portable appliance safety testing';
    }
    if (n.contains('plumber & drainage') || n.contains('plumbing')) {
      return 'Leak repair, pipework & unblocking';
    }
    if (n.contains('hvac') ||
        n.contains('air conditioning') ||
        n.contains('ac technician')) {
      return 'Cooling, ventilation & climate control';
    }
    if (n.contains('electrician') || n.contains('electrical')) {
      return 'Wiring, sockets & electrical safety';
    }
    if (n.contains('clean')) {
      return isDomestic
          ? 'Home, residential & deep cleaning'
          : 'Office, commercial & deep cleaning';
    }
    if (n.contains('cctv')) {
      return 'Security cameras & monitoring systems';
    }
    if (n.contains('carpenter') || n.contains('carpentry')) {
      return 'Woodwork, partitions & repairs';
    }
    if (n.contains('paint')) {
      return 'Interior & exterior coating';
    }
    if (n.contains('pest')) {
      return 'Inspection & treatment';
    }
    if (n.contains('roof')) {
      return 'Repair & maintenance';
    }
    if (n.contains('security')) {
      return 'Access control & monitoring';
    }
    if (n.contains('garden')) {
      return 'Grounds keeping & exterior';
    }
    if (n.contains('appliance')) {
      return 'Diagnostics & hardware repair';
    }
    return null;
  }

  static IconData _getCategoryIcon(String name) {
    final n = name.trim().toLowerCase();
    if (n.contains('test') ||
        n.contains('certif') ||
        n.contains('eicr') ||
        n.contains('inspect')) {
      return Icons.assignment_outlined;
    }
    if (n.contains('pat')) {
      return Icons.handyman_outlined;
    }
    if (n.contains('electric')) {
      return Icons.bolt;
    }
    if (n.contains('clean')) {
      return Icons.cleaning_services_outlined;
    }
    if (n.contains('ac') ||
        n.contains('hvac') ||
        n.contains('refrigerat') ||
        n.contains('cooling')) {
      return Icons.ac_unit_outlined;
    }
    if (n.contains('plumb') ||
        n.contains('drain') ||
        n.contains('water') ||
        n.contains('pipe')) {
      return Icons.plumbing_outlined;
    }
    if (n.contains('security') || n.contains('cctv') || n.contains('guard')) {
      return Icons.shield_outlined;
    }
    if (n.contains('garden') || n.contains('landscap')) {
      return Icons.yard_outlined;
    }
    if (n.contains('carpent') || n.contains('wood')) {
      return Icons.carpenter_outlined;
    }
    if (n.contains('paint')) {
      return Icons.format_paint_outlined;
    }
    if (n.contains('roof')) {
      return Icons.roofing_outlined;
    }
    if (n.contains('pest')) {
      return Icons.pest_control_outlined;
    }
    if (n.contains('computer') || n.contains('laptop')) {
      return Icons.computer_outlined;
    }
    if (n.contains('mobile') || n.contains('phone')) {
      return Icons.smartphone_outlined;
    }
    if (n.contains('appliance')) {
      return Icons.home_repair_service_outlined;
    }
    if (n.contains('weld')) {
      return Icons.hardware_outlined;
    }
    return Icons.handyman_outlined;
  }

  static String _getServiceCategoryGroup(ServiceCategoryModel service) {
    if (service.description != null && service.description!.contains('::')) {
      return service.description!.split('::').first.trim().toUpperCase();
    }
    final n = service.name.trim().toLowerCase();
    if (n.contains('electric') ||
        n.contains('eicr') ||
        n.contains('pat') ||
        n.contains('solar') ||
        n.contains('energy') ||
        n.contains('cctv')) {
      return 'ELECTRICAL & ENERGY';
    }
    if (n.contains('ac') ||
        n.contains('hvac') ||
        n.contains('air condition') ||
        n.contains('refrigerat') ||
        n.contains('plumb') ||
        n.contains('drain') ||
        n.contains('water') ||
        n.contains('purifier') ||
        n.contains('ro ') ||
        n.contains('weld') ||
        n.contains('heating') ||
        n.contains('pipe')) {
      return 'HVAC, PLUMBING & MECHANICAL';
    }
    if (n.contains('carpent') ||
        n.contains('paint') ||
        n.contains('mason') ||
        n.contains('interior') ||
        n.contains('roof') ||
        n.contains('floor') ||
        n.contains('tile')) {
      return 'BUILDING & CONSTRUCTION';
    }
    if (n.contains('clean') ||
        n.contains('garden') ||
        n.contains('pest') ||
        n.contains('laundry') ||
        n.contains('nurse') ||
        n.contains('baby') ||
        n.contains('cook') ||
        n.contains('driver') ||
        n.contains('guard') ||
        n.contains('security')) {
      return 'FACILITIES & HOME SERVICES';
    }
    if (n.contains('computer') ||
        n.contains('laptop') ||
        n.contains('mobile') ||
        n.contains('appliance') ||
        n.contains('technician') ||
        n.contains('repair')) {
      return 'APPLIANCES & ELECTRONICS';
    }
    return 'ALL OTHER SERVICES';
  }

  static String _getServiceBadge(ServiceCategoryModel service) {
    final n = service.name.trim().toLowerCase();
    if (n.contains('test') ||
        n.contains('certif') ||
        n.contains('eicr') ||
        n.contains('pat')) {
      return 'Compliance';
    }
    if (n.contains('electric')) return 'Electrical';
    if (n.contains('ac') || n.contains('hvac')) return 'HVAC';
    if (n.contains('plumb') || n.contains('drain')) return 'Plumbing';
    if (n.contains('clean')) return 'Cleaning';
    if (n.contains('security') || n.contains('cctv')) return 'Security';
    if (n.contains('repair')) return 'Maintenance';
    return 'Service';
  }

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        context.read<CategoryProvider>().fetchCategories();
      } catch (_) {}
      try {
        context.read<QuickFixProvider>().fetchQuickFixServices();
      } catch (_) {}
      try {
        final rfqProv = context.read<RfqListProvider>();
        if (!rfqProv.hasLoadedRfqs && !rfqProv.isLoading) {
          rfqProv.fetchRfqs();
        }
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  // --- Category Selection Flow (Path B) ---

  Future<void> _proceedWithCategoryFlow(ServiceCategoryModel category) async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
      _selectedCategory = category.name;
      _selectedCategoryObject = category;
      _activeFlow = _SelectionFlow.category;
    });

    try {
      // 1. Record selected category in recent services storage
      await RecentServiceStorage.addRecentService(category);

      // 2. Prepare draft with selected category and authenticated account type
      final isDom = await SharedPreferencesHelper.isDomesticUser();
      final accType =
          await SharedPreferencesHelper.getAccountType() ??
          (isDom ? 'Home' : 'Commercial');
      final draft = RfqDraft()
        ..selectedCategory = category
        ..isDomestic = isDom
        ..accountType = accType;

      // 3. Navigate to Project Information Screen (Original Path B)
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProjectInformationScreen(draft: draft),
        ),
      );
    } catch (e) {
      debugPrint('Category selection / navigation error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // --- Dropdown Quick Fix Flow (Path A) ---

  void _onQuickFixQuantityChanged(String itemId, int newQuantity) {
    setState(() {
      _quickFixSubmissionIdempotencyKey = null;
      if (newQuantity <= 0) {
        _quickFixQuantities.remove(itemId);
      } else {
        _quickFixQuantities[itemId] = newQuantity;
      }
      _activeFlow = _SelectionFlow.dropdown;
    });
  }

  Future<void> _proceedWithDropdownFlow([
    List<QuickFixServiceModel>? availableServices,
  ]) async {
    if (_isProcessing || _isQuickFixSubmitting) return;

    final selectedItemsPayload = <Map<String, dynamic>>[];
    for (final entry in _quickFixQuantities.entries) {
      if (entry.value > 0) {
        selectedItemsPayload.add({
          'serviceId': entry.key,
          'quantity': entry.value,
        });
      }
    }

    if (selectedItemsPayload.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select at least one quick fix service to continue.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
      _isQuickFixSubmitting = true;
    });

    _quickFixSubmissionIdempotencyKey ??= const Uuid().v4();

    try {
      QuickFixProvider? provider;
      try {
        provider = context.read<QuickFixProvider>();
      } catch (_) {}

      dynamic selectionResponse;
      if (provider != null) {
        selectionResponse = await provider.submitSelection(
          idempotencyKey: _quickFixSubmissionIdempotencyKey!,
          items: selectedItemsPayload,
        );
      } else {
        final repo = QuickFixRepository(QuickFixService());
        selectionResponse = await repo.submitQuickFixSelection(
          idempotencyKey: _quickFixSubmissionIdempotencyKey!,
          items: selectedItemsPayload,
        );
      }

      // Succeeded -> clear key for next attempt
      _quickFixSubmissionIdempotencyKey = null;

      String? backendRequestId;
      String? selectionDraftId;
      if (selectionResponse != null &&
          selectionResponse is Map<String, dynamic>) {
        final d = selectionResponse['data'] is Map<String, dynamic>
            ? selectionResponse['data'] as Map<String, dynamic>
            : (selectionResponse['data'] is Map
                  ? Map<String, dynamic>.from(selectionResponse['data'] as Map)
                  : null);

        backendRequestId =
            selectionResponse['projectRequestId']?.toString() ??
            selectionResponse['requestId']?.toString() ??
            selectionResponse['id']?.toString() ??
            (d != null
                ? (d['projectRequestId']?.toString() ??
                      d['requestId']?.toString() ??
                      d['id']?.toString())
                : null);

        selectionDraftId =
            (d != null
                ? (d['quickFixSelectionDraftId']?.toString() ??
                      d['_id']?.toString() ??
                      d['id']?.toString())
                : null) ??
            selectionResponse['quickFixSelectionDraftId']?.toString() ??
            selectionResponse['_id']?.toString();
      }

      List<QuickFixServiceModel> services = availableServices ?? [];
      if (services.isEmpty && provider != null) {
        services = provider.services;
      }

      double subtotal = 0.0;
      final selectedServices = <QuickFixSelectedItem>[];
      String primaryCurrency = 'GBP';

      if (services.isNotEmpty) {
        for (final service in services) {
          final qty = _quickFixQuantities[service.id] ?? 0;
          if (qty > 0) {
            primaryCurrency = service.currency;
            final itemTotal = service.fixedUnitPrice * qty;
            subtotal += itemTotal;
            selectedServices.add(
              QuickFixSelectedItem(
                id: service.id,
                name: service.name,
                fixedUnitPrice: service.fixedUnitPrice,
                pricingUnit: service.pricingUnit,
                currency: service.currency,
                quantity: qty,
              ),
            );
          }
        }
      } else {
        // Fallback when no provider is injected (e.g. isolated legacy unit tests)
        for (final item in QuickFixDropdownWidget.defaultItems) {
          final qty = _quickFixQuantities[item.id] ?? 0;
          if (qty > 0) {
            subtotal += item.price * qty;
            selectedServices.add(
              QuickFixSelectedItem(
                id: item.id,
                name: item.title,
                fixedUnitPrice: item.price,
                pricingUnit: item.unitSuffix,
                currency: item.currency,
                quantity: qty,
              ),
            );
          }
        }
      }

      final selectedSummary = selectedServices
          .map((item) => '${item.name} (x${item.quantity})')
          .join(', ');

      final formattedSubtotal = QuickFixServiceModel.formatPrice(
        subtotal,
        primaryCurrency,
      );

      // If the selection endpoint only saved the selection draft and did not return a projectRequestId,
      // reuse the existing normal project-request creation flow to obtain a real backend projectRequestId.
      if (backendRequestId == null || backendRequestId.isEmpty) {
        CategoryProvider? catProvider;
        try {
          catProvider = context.read<CategoryProvider>();
        } catch (_) {}

        String categoryId = '';
        if (_selectedCategoryObject != null &&
            _selectedCategoryObject!.id.isNotEmpty &&
            _selectedCategoryObject!.id != 'quick_fix') {
          categoryId = _selectedCategoryObject!.id;
        } else if (catProvider != null && catProvider.categories.isNotEmpty) {
          final matching = catProvider.categories.firstWhere(
            (c) =>
                c.name.toLowerCase().contains('other') ||
                c.name.toLowerCase().contains('repair') ||
                c.name.toLowerCase().contains('handyman') ||
                c.name.toLowerCase().contains('maintenance'),
            orElse: () => catProvider!.categories.first,
          );
          categoryId = matching.id;
        }

        final projectRequest = ProjectRequestModel(
          categoryId: categoryId.isNotEmpty
              ? categoryId
              : '65f1a2b3c4d5e6f7a8b9c0d1',
          title: 'Quick Fix & Minor Maintenance',
          description: '$selectedSummary · Total: $formattedSubtotal',
          priority: 'High',
          isQuickFix: true,
          quickFixSelectionDraftId: selectionDraftId,
          quickFixSubtotal: subtotal,
          quickFixCurrency: primaryCurrency,
          quickFixItems: selectedItemsPayload,
        );

        ProjectRequestProvider? projectReqProvider;
        try {
          projectReqProvider = context.read<ProjectRequestProvider>();
        } catch (_) {}

        if (projectReqProvider != null) {
          backendRequestId = await projectReqProvider.submitRequest(
            projectRequest,
          );
        } else {
          final repo = ProjectRequestRepository(ProjectRequestService());
          final resp = await repo.submitProjectRequest(projectRequest);
          final parsed = ProjectRequestResponse.fromJson(resp.data);
          backendRequestId = parsed.projectRequestId;
        }

        if (backendRequestId == null || backendRequestId.isEmpty) {
          final errMsg =
              projectReqProvider?.errorMessage ??
              'Failed to create project request on backend. Please try again.';
          throw ApiException(errMsg);
        }
      }

      final quickFixCategory = ServiceCategoryModel(
        id: 'quick_fix',
        name: 'Quick Fix & Minor Maintenance',
        icon: '',
        isActive: true,
      );

      final isDom = await SharedPreferencesHelper.isDomesticUser();
      final accType =
          await SharedPreferencesHelper.getAccountType() ??
          (isDom ? 'Home' : 'Commercial');

      final draft = RfqDraft()
        ..selectedCategory = quickFixCategory
        ..isQuickFix = true
        ..quickFixQuantities = Map.from(_quickFixQuantities)
        ..quickFixSubtotal = subtotal
        ..selectedQuickFixServices = selectedServices
        ..projectTitle = 'Quick Fix & Minor Maintenance'
        ..projectDescription = '$selectedSummary · Total: $formattedSubtotal'
        ..priorityLevel = 'High'
        ..projectRequestId = backendRequestId
        ..isDomestic = isDom
        ..accountType = accType;

      // Record in recent services for convenience
      await RecentServiceStorage.addRecentService(quickFixCategory);

      // Navigate to existing Service Location Screen (Path A)
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ServiceLocationScreen(draft: draft)),
      );
    } catch (e) {
      debugPrint('Quick Fix selection error: $e');
      final message = e is ApiException
          ? e.message
          : e.toString().replaceFirst('Exception: ', '');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _isQuickFixSubmitting = false;
        });
      }
    }
  }

  // --- Combined Continue Button Handler ---

  void _onContinuePressed() {
    final quickFixCount = _quickFixQuantities.values.fold(
      0,
      (sum, count) => sum + count,
    );

    // If dropdown flow was explicitly chosen or quick fix items are selected without category
    if (_activeFlow == _SelectionFlow.dropdown ||
        (quickFixCount > 0 && _selectedCategoryObject == null)) {
      _proceedWithDropdownFlow();
      return;
    }

    // If category flow was selected or a category is chosen
    if (_activeFlow == _SelectionFlow.category ||
        _selectedCategoryObject != null) {
      if (_selectedCategoryObject != null) {
        _proceedWithCategoryFlow(_selectedCategoryObject!);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a service category to continue.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // If dropdown is expanded with 0 items
    if (_isDropdownExpanded) {
      _proceedWithDropdownFlow();
      return;
    }

    // Nothing selected at all
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Please select a service category or add a quick fix job to continue.',
        ),
        backgroundColor: Colors.red,
      ),
    );
  }

  List<ServiceCategoryModel> _filterServices(
    List<ServiceCategoryModel> allServices,
  ) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) {
      return allServices;
    }

    return allServices.where((service) {
      final nameMatches = service.name.toLowerCase().contains(query);
      final descMatches =
          (service.description != null &&
          service.description!.toLowerCase().contains(query));
      final groupMatches = _getServiceCategoryGroup(
        service,
      ).toLowerCase().contains(query);
      return nameMatches || descMatches || groupMatches;
    }).toList();
  }

  /// Unified selection handler shared between Search Services dropdown items and Category Grid shortcuts.
  void _onServiceSelected(ServiceCategoryModel service) {
    setState(() {
      _selectedCategory = service.name;
      _selectedCategoryObject = service;
      _activeFlow = _SelectionFlow.category;
      _searchController.text = service.name;
      _searchQuery = service.name;
      _flowState = CreateRfqFlowState.search;
      _isDropdownExpanded = false;
      _isListCollapsed = false;
    });
  }

  static ServiceCategoryModel? _findMatchingCategory(
    _CategoryShortcutItem item,
    List<ServiceCategoryModel> categories,
  ) {
    // 1. Try exact name match on shortcut title
    for (final cat in categories) {
      if (cat.name.trim().toLowerCase() == item.title.trim().toLowerCase()) {
        return cat;
      }
    }

    // 2. Try exact match against shortcut's match terms
    for (final term in item.matchTerms) {
      for (final cat in categories) {
        if (cat.name.trim().toLowerCase() == term.trim().toLowerCase()) {
          return cat;
        }
      }
    }

    // 3. Try partial substring match against shortcut's match terms
    for (final term in item.matchTerms) {
      for (final cat in categories) {
        if (cat.name.toLowerCase().contains(term.toLowerCase())) {
          return cat;
        }
      }
    }

    return null;
  }

  void _onCategoryShortcutTapped(
    _CategoryShortcutItem item,
    List<ServiceCategoryModel> categories,
  ) {
    final matched = _findMatchingCategory(item, categories);

    if (matched != null) {
      // Reuse the exact same selection handler used by the Search Services dropdown
      _onServiceSelected(matched);
    } else {
      // Gracefully handle categories not available from the backend:
      // activate Search Services without silently selecting an unrelated category
      setState(() {
        _selectedCategory = null;
        _selectedCategoryObject = null;
        _activeFlow = _SelectionFlow.none;
        _searchController.text = item.title;
        _searchQuery = item.title;
        _flowState = CreateRfqFlowState.search;
        _isDropdownExpanded = false;
        _isListCollapsed = false;
      });
    }
  }

  // --- UI Component Builders ---

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        focusNode: _searchFocusNode,
        onTap: () {
          if (_flowState != CreateRfqFlowState.search) {
            setState(() {
              _flowState = CreateRfqFlowState.search;
              _isDropdownExpanded = false;
              _isListCollapsed = false;
            });
          }
        },
        onChanged: (val) {
          setState(() {
            _searchQuery = val;
            _flowState = CreateRfqFlowState.search;
            _isDropdownExpanded = false;
            if (val.trim().isNotEmpty) {
              _isListCollapsed = false;
            }
          });
        },
        style: GoogleFonts.poppins(
          fontSize: 14,
          color: const Color(0xFF1E293B),
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: "Search for 'Services'",
          hintStyle: GoogleFonts.poppins(
            fontSize: 14,
            color: const Color(0xFF94A3B8),
            fontWeight: FontWeight.w400,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: Color(0xFF64748B),
            size: 22,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.cancel,
                    color: Color(0xFF94A3B8),
                    size: 20,
                  ),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                      _selectedCategory = null;
                      _selectedCategoryObject = null;
                      _activeFlow = _SelectionFlow.none;
                      _flowState = CreateRfqFlowState.initial;
                      _isListCollapsed = false;
                    });
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryShortcuts(List<ServiceCategoryModel> categories) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _buildShortcutTile(_shortcuts[0], categories)),
            const SizedBox(width: 12),
            Expanded(child: _buildShortcutTile(_shortcuts[1], categories)),
            const SizedBox(width: 12),
            Expanded(child: _buildShortcutTile(_shortcuts[2], categories)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildShortcutTile(_shortcuts[3], categories)),
            const SizedBox(width: 12),
            Expanded(child: _buildShortcutTile(_shortcuts[4], categories)),
            const SizedBox(width: 12),
            Expanded(child: _buildShortcutTile(_shortcuts[5], categories)),
          ],
        ),
      ],
    );
  }

  Widget _buildShortcutTile(
    _CategoryShortcutItem item,
    List<ServiceCategoryModel> categories,
  ) {
    final matched = _findMatchingCategory(item, categories);
    final isSelected =
        (_selectedCategoryObject != null &&
            matched != null &&
            _selectedCategoryObject!.id == matched.id) ||
        _selectedCategory == item.title ||
        (_selectedCategoryObject != null &&
            item.matchTerms.any(
              (t) => _selectedCategoryObject!.name.toLowerCase().contains(
                t.toLowerCase(),
              ),
            ));

    return InkWell(
      onTap: () => _onCategoryShortcutTapped(item, categories),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 84,
        decoration: BoxDecoration(
          color: const Color(0xFF005C55),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF85D6C1) : Colors.transparent,
            width: isSelected ? 2.5 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(
                0xFF005C55,
              ).withValues(alpha: isSelected ? 0.35 : 0.15),
              blurRadius: isSelected ? 10 : 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(item.icon, color: Colors.white, size: 26),
                const SizedBox(height: 6),
                Text(
                  item.title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
            if (isSelected)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: const BoxDecoration(
                    color: Color(0xFF85D6C1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    size: 11,
                    color: Color(0xFF005C55),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickFixCard() {
    return Builder(
      builder: (context) {
        QuickFixProvider? provider;
        try {
          provider = context.watch<QuickFixProvider>();
        } catch (_) {
          provider = null;
        }

        final services = provider?.services ?? [];
        final items = services.isNotEmpty
            ? services.map((s) => QuickFixItem.fromServiceModel(s)).toList()
            : (provider != null
                  ? <QuickFixItem>[]
                  : QuickFixDropdownWidget.defaultItems);

        return QuickFixDropdownWidget(
          isExpanded: _isDropdownExpanded,
          onToggleExpand: () {
            setState(() {
              _isDropdownExpanded = !_isDropdownExpanded;
              if (_isDropdownExpanded) {
                _flowState = CreateRfqFlowState.quickFix;
                _searchFocusNode.unfocus();
              } else {
                if (_searchQuery.trim().isNotEmpty) {
                  _flowState = CreateRfqFlowState.search;
                } else {
                  _flowState = CreateRfqFlowState.initial;
                }
              }
            });
          },
          items: items,
          isLoading: provider?.isLoading ?? false,
          isSubmitting: _isQuickFixSubmitting,
          errorMessage: provider?.errorMessage,
          onRetry: provider?.retry,
          quantities: _quickFixQuantities,
          onQuantityChanged: _onQuickFixQuantityChanged,
          onProceed: () => _proceedWithDropdownFlow(services),
        );
      },
    );
  }

  void _selectRfqCategory(
    RfqListModel rfq,
    List<ServiceCategoryModel> categories,
  ) {
    final title = rfq.service?.trim().isNotEmpty == true
        ? rfq.service!
        : (rfq.projectTitle?.trim().isNotEmpty == true
              ? rfq.projectTitle!
              : 'Service Request');

    ServiceCategoryModel? matched;
    // 1. Exact match on title
    for (final cat in categories) {
      if (cat.name.trim().toLowerCase() == title.trim().toLowerCase()) {
        matched = cat;
        break;
      }
    }
    // 2. Substring match
    if (matched == null) {
      for (final cat in categories) {
        if (cat.name.toLowerCase().contains(title.toLowerCase()) ||
            title.toLowerCase().contains(cat.name.toLowerCase())) {
          matched = cat;
          break;
        }
      }
    }

    if (matched != null) {
      _onServiceSelected(matched);
    } else {
      // Gracefully switch to search without assigning an unrelated category
      setState(() {
        _selectedCategory = null;
        _selectedCategoryObject = null;
        _activeFlow = _SelectionFlow.none;
        _searchController.text = title;
        _searchQuery = title;
        _flowState = CreateRfqFlowState.search;
        _isDropdownExpanded = false;
        _isListCollapsed = false;
      });
    }
  }

  Widget _buildRecentlyBookedServices(List<ServiceCategoryModel> categories) {
    RfqListProvider? rfqProvider;
    try {
      rfqProvider = context.watch<RfqListProvider>();
    } catch (_) {
      rfqProvider = null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Recently booked Services',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () async {
                final selectedRfq = await Navigator.push<RfqListModel>(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        RecentlyBookedServicesScreen(categories: categories),
                  ),
                );
                if (selectedRfq != null && mounted) {
                  _selectRfqCategory(selectedRfq, categories);
                }
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View all',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF005C55),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 14,
                      color: Color(0xFF005C55),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          'Most booked this week',
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: const Color(0xFF94A3B8),
          ),
        ),
        const SizedBox(height: 12),
        _buildRecentlyBookedContent(rfqProvider, categories),
      ],
    );
  }

  Widget _buildRecentlyBookedContent(
    RfqListProvider? rfqProvider,
    List<ServiceCategoryModel> categories,
  ) {
    if (rfqProvider == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'No previous bookings found',
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: const Color(0xFF94A3B8),
          ),
        ),
      );
    }

    if (rfqProvider.isLoading && rfqProvider.allRfqs.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFF005C55),
            ),
          ),
        ),
      );
    }

    if (rfqProvider.errorMessage != null && rfqProvider.allRfqs.isEmpty) {
      return Row(
        children: [
          Expanded(
            child: Text(
              rfqProvider.errorMessage!,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: Colors.red.shade400,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: () => rfqProvider.fetchRfqs(force: true),
            child: Text(
              'Retry',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF005C55),
              ),
            ),
          ),
        ],
      );
    }

    final sorted = rfqProvider.allRfqs.toList()
      ..sort((a, b) {
        final aTime = a.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });

    if (sorted.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'No previous bookings found',
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: const Color(0xFF94A3B8),
          ),
        ),
      );
    }

    final previewRfqs = sorted.take(2).toList();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (int i = 0; i < previewRfqs.length; i++) ...[
            if (i > 0) const SizedBox(width: 14),
            RecentBookingCardWidget(
              rfq: previewRfqs[i],
              width: 145,
              categories: categories,
              isSelected:
                  (_selectedCategoryObject != null &&
                      previewRfqs[i].service != null &&
                      _selectedCategoryObject!.name.toLowerCase() ==
                          previewRfqs[i].service!.toLowerCase()) ||
                  _selectedCategory == previewRfqs[i].service,
              onTap: () => _selectRfqCategory(previewRfqs[i], categories),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchResults(CategoryProvider categoryProvider) {
    // 1. Loading State
    if (categoryProvider.isLoading && categoryProvider.categories.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24.0),
        child: Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
            strokeWidth: 2.5,
          ),
        ),
      );
    }

    // 2. Error State with Retry
    if (categoryProvider.errorMessage != null &&
        categoryProvider.categories.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24.0),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFEF4444),
              size: 36,
            ),
            const SizedBox(height: 8),
            Text(
              categoryProvider.errorMessage!,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: const Color(0xFFEF4444),
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () => categoryProvider.retryFetch(),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: Text(
                'Retry',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                elevation: 0,
              ),
            ),
          ],
        ),
      );
    }

    // 3. Empty Categories State
    if (categoryProvider.categories.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24.0),
        child: Center(
          child: Text(
            'No service categories available.',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF64748B),
            ),
          ),
        ),
      );
    }

    final queryEntered = _searchQuery.trim().isNotEmpty;
    final hasSelection = _selectedCategoryObject != null;

    final filteredServices = _filterServices(categoryProvider.categories);

    // Group the filtered services by category group
    final Map<String, List<ServiceCategoryModel>> grouped = {};
    for (final service in filteredServices) {
      final group = _getServiceCategoryGroup(service);
      grouped.putIfAbsent(group, () => []).add(service);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Selected Service Summary Card (Highlighted Mint Box)
        if (hasSelection) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F7F2),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF85D6C1), width: 1.2),
            ),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: const Color(0xFFBCE9DD),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.check,
                    color: Color(0xFF005C55),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SELECTED SERVICE',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF005C55),
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _selectedCategoryObject!.name,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1F4EC),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _getServiceBadge(_selectedCategoryObject!),
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF005C55),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        // If query was typed but no services match
        if (queryEntered && filteredServices.isEmpty) ...[
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: 40,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 12),
                Text(
                  'No services found matching "$_searchQuery"',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ],

        // Results Header & Expandable Service List
        if (filteredServices.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          'ALL AVAILABLE SERVICES',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF334155),
                            letterSpacing: 0.5,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${filteredServices.length}',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF475569),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _isListCollapsed = !_isListCollapsed;
                    });
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _isListCollapsed ? 'Expand list' : 'Collapse list',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF005C55),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        _isListCollapsed
                            ? Icons.keyboard_arrow_down
                            : Icons.keyboard_arrow_up,
                        color: const Color(0xFF005C55),
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Grouped Service Rows
          if (!_isListCollapsed) ...[
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: grouped.keys.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                itemBuilder: (context, groupIndex) {
                  final groupName = grouped.keys.elementAt(groupIndex);
                  final itemsInGroup = grouped[groupName]!;

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 8,
                          ),
                          child: Text(
                            groupName,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF94A3B8),
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                        ...itemsInGroup.map((service) {
                          final isSelected =
                              _selectedCategoryObject?.id == service.id ||
                              _selectedCategory == service.name;
                          bool isDomestic = false;
                          try {
                            isDomestic =
                                Provider.of<ProfileProvider?>(
                                  context,
                                )?.isDomestic ??
                                false;
                          } catch (_) {}
                          final subtitle =
                              (service.description != null &&
                                  service.description!.trim().isNotEmpty)
                              ? service.description
                              : _getCategorySubtitle(
                                  service.name,
                                  isDomestic: isDomestic,
                                );

                          return InkWell(
                            onTap: () => _onServiceSelected(service),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              padding: const EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFFF0FDF9)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  // Leading icon
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? const Color(0xFFD1F4EC)
                                          : const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      _getCategoryIcon(service.name),
                                      size: 20,
                                      color: isSelected
                                          ? const Color(0xFF005C55)
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  // Title & Subtitle
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          service.name,
                                          style: GoogleFonts.poppins(
                                            fontSize: 13,
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: isSelected
                                                ? const Color(0xFF005C55)
                                                : const Color(0xFF1E293B),
                                          ),
                                        ),
                                        if (subtitle != null &&
                                            subtitle.trim().isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            subtitle,
                                            style: GoogleFonts.poppins(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w400,
                                              color: const Color(0xFF64748B),
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  // Radio indicator
                                  Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isSelected
                                            ? const Color(0xFF005C55)
                                            : const Color(0xFFCBD5E1),
                                        width: isSelected ? 2 : 1.5,
                                      ),
                                    ),
                                    child: isSelected
                                        ? Center(
                                            child: Container(
                                              width: 10,
                                              height: 10,
                                              decoration: const BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Color(0xFF005C55),
                                              ),
                                            ),
                                          )
                                        : null,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: const RfqStepHeaderWidget(
        title: 'Create Service Request',
        stepText: 'Step 1 of 6',
        currentStep: 1,
        showNotificationIcon: true,
      ),
      body: SafeArea(
        child: Consumer<CategoryProvider>(
          builder: (context, categoryProvider, _) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 16.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Search Bar (Always at top of body across all states)
                  _buildSearchBar(),
                  const SizedBox(height: 16),

                  // 2. Flow-dependent Body Content
                  if (_flowState == CreateRfqFlowState.initial) ...[
                    // Category Shortcuts Grid (3x2)
                    _buildCategoryShortcuts(categoryProvider.categories),
                    const SizedBox(height: 16),

                    // Collapsed Quick Fix Card
                    _buildQuickFixCard(),
                    const SizedBox(height: 24),

                    // Recently Booked Services
                    _buildRecentlyBookedServices(categoryProvider.categories),
                    const SizedBox(height: 16),
                  ] else if (_flowState == CreateRfqFlowState.search) ...[
                    // Collapsed Quick Fix Card (accessible above search results)
                    _buildQuickFixCard(),
                    const SizedBox(height: 16),

                    // Search Results
                    _buildSearchResults(categoryProvider),
                    const SizedBox(height: 16),
                  ] else if (_flowState == CreateRfqFlowState.quickFix) ...[
                    // Expanded Quick Fix Card (with inner Continue button)
                    _buildQuickFixCard(),
                    const SizedBox(height: 16),
                  ],

                  // 3. Normal Bottom Continue Button (Hidden when Quick Fix mode is active)
                  if (_flowState != CreateRfqFlowState.quickFix) ...[
                    RfqContinueButtonWidget(
                      onPressed: _onContinuePressed,
                      isLoading: _isProcessing,
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
