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
      final message = data['message']?.toString() ?? 'An unexpected error occurred';
      final detailsRaw = data['details'];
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
      message: 'Unable to connect to server. Please check your internet connection.',
    );
  }

  @override
  String toString() {
    if (details.isNotEmpty) {
      return '$message: ${details.join(", ")}';
    }
    return message;
  }
}

