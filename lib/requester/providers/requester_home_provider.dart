import 'package:flutter/material.dart';
import '../models/mock_requester_models.dart';
import '../models/home_service_item.dart';
import '../models/quick_fix_service_model.dart';
import '../models/service_category_model.dart';

class RequesterHomeProvider extends ChangeNotifier {
  bool _isLoading = true;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<StatModel> _stats = [];
  List<StatModel> get stats => _stats;

  List<RfqModel> _recentRfqs = [];
  List<RfqModel> get recentRfqs => _recentRfqs;

  List<ActivityModel> _activities = [];
  List<ActivityModel> get activities => _activities;

  List<ProviderModel> _recommendedProviders = [];
  List<ProviderModel> get recommendedProviders => _recommendedProviders;

  // In-Screen Search & Filter State
  String _searchQuery = '';
  String _selectedCategory = 'All';

  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  bool get isFiltered =>
      _searchQuery.trim().isNotEmpty || _selectedCategory != 'All';

  // Available categories
  final List<String> _categories = [
    'All',
    'Cleaning',
    'IT Solutions',
    'Plumbing',
  ];
  List<String> get categories => List.unmodifiable(_categories);

  // Curated available works/services
  final List<HomeServiceItem> _allServices = [
    const HomeServiceItem(
      id: 'srv_bath_clean',
      title: 'Bathroom Cleaning',
      subtitle: 'Sparkling clean, fresh bathroom.',
      altSubtitle: 'Sparkling clean, sanitized spaces',
      category: 'Cleaning',
      categories: ['Cleaning'],
      keywords: [
        'cleaning',
        'clean',
        'bathroom',
        'restroom',
        'toilet',
        'wash',
        'sparkling',
        'sanitized',
        'shower',
        'tiles',
      ],
      bgColor: Color(0xFFFDF0F3), // Soft pastel blush
      borderColor: Color(0xFFFDE2E7),
      imageAsset: 'assets/images/home/popular_bathroom_cleaning.png',
      icon: Icons.bathtub_outlined,
      iconColor: Color(0xFFE11D48),
    ),
    const HomeServiceItem(
      id: 'srv_deep_clean',
      title: 'Home Deep Cleaning',
      subtitle: 'Thorough care, spotless home.',
      altSubtitle: 'Thorough home, spotless finish',
      category: 'Cleaning',
      categories: ['Cleaning'],
      keywords: [
        'cleaning',
        'clean',
        'home',
        'deep',
        'spotless',
        'house',
        'sanitize',
        'maid',
        'dusting',
        'mop',
      ],
      bgColor: Color(0xFFFFF2E8), // Soft pastel peach
      borderColor: Color(0xFFFFE5D3),
      imageAsset: 'assets/images/home/popular_home_deep_cleaning.png',
      icon: Icons.cleaning_services_outlined,
      iconColor: Color(0xFFEA580C),
    ),
    const HomeServiceItem(
      id: 'srv_sofa_carpet',
      title: 'Sofa & Carpet Clean',
      subtitle: 'Fresh look, spotless comfort.',
      altSubtitle: 'Fresh fabrics, spotless comfort',
      category: 'Cleaning',
      categories: ['Cleaning'],
      keywords: [
        'cleaning',
        'clean',
        'sofa',
        'carpet',
        'couch',
        'fabric',
        'rug',
        'upholstery',
        'cushion',
        'vacuum',
      ],
      bgColor: Color(0xFFEFEFFA), // Soft pastel lavender
      borderColor: Color(0xFFE3E3F7),
      imageAsset: 'assets/images/home/popular_sofa_carpet_clean.png',
      icon: Icons.chair_outlined,
      iconColor: Color(0xFF7C3AED),
    ),
    const HomeServiceItem(
      id: 'srv_plumb_pipe',
      title: 'Plumbing & Pipe Repair',
      subtitle: 'Leak detection, fixture replacement.',
      altSubtitle: 'Leak detection, fixture replacements',
      category: 'Plumbing',
      categories: ['Plumbing'],
      keywords: [
        'plumbing',
        'pipe',
        'repair',
        'leak',
        'fixture',
        'drain',
        'water',
        'tap',
        'faucet',
        'sink',
        'toilet',
      ],
      bgColor: Color(0xFFE8F4FC), // Soft pastel ice blue
      borderColor: Color(0xFFD4EBF9),
      imageAsset: 'assets/images/home/popular_plumbing_pipe_repair.png',
      icon: Icons.plumbing_outlined,
      iconColor: Color(0xFF2563EB),
    ),
    const HomeServiceItem(
      id: 'srv_ac_clean',
      title: 'AC Cleaning & Servicing',
      subtitle: 'Filter cleaning, cooling & coil check.',
      altSubtitle: 'Filter cleaning, cooling & coil check',
      category: 'AC & HVAC',
      categories: ['Cleaning', 'AC & HVAC'],
      keywords: [
        'ac',
        'hvac',
        'air conditioner',
        'cooling',
        'cleaning',
        'clean',
        'filter',
        'coil',
        'servicing',
        'ventilation',
        'repair',
        'air con',
      ],
      bgColor: Color(0xFFCFFAFE),
      borderColor: Color(0xFFA5F3FC),
      imageAsset: 'assets/images/home/popular_ac_hvac.png',
      icon: Icons.ac_unit_rounded,
      iconColor: Color(0xFF0891B2),
    ),
    const HomeServiceItem(
      id: 'srv_elec_wiring',
      title: 'Electrical Wiring & Fix',
      subtitle: 'Circuit repair, switches & fuse check.',
      altSubtitle: 'Circuit repair, switches & fuse check',
      category: 'Electrical',
      categories: ['Electrical'],
      keywords: [
        'electrical',
        'electrician',
        'wiring',
        'wire',
        'switch',
        'socket',
        'fuse',
        'power',
        'light',
        'lighting',
        'breaker',
        'repair',
      ],
      bgColor: Color(0xFFFEF3C7),
      borderColor: Color(0xFFFDE68A),
      imageAsset: 'assets/images/home/popular_electrical.png',
      icon: Icons.bolt_rounded,
      iconColor: Color(0xFFD97706),
    ),
    const HomeServiceItem(
      id: 'srv_paint_touchup',
      title: 'Painting & Touchups',
      subtitle: 'Interior wall paint, surface coating.',
      altSubtitle: 'Interior wall paint, surface coating',
      category: 'Painting',
      categories: ['Painting'],
      keywords: [
        'painting',
        'paint',
        'wall',
        'color',
        'touchup',
        'roller',
        'primer',
        'decorating',
        'interior',
      ],
      bgColor: Color(0xFFFCE7F3),
      borderColor: Color(0xFFFBCFE8),
      imageAsset: 'assets/images/home/popular_painting.png',
      icon: Icons.format_paint_rounded,
      iconColor: Color(0xFFDB2777),
    ),
    const HomeServiceItem(
      id: 'srv_carp_repair',
      title: 'Carpentry & Furniture Repair',
      subtitle: 'Custom woodwork, hinge & door repair.',
      altSubtitle: 'Custom woodwork, hinge & door repair',
      category: 'Carpentry',
      categories: ['Carpentry'],
      keywords: [
        'carpentry',
        'carpenter',
        'wood',
        'furniture',
        'door',
        'table',
        'chair',
        'cabinet',
        'shelf',
        'hinge',
        'repair',
      ],
      bgColor: Color(0xFFFFEDD5),
      borderColor: Color(0xFFFED7AA),
      imageAsset: 'assets/images/home/popular_carpentry.png',
      icon: Icons.handyman_rounded,
      iconColor: Color(0xFFEA580C),
    ),
    const HomeServiceItem(
      id: 'srv_it_smarthome',
      title: 'IT Solutions & Smart Home',
      subtitle: 'WiFi router, smart device & network setup.',
      altSubtitle: 'WiFi router, smart device & network setup',
      category: 'IT Solutions',
      categories: ['IT Solutions'],
      keywords: [
        'it solutions',
        'it',
        'smart home',
        'wifi',
        'network',
        'router',
        'cctv',
        'computer',
        'setup',
        'tech',
        'internet',
      ],
      bgColor: Color(0xFFEDE9FE),
      borderColor: Color(0xFFDDD6FE),
      imageAsset: 'assets/images/home/popular_it_solutions.png',
      icon: Icons.wifi_rounded,
      iconColor: Color(0xFF7C3AED),
    ),
    const HomeServiceItem(
      id: 'srv_appliance_repair',
      title: 'Appliance Repair & Service',
      subtitle: 'Washing machine, fridge & TV repair.',
      altSubtitle: 'Washing machine, fridge & TV repair',
      category: 'Appliance',
      categories: ['IT Solutions', 'Appliance'],
      keywords: [
        'appliance',
        'fridge',
        'refrigerator',
        'washing machine',
        'dryer',
        'microwave',
        'oven',
        'dishwasher',
        'tv',
        'repair',
        'it solutions',
      ],
      bgColor: Color(0xFFE0E7FF),
      borderColor: Color(0xFFC7D2FE),
      imageAsset: 'assets/images/home/popular_appliance.png',
      icon: Icons.tv_rounded,
      iconColor: Color(0xFF4F46E5),
    ),
  ];

