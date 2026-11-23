class EstimatedResponseHelper {
  static String getEstimatedResponseTime(String? priority) {
    switch (priority?.toLowerCase()) {
      case 'emergency':
        return 'Within 30 Minutes';
      case 'medium':
        return 'Within 12 Hours';
      case 'low':
        return 'Within 24 Hours';
      case 'high':
      default:
        return 'Within 3 Hours';
    }
  }
}
