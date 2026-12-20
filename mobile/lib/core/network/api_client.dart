import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../errors/api_exception.dart';
import '../storage/secure_storage_service.dart';
import 'auth_interceptor.dart';

class ApiClient {
  late final Dio dio;
  void Function()? onSessionExpired;

  ApiClient({this.onSessionExpired}) {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiEndpoints.defaultBaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      AuthInterceptor(
        dio: dio,
        onSessionExpired: () => onSessionExpired?.call(),
      ),
    );

    // Initialize custom base URL if configured
    ready = _loadCustomBaseUrl();
  }

  late final Future<void> ready;
  bool _overridden = false;
  Future<void> _loadCustomBaseUrl() async {
    if (!kDebugMode || ApiEndpoints.configured.isNotEmpty) return;
    final customUrl = await StorageService.getCustomBaseUrl();
    if (!_overridden && customUrl != null && customUrl.trim().isNotEmpty) {
      dio.options.baseUrl = customUrl.trim();
    }
  }

  final _pending = <String, Future<dynamic>>{};
  final _uncertain = <String, String>{};
  void resetSession() {
    _pending.clear();
    _uncertain.clear();
    dio.interceptors.whereType<AuthInterceptor>().single.reset();
  }

  void updateBaseUrl(String newUrl) {
    if (!kDebugMode) return;
    _overridden = true;
    dio.options.baseUrl = newUrl.trim();
    StorageService.setCustomBaseUrl(newUrl.trim());
  }

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      await ready;
      final response = await dio.get(path, queryParameters: queryParameters);
      return response.data;
    } on DioException catch (e) {
      throw _handleDioError(e);
    } catch (e) {
      throw ApiException(statusCode: 0, code: 'UNKNOWN', message: e.toString());
    }
  }

  Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) {
    if (data is! Map ||
        !(path == ApiEndpoints.invoices ||
            path == ApiEndpoints.customers ||
            path == '/invoices/income' ||
            path.endsWith('/payments') ||
            path.endsWith('/adjust') ||
            path.endsWith('/use'))) {
      return _send(path, data, queryParameters);
    }
    final fingerprint = jsonEncode([path, queryParameters, data]);
    return _pending.putIfAbsent(fingerprint, () {
      final rng = Random.secure();
      final key = _uncertain.putIfAbsent(
        fingerprint,
        () => 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replaceAllMapped(
          RegExp('[xy]'),
          (m) => (m[0] == 'x' ? rng.nextInt(16) : 8 + rng.nextInt(4))
              .toRadixString(16),
        ),
      );
      return _submitOnce(
        path,
        {...data, 'requestId': key},
        queryParameters,
        fingerprint,
        key,
      );
    });
  }

  Future<dynamic> _submitOnce(
    String path,
    dynamic data,
    Map<String, dynamic>? query,
    String fingerprint,
    String key,
  ) async {
    var retry = false;
    try {
      return await _send(path, data, query);
    } on ApiException catch (e) {
      retry = e.statusCode == 0 || e.statusCode >= 500;
      rethrow;
    } finally {
      if (_uncertain[fingerprint] == key) {
        _pending.remove(fingerprint);
        if (!retry) {
          _uncertain.remove(fingerprint);
        }
      }
    }
  }

  Future<dynamic> _send(
    String path,
    dynamic data,
    Map<String, dynamic>? queryParameters,
  ) async {
    try {
      await ready;
      final response = await dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleDioError(e);
    } catch (e) {
      throw ApiException(statusCode: 0, code: 'UNKNOWN', message: e.toString());
    }
  }

  Future<dynamic> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      await ready;
      final response = await dio.patch(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleDioError(e);
    } catch (e) {
      throw ApiException(statusCode: 0, code: 'UNKNOWN', message: e.toString());
    }
  }

  Future<dynamic> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      await ready;
      final response = await dio.delete(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleDioError(e);
    } catch (e) {
      throw ApiException(statusCode: 0, code: 'UNKNOWN', message: e.toString());
    }
  }

  ApiException _handleDioError(DioException error) {
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return ApiException.networkError(error);
    }

    final response = error.response;
    if (response != null) {
      return ApiException.fromResponse(
        response.statusCode ?? 500,
        response.data,
      );
    }

    return ApiException(
      statusCode: 0,
      code: 'UNKNOWN_NETWORK_ERROR',
      message: error.message ?? 'An unexpected network error occurred.',
    );
  }
}

extension PagedRead on ApiClient {
  Future<List<dynamic>> pages(
    String path, {
    required Map<String, dynamic> queryParameters,
  }) async {
    final result = <dynamic>[];
    var page = queryParameters['page'] as int? ?? 1;
    while (true) {
      final response = await get(
        path,
        queryParameters: {'limit': 100, ...queryParameters, 'page': page},
      );
      if (response is List) return response;
      final items = (response['items'] ?? response['data']) as List;
      result.addAll(items);
      final last = response['meta']?['pages'] as int? ?? page;
      if (items.isEmpty ||
          page >= last ||
          queryParameters.containsKey('page')) {
        return result;
      }
      page++;
    }
  }
}