  List<HomeServiceItem> get allServices => List.unmodifiable(_allServices);

  /// Services filtered by combined category and search query
  List<HomeServiceItem> get filteredServices {
    return _allServices.where((item) {
      final matchesCat = item.matchesCategory(_selectedCategory);
      if (!matchesCat) return false;

      final matchesQuery = item.matchesSearchQuery(_searchQuery);
      return matchesQuery;
    }).toList();
  }

  /// Default 4 popular services matching reference screenshot
  List<HomeServiceItem> get popularServices {
    return _allServices.take(4).toList();
  }

  RequesterHomeProvider() {
    _loadData();
  }

  Future<void> _loadData() async {
    _isLoading = true;
    notifyListeners();

    // Load initial data
    try {
      _stats = MockRequesterData.getStats();
      _recentRfqs = MockRequesterData.getRecentRfqs();
      _activities = MockRequesterData.getActivities();
      _recommendedProviders = MockRequesterData.getRecommendedProviders();
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Failed to load home data.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Update search query and notify listeners immediately (no debounce needed for local filtering)
  void setSearchQuery(String query) {
    final trimmed = query.trim();
    if (_searchQuery != trimmed) {
      _searchQuery = trimmed;
      notifyListeners();
    }
  }

  /// Update selected category tab
  void setSelectedCategory(String category) {
    if (_selectedCategory != category) {
      _selectedCategory = category;
      notifyListeners();
    }
  }

  /// Clear search input while keeping category filter intact
  void clearSearch() {
    if (_searchQuery.isNotEmpty) {
      _searchQuery = '';
      notifyListeners();
    }
  }

  /// Reset all filters back to default
  void resetFilters() {
    bool changed = false;
    if (_searchQuery.isNotEmpty) {
      _searchQuery = '';
      changed = true;
    }
    if (_selectedCategory != 'All') {
      _selectedCategory = 'All';
      changed = true;
    }
    if (changed) {
      notifyListeners();
    }
  }

  /// Merge external dynamic categories from CategoryProvider if available
  void syncCategories(List<ServiceCategoryModel> apiCategories) {
    if (apiCategories.isEmpty) return;
    bool updated = false;
    for (final cat in apiCategories) {
      if (cat.name.isNotEmpty && !_categories.contains(cat.name)) {
        _categories.add(cat.name);
        updated = true;
      }
    }
    if (updated) {
      notifyListeners();
    }
  }

  /// Merge external dynamic quick fix services if available
  void syncExternalServices(List<QuickFixServiceModel> quickFixServices) {
    if (quickFixServices.isEmpty) return;
    bool updated = false;
    for (final qf in quickFixServices) {
      final exists = _allServices.any(
        (s) =>
            s.id == qf.id ||
            s.title.toLowerCase() == qf.name.toLowerCase().trim(),
      );
      if (!exists) {
        _allServices.add(
          HomeServiceItem(
            id: qf.id,
            title: qf.name,
            subtitle: '${qf.formattedPrice} ${qf.pricingUnit}',
            altSubtitle: qf.name,
            category: 'Quick Fix',
            categories: const ['Quick Fix', 'All'],
            keywords: [
              qf.name.toLowerCase(),
              'quick fix',
              'repair',
              'fast',
              'service',
            ],
            bgColor: const Color(0xFFF0FDF4),
            borderColor: const Color(0xFFDCFCE7),
            imageAsset: 'assets/images/home/popular_plumbing_pipe_repair.png',
            icon: Icons.flash_on_rounded,
            iconColor: const Color(0xFF16A34A),
          ),
        );
        updated = true;
      }
    }
    if (updated) {
      notifyListeners();
    }
  }
}
