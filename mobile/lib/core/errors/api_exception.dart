class ApiException implements Exception {
  final int statusCode;
  final String code;
  final String message;
  final List<String> details;

  ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.details = const [],
  });

  factory ApiException.fromResponse(int statusCode, dynamic data) {
    if (data is Map<String, dynamic>) {
      final code = data['code']?.toString() ?? 'ERROR_$statusCode';
      final message =
          data['message']?.toString() ?? 'An unexpected error occurred';
      final detailsRaw = data['details'] ?? data['message'];
      List<String> details = [];
      if (detailsRaw is List) {
        details = detailsRaw.map((e) => e.toString()).toList();
      }
      return ApiException(
        statusCode: statusCode,
        code: code,
        message: message,
        details: details,
      );
    }
    return ApiException(
      statusCode: statusCode,
      code: 'HTTP_$statusCode',
      message: 'Server error ($statusCode)',
    );
  }

  factory ApiException.networkError(dynamic error) {
    return ApiException(
      statusCode: 0,
      code: 'NETWORK_ERROR',
      message:
          'Unable to connect to server. Please check your internet connection.',
    );
  }

  @override
  String toString() {
    if (statusCode == 0) return 'Check your internet connection and try again.';
    if (statusCode >= 500) return 'Service unavailable. Try again shortly.';
    if (statusCode == 401) return 'Check your sign-in details and try again.';
    if (statusCode == 403) return 'You do not have permission for this action.';
    if (message.contains('INSUFFICIENT_STOCK')) {
      return 'Not enough stock for this change.';
    }
    if (message.contains('remaining invoice balance')) {
      return 'Payment exceeds the balance due.';
    }
    if (message.contains('Refund exceeds')) {
      return 'Refund exceeds the original payment.';
    }
    if (statusCode == 404) return 'Record unavailable. Refresh and try again.';
    if (statusCode == 409 && message.contains('Already recorded')) {
      return 'Already recorded. Refresh and check your records.';
    }
    return 'Check the details and try again.';
  }
}
