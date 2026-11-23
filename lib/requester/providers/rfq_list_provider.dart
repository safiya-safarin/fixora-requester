import 'package:flutter/foundation.dart';
import '../models/rfq_list_model.dart';
import '../../shared/models/rfq_details_model.dart';
import '../repositories/rfq_repository.dart';
import '../../shared/utils/shared_preferences_helper.dart';

class RfqListProvider with ChangeNotifier {
  static const List<String> filterLabels = [
    'All',
    'Requests',
    'Received',
    'Accepted',
    'Completed',
  ];

  final RfqRepository _repository = RfqRepository();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _hasLoadedRfqs = false;
  bool get hasLoadedRfqs => _hasLoadedRfqs;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _isDetailsLoading = false;
  bool get isDetailsLoading => _isDetailsLoading;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  String _selectedFilter = 'All';
  String get selectedFilter => _selectedFilter;

  List<RfqListModel> _allRfqs = [];
  List<RfqListModel> get allRfqs => _allRfqs;

  RfqDetailsModel? _selectedRfqDetails;
  RfqDetailsModel? get selectedRfqDetails => _selectedRfqDetails;

  String uiCategoryForStatus(String? backendStatus) {
    return _getUiCategoryForStatus(backendStatus);
  }

  String _getUiCategoryForStatus(String? backendStatus) {
    if (backendStatus == null) return 'Requests'; // Default
    final lower = backendStatus.toLowerCase();

    // Map backend status to the 4 specific tabs: Requests, Received, Accepted, Completed
    if (lower == 'sent' ||
        lower == 'open' ||
        lower == 'waiting' ||
        lower == 'submitted') {
      return 'Requests';
    } else if (lower == 'received' || lower == 'quotes received') {
      return 'Received';
    } else if (lower == 'accepted' || lower == 'awarded') {
      return 'Accepted';
    } else if (lower == 'completed') {
      return 'Completed';
    }

    return 'Requests'; // Fallback
  }

  int getCountForFilter(String filter) {
    if (filter == 'All') return _allRfqs.length;

    return _allRfqs.where((rfq) {
      return uiCategoryForStatus(rfq.status) == filter;
    }).length;
  }

  List<RfqListModel> get filteredRfqs {
    return _allRfqs.where((rfq) {
      // 1. Filter by Status
      bool matchesStatus = true;
      if (_selectedFilter != 'All') {
        final uiCategory = _getUiCategoryForStatus(rfq.status);
        matchesStatus = uiCategory == _selectedFilter;
      }

      // 2. Filter by Search Query
      bool matchesSearch = true;
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();

        final service = rfq.service?.toLowerCase() ?? '';
        final title = rfq.projectTitle?.toLowerCase() ?? '';
        final rfqNo = rfq.rfqNumber?.toLowerCase() ?? '';
        final reqNo = rfq.requestNumber?.toLowerCase() ?? '';
        final company = rfq.companyName?.toLowerCase() ?? '';

        matchesSearch =
            service.contains(query) ||
            title.contains(query) ||
            rfqNo.contains(query) ||
            reqNo.contains(query) ||
            company.contains(query);
      }

      return matchesStatus && matchesSearch;
    }).toList();
  }

  String? _lastAccountType;

  Future<void> fetchRfqs({bool force = false}) async {
    final currentAccountType = await SharedPreferencesHelper.getAccountType();
    if (currentAccountType != _lastAccountType) {
      _lastAccountType = currentAccountType;
      _hasLoadedRfqs = false;
      _allRfqs = [];
    }

    if (_isLoading) return;
    if (!force && _hasLoadedRfqs) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final rfqs = await _repository.getRfqs();
      _allRfqs = rfqs;
      _hasLoadedRfqs = true;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Unable to load Jobs. Please try again.';
      debugPrint('Error fetching RFQs: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void invalidateCache() {
    _hasLoadedRfqs = false;
  }

  void clear() {
    _allRfqs = [];
    _selectedRfqDetails = null;
    _hasLoadedRfqs = false;
    _isLoading = false;
    _isDetailsLoading = false;
    _errorMessage = null;
    _lastAccountType = null;
    _searchQuery = '';
    _selectedFilter = 'All';
    notifyListeners();
  }

  Future<void> fetchRfqDetails(String rfqId) async {
    _isDetailsLoading = true;
    _selectedRfqDetails = null; // Clear previous
    _errorMessage = null;
    notifyListeners();

    try {
      _selectedRfqDetails = await _repository.getRfqDetails(rfqId);
    } catch (e) {
      _selectedRfqDetails = null;
      if (e.toString().contains('403') ||
          e.toString().toLowerCase().contains('forbidden')) {
        _errorMessage = "You don't have permission to view this request.";
      } else {
        _errorMessage = "Unable to load request details.";
      }
      debugPrint('Error fetching RFQ Details: $e');
    } finally {
      _isDetailsLoading = false;
      notifyListeners();
    }
  }

  String normalizeFilter(String? filter) {
    if (filter != null && filterLabels.contains(filter)) {
      return filter;
    }
    return 'All';
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setFilter(String filter) {
    _selectedFilter = normalizeFilter(filter);
    notifyListeners();
  }
}
