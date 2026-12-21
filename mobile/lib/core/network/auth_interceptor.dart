import 'package:dio/dio.dart';
import '../storage/secure_storage_service.dart';
import '../constants/api_endpoints.dart';

class AuthInterceptor extends Interceptor {
  final Dio dio;
  int _session = 0;
  void reset() {
    _session++;
    _pending = null;
  }

  final void Function()? onSessionExpired;

  AuthInterceptor({required this.dio, this.onSessionExpired});

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.extra.putIfAbsent('session', () => _session);
    if (options.extra['session'] != _session) {
      return handler.reject(
        DioException(requestOptions: options, type: DioExceptionType.cancel),
      );
    }
    // Skip token header for register and login requests
    if (options.path.contains(ApiEndpoints.register) ||
        options.path.contains(ApiEndpoints.login)) {
      return handler.next(options);
    }

    if (!options.headers.containsKey('Authorization') ||
        options.headers['Authorization'] == null) {
      final token = await StorageService.getAccessToken();
      if (options.extra['session'] != _session) {
        return handler.reject(
          DioException(requestOptions: options, type: DioExceptionType.cancel),
        );
      }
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
    final isRefreshRoute = err.requestOptions.path.contains(
      ApiEndpoints.refresh,
    );
    final isLoginRoute = err.requestOptions.path.contains(ApiEndpoints.login);

    final opts = err.requestOptions;
    if (!isAuthError ||
        isRefreshRoute ||
        isLoginRoute ||
        opts.extra['retried'] == true ||
        opts.headers['Authorization'] == null) {
      return handler.next(err);
    }
    try {
      final current = await StorageService.getAccessToken();
      if (current == null || opts.extra['session'] != _session) {
        return handler.next(err);
      }
      final token = opts.headers['Authorization'] != 'Bearer $current'
          ? current
          : await (_pending ??= _rotate().whenComplete(() => _pending = null));
      if (token == null || opts.extra['session'] != _session) {
        return handler.next(err);
      }
      opts.extra['retried'] = true;
      opts.headers['Authorization'] = 'Bearer $token';
      return handler.resolve(await dio.fetch(opts));
    } on DioException catch (e) {
      return handler.next(e);
    } catch (_) {
      return handler.next(err);
    }
  }

  Future<String?>? _pending;
  Future<String?> _rotate() async {
    final old = await StorageService.getRefreshToken();
    if (old != null && old.isNotEmpty) {
      try {
        final res = await dio.post(
          ApiEndpoints.refresh,
          data: {'refreshToken': old},
        );
        if (await StorageService.getRefreshToken() != old) return null;
        final access = res.data['accessToken'] as String;
        await StorageService.saveTokens(
          accessToken: access,
          refreshToken: res.data['refreshToken'] as String,
        );
        return access;
      } on DioException catch (e) {
        if (e.response?.statusCode != 401 ||
            await StorageService.getRefreshToken() != old) {
          rethrow;
        }
      }
    }
    await StorageService.clearSession();
    onSessionExpired?.call();
    return null;
  }
}
