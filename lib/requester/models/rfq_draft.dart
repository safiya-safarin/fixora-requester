import 'quick_fix_service_model.dart';
import 'service_category_model.dart';

class RfqDraft {
  // Account Context & Isolation
  String? accountType;
  bool isDomestic = false;

  String get requestTypeLabel => isDomestic ? 'Domestic Job' : 'Commercial Job';

  // Step 1
  ServiceCategoryModel? selectedCategory;
  bool isQuickFix = false;
  Map<String, int> quickFixQuantities = {};
  double quickFixSubtotal = 0.0;
  List<QuickFixSelectedItem> selectedQuickFixServices = [];

  // Step 2
  String? projectTitle;
  String? projectDescription;
  String? priorityLevel;
  String? projectRequestId;

  // Step 3
  String? siteName;
  String? building;
  String? street;
  String? city;
  String? state;
  String? postcode;
  String? country;
  double? latitude;
  double? longitude;
  String? contactPerson;
  String? jobTitle;
  String? phoneNumber;
  String? emailAddress;
  String? accessInstructions;

  // Step 4
  DateTime? serviceDate;
  String? serviceTime;
  String? requestPriority;
  bool canBeRescheduled = false;
  String? estimatedDuration;

  // Step 5 & Final Submit
  List<String> uploadedFiles = []; // Mock list of file names/paths
  String? requestNumber; // Added for Success screen
  String? status;
  String? submittedAt;
}
