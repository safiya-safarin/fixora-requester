class ApiException implements Exception {
  final String message;
  final int? statusCode;

  /// True when the request never reached the server (no network, DNS
  /// "Failed host lookup", connection/receive timeout). These must never be
  /// treated as auth failures.
  final bool isNetworkError;

  ApiException(this.message, [this.statusCode, this.isNetworkError = false]);

  @override
  String toString() {
    return message;
  }
}
