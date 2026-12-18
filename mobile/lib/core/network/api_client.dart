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
      AuthInterceptor(dio: dio, onSessionExpired: onSessionExpired),
    );

    // Initialize custom base URL if configured
    _loadCustomBaseUrl();
  }

  Future<void> _loadCustomBaseUrl() async {
    final customUrl = await StorageService.getCustomBaseUrl();
    if (customUrl != null && customUrl.trim().isNotEmpty) {
      dio.options.baseUrl = customUrl.trim();
    }
  }

  void updateBaseUrl(String newUrl) {
    dio.options.baseUrl = newUrl.trim();
    StorageService.setCustomBaseUrl(newUrl.trim());
  }

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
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
  }) async {
    try {
      final response = await dio.post(path, data: data, queryParameters: queryParameters);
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
      final response = await dio.patch(path, data: data, queryParameters: queryParameters);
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
      final response = await dio.delete(path, data: data, queryParameters: queryParameters);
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
      return ApiException.fromResponse(response.statusCode ?? 500, response.data);
    }

    return ApiException(
      statusCode: 0,
      code: 'UNKNOWN_NETWORK_ERROR',
      message: error.message ?? 'An unexpected network error occurred.',
    );
  }
}

