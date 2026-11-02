import 'dart:async';
import 'package:dio/dio.dart';
import '../storage/secure_storage_service.dart';
import '../constants/api_endpoints.dart';

class AuthInterceptor extends Interceptor {
  final Dio dio;
  final void Function()? onSessionExpired;
  Completer<String?>? _refreshCompleter;

  AuthInterceptor({required this.dio, this.onSessionExpired});

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Skip token header for register and login requests
    if (options.path.contains(ApiEndpoints.register) ||
        options.path.contains(ApiEndpoints.login)) {
      return handler.next(options);
    }

    if (!options.headers.containsKey('Authorization') ||
        options.headers['Authorization'] == null) {
      final token = await StorageService.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    return handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final response = err.response;
    final isAuthError = response?.statusCode == 401;
    final isRefreshRoute = err.requestOptions.path.contains(ApiEndpoints.refresh);
    final isLoginRoute = err.requestOptions.path.contains(ApiEndpoints.login);

    if (isAuthError && !isRefreshRoute && !isLoginRoute) {
      if (_refreshCompleter != null && !_refreshCompleter!.isCompleted) {
        // Another concurrent request is already refreshing tokens. Wait for it.
        try {
          final newToken = await _refreshCompleter!.future;
          if (newToken != null && newToken.isNotEmpty) {
            final retryOptions = err.requestOptions;
            retryOptions.headers['Authorization'] = 'Bearer $newToken';
            final retryResponse = await dio.fetch(retryOptions);
            return handler.resolve(retryResponse);
          }
        } catch (_) {
          return handler.next(err);
        }
      } else {
        _refreshCompleter = Completer<String?>();
        try {
          final refreshToken = await StorageService.getRefreshToken();
          if (refreshToken == null || refreshToken.isEmpty) {
            _refreshCompleter?.complete(null);
            _refreshCompleter = null;
            await StorageService.clearSession();
            onSessionExpired?.call();
            return handler.reject(err);
          }

          // Request new token pair
          final refreshDio = Dio(BaseOptions(baseUrl: dio.options.baseUrl));
          final res = await refreshDio.post(
            ApiEndpoints.refresh,
            data: {'refreshToken': refreshToken},
          );

          if (res.statusCode == 200 && res.data != null) {
            final newAccessToken = res.data['accessToken']?.toString();
            final newRefreshToken = res.data['refreshToken']?.toString();

            if (newAccessToken != null && newRefreshToken != null) {
              await StorageService.saveTokens(
                accessToken: newAccessToken,
                refreshToken: newRefreshToken,
              );

              _refreshCompleter?.complete(newAccessToken);
              _refreshCompleter = null;

              // Retry original request with newly acquired access token
              final retryOptions = err.requestOptions;
              retryOptions.headers['Authorization'] = 'Bearer $newAccessToken';
              final retryResponse = await dio.fetch(retryOptions);
              return handler.resolve(retryResponse);
            }
          }

          _refreshCompleter?.complete(null);
          _refreshCompleter = null;
        } catch (_) {
          _refreshCompleter?.complete(null);
          _refreshCompleter = null;
          await StorageService.clearSession();
          onSessionExpired?.call();
          return handler.reject(err);
        }
      }
    }

    return handler.next(err);
  }
}
