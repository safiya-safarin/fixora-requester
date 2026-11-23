import '../../shared/constants/api_list.dart';

class DomesticApiList {
  static const String baseUrl = ApiList.baseUrl;

  // 1. Domestic Profile
  static const String profile = '$baseUrl/api/home/profile';
  static const String uploadPhoto = '$baseUrl/api/home/profile/upload-photo';

  // 2. Domestic Properties
  static const String properties = '$baseUrl/api/home/properties';
  static String property(String id) => '$baseUrl/api/home/properties/$id';
  static String defaultProperty(String id) =>
      '$baseUrl/api/home/properties/$id/default';

  // 3. Domestic Invoices (501 Not Implemented)
  static const String invoices = '$baseUrl/api/home/invoices';
  static String invoice(String id) => '$baseUrl/api/home/invoices/$id';
  static String downloadInvoice(String id) =>
      '$baseUrl/api/home/invoices/$id/download';

  // 4. Domestic Notifications
  static const String notifications = '$baseUrl/api/home/notifications';
  static String markNotificationRead(String id) =>
      '$baseUrl/api/home/notifications/$id/read';
  static const String markAllNotificationsRead =
      '$baseUrl/api/home/notifications/read-all';
  static const String unreadCount =
      '$baseUrl/api/home/notifications/unread-count';

  // 5. Domestic Help & Support
  static const String support = '$baseUrl/api/home/support';
  static const String supportTickets = '$baseUrl/api/home/support/tickets';
  static String supportTicketDetails(String id) =>
      '$baseUrl/api/home/support/tickets/$id';

  // 6. Domestic App Settings
  static const String settings = '$baseUrl/api/home/settings';
}
