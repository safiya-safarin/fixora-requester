import '../../shared/constants/api_list.dart';

class CommercialApiList {
  static const String baseUrl = ApiList.baseUrl;

  // ---------------------------------------------------------------------------
  // Enterprise Verification Endpoints (/api/ecommerce/verification/*)
  // ---------------------------------------------------------------------------
  static const String verification = '$baseUrl/api/ecommerce/verification';
  static const String verificationStart =
      '$baseUrl/api/ecommerce/verification/start';
  static const String verificationDocuments =
      '$baseUrl/api/ecommerce/verification/documents';
  static String verificationDocument(String documentId) =>
      '$baseUrl/api/ecommerce/verification/documents/$documentId';
  static const String verificationSubmit =
      '$baseUrl/api/ecommerce/verification/submit';
  static const String verificationStatus =
      '$baseUrl/api/ecommerce/verification/status';

  // ---------------------------------------------------------------------------
  // Commercial Invoices Endpoints (/api/ecommerce/invoices/*)
  // ---------------------------------------------------------------------------
  static const String invoices = '$baseUrl/api/ecommerce/invoices';
  static const String invoiceSummary =
      '$baseUrl/api/ecommerce/invoices/summary';
  static String invoice(String invoiceId) =>
      '$baseUrl/api/ecommerce/invoices/$invoiceId';
  static String invoicePdf(String invoiceId) =>
      '$baseUrl/api/ecommerce/invoices/$invoiceId/pdf';
  static String invoiceSendEmail(String invoiceId) =>
      '$baseUrl/api/ecommerce/invoices/$invoiceId/send-email';
}
