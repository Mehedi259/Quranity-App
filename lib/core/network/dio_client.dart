import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart' hide Response, FormData, MultipartFile;

import '../services/storage_service.dart';
import 'api_constants.dart';
import 'app_exceptions.dart';
import '../../app/routes/app_routes.dart';

/// Dio-based HTTP client with:
///  • automatic Bearer token injection
///  • 401 → auto refresh → retry
///  • pretty debug logging
///  • unified error mapping to [AppException]
class DioClient {
  DioClient._();
  static final DioClient _instance = DioClient._();
  factory DioClient() => _instance;

  /// Set by AuthService.onInit() to keep in-memory auth state in sync
  /// when the interceptor forces a logout. Avoids circular imports.
  static VoidCallback? onForceLogout;

  late final Dio _dio;
  bool _initialized = false;

  // ─── Call once from main() or first use ─────────────────────────────────
  void init() {
    if (_initialized) return;
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(milliseconds: ApiConstants.connectTimeout),
        receiveTimeout: const Duration(milliseconds: ApiConstants.receiveTimeout),
        sendTimeout:    const Duration(milliseconds: ApiConstants.sendTimeout),
        headers: {
          'Accept':       ApiConstants.accept,
          'Content-Type': ApiConstants.contentType,
        },
      ),
    );

    // Auth interceptor first — injects token before logging so Authorization
    // header is visible in debug output, and handles 401 refresh.
    _dio.interceptors.add(_AuthInterceptor(_dio));

    // Logging (debug only) — added after Auth so logs show the actual token.
    if (kDebugMode) {
      _dio.interceptors.add(LogInterceptor(
        requestBody:  true,
        responseBody: true,
        logPrint: (o) => debugPrint(o.toString()),
      ));
    }

    _initialized = true;
  }

  // Lazy init guard
  Dio get _d {
    if (!_initialized) init();
    return _dio;
  }

  // ─── GET ────────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final res = await _d.get(path, queryParameters: queryParameters);
      return _toMap(res.data);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  // ─── POST ───────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final res = await _d.post(path, data: body);
      return _toMap(res.data);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  // ─── PUT ────────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final res = await _d.put(path, data: body);
      return _toMap(res.data);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  // ─── PATCH ──────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final res = await _d.patch(path, data: body);
      return _toMap(res.data);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  // ─── DELETE ─────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final res = await _d.delete(path, data: body);
      return _toMap(res.data);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  // ─── MULTIPART PATCH (profile picture) ──────────────────────────────────
  Future<Map<String, dynamic>> multipartPatch(
    String path, {
    Map<String, String>? fields,
    String? filePath,
    String? fileField,
  }) async {
    try {
      final formData = await _buildFormData(fields: fields, filePath: filePath, fileField: fileField);
      final res = await _d.patch(
        path,
        data: formData,
        options: Options(
          extra: {
            // Store raw metadata so _AuthInterceptor can rebuild FormData on retry
            '_isMultipart': true,
            '_multipartFields': fields,
            '_multipartFilePath': filePath,
            '_multipartFileField': fileField,
          },
        ),
      );
      return _toMap(res.data);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  /// Builds a fresh [FormData] — called both on first attempt and on retry.
  static Future<FormData> _buildFormData({
    Map<String, String>? fields,
    String? filePath,
    String? fileField,
  }) async {
    final formData = FormData();
    if (fields != null) {
      formData.fields.addAll(
        fields.entries.map((e) => MapEntry(e.key, e.value)),
      );
    }
    if (filePath != null && fileField != null) {
      formData.files.add(MapEntry(
        fileField,
        await MultipartFile.fromFile(filePath),
      ));
    }
    return formData;
  }

  // ─── Helpers ────────────────────────────────────────────────────────────
  Map<String, dynamic> _toMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data == null) return {};
    return {'data': data};
  }

  AppException _mapDioError(DioException e) {
    // ── Connection-level errors ──────────────────────────────────────────────
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout    ||
        e.type == DioExceptionType.sendTimeout) {
      return const NetworkException();
    }

    if (e.type == DioExceptionType.connectionError) {
      // On Flutter Web the browser blocks cross-origin HTTP requests unless the
      // server sends proper CORS headers (Access-Control-Allow-Origin).
      final errMsg = e.error?.toString() ?? '';
      if (kIsWeb || errMsg.contains('XMLHttpRequest') || errMsg.contains('CORS')) {
        if (kDebugMode) {
          debugPrint('🌐 [NETWORK] CORS / Web connection error detected.');
          debugPrint('🌐 [NETWORK] If running on Web, ensure backend has CORS headers enabled.');
          debugPrint('🌐 [NETWORK] If running on Mobile, ensure phone is on SAME WiFi as server ($ApiConstants.baseUrl).');
        }
        return const AppException(
          'Connection failed. If you are on Web, this is likely a CORS issue. '
          'Please ensure the backend allows cross-origin requests or try on an Android emulator/device.',
        );
      }
      return const NetworkException();
    }

    // ── HTTP status errors ───────────────────────────────────────────────────
    final statusCode = e.response?.statusCode ?? 0;
    final body = e.response?.data;
    final message = _extractMessage(body);

    switch (statusCode) {
      case 400: return AppException(message, statusCode: 400);
      case 401: 
        return UnauthorizedException(
          message == 'Something went wrong.' || message == 'error_general'.tr
              ? 'invalid_credentials'.tr 
              : message,
        );
      case 403:
        final remaining = (body is Map) ? (body['remaining'] as int?) : null;
        return ForbiddenException(message: message, remaining: remaining);
      case 404: return NotFoundException('Error 404: $message');
      case 422: return AppException(message, statusCode: 422);
      case 500:
      case 502:
      case 503: 
      case 504: return ServerException('Error $statusCode: $message');
      default:  return AppException(message, statusCode: statusCode);
    }
  }

  String _extractMessage(dynamic body) {
    if (kDebugMode) debugPrint('🚨 RAW API ERROR: $body');
    if (body == null) return 'error_general'.tr;
    if (body is Map<String, dynamic>) {
      if (body['detail'] != null)             return body['detail'].toString();
      if (body['message'] != null)            return body['message'].toString();
      if (body['error'] != null)              return body['error'].toString();
      if (body['non_field_errors'] is List) {
        final list = body['non_field_errors'] as List;
        if (list.isNotEmpty) return list.first.toString();
      }
      for (final val in body.values) {
        if (val is List && val.isNotEmpty)    return val.first.toString();
        if (val is String)                    return val;
      }
    }
    return 'error_general'.tr;
  }
}

// ─── Auth Interceptor ─────────────────────────────────────────────────────────
class _AuthInterceptor extends Interceptor {
  final Dio _dio;
  bool _isRefreshing = false;
  final List<Completer<String>> _queue = [];

  _AuthInterceptor(this._dio);

  StorageService get _storage => Get.find<StorageService>();

  // 1. Inject Bearer token into every request EXCEPT public endpoints
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final isPublicEndpoint = options.path.contains(ApiConstants.register) ||
        options.path.contains(ApiConstants.login) ||
        options.path.contains(ApiConstants.verifyEmail) ||
        options.path.contains(ApiConstants.forgotPassword) ||
        options.path.contains(ApiConstants.verifyForgotPasswordOTP) ||
        options.path.contains(ApiConstants.resetPassword) ||
        options.path.contains(ApiConstants.googleTokenLogin) ||
        options.path.contains(ApiConstants.appleTokenLogin);

    if (!isPublicEndpoint) {
      final token = await _storage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = '${ApiConstants.bearerPrefix}$token';
      }
    }
    handler.next(options);
  }

  // 2. Pass successful responses through
  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    handler.next(response);
  }

  // 3. On 401 → refresh token → retry original request
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final statusCode = err.response?.statusCode;

    if (statusCode != 401 ||
        err.requestOptions.path.contains(ApiConstants.refreshToken) ||
        err.requestOptions.path.contains(ApiConstants.login) ||
        err.requestOptions.path.contains(ApiConstants.register) ||
        err.requestOptions.path.contains(ApiConstants.verifyEmail) ||
        err.requestOptions.path.contains(ApiConstants.forgotPassword) ||
        err.requestOptions.path.contains(ApiConstants.verifyForgotPasswordOTP) ||
        err.requestOptions.path.contains(ApiConstants.resetPassword) ||
        err.requestOptions.path.contains(ApiConstants.googleTokenLogin) ||
        err.requestOptions.path.contains(ApiConstants.appleTokenLogin)) {
    
      handler.next(err);
      return;
    }

    final refreshToken = await _storage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      // Only force a logout/navigation if a session actually existed. A 401
      // on a background call before the user has logged in (e.g. subscription
      // bootstrap on first launch) must NOT yank the user mid-splash.
      if (_storage.isLoggedIn) {
        await _logout();
      }
      handler.next(err);
      return;
    }

    // Already refreshing → queue this request
    if (_isRefreshing) {
      final completer = Completer<String>();
      _queue.add(completer);
      try {
        final newToken = await completer.future;
        final retried  = await _retry(err.requestOptions, newToken);
        handler.resolve(retried);
      } catch (_) {
        handler.next(err);
      }
      return;
    }

    // Start refresh
    _isRefreshing = true;
    try {
      if (kDebugMode) debugPrint('🔄 [TOKEN] Refreshing access token...');

      // Use a fresh Dio (no interceptors) to avoid infinite loop
      final freshDio = Dio(BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        headers: {
          'Accept':       ApiConstants.accept,
          'Content-Type': ApiConstants.contentType,
        },
      ));
      final res = await freshDio.post(
        ApiConstants.refreshToken,
        data: {'refresh': refreshToken},
      );

      final newAccess   = res.data['access']  as String?;
      final newRefresh  = res.data['refresh'] as String?;
      if (newAccess == null || newAccess.isEmpty) throw Exception('No access token in refresh response');

      await _storage.saveAccessToken(newAccess);
      // Save rotated refresh token when backend sends one (ROTATE_REFRESH_TOKENS).
      if (newRefresh != null && newRefresh.isNotEmpty) {
        await _storage.saveRefreshToken(newRefresh);
        if (kDebugMode) debugPrint('✅ [TOKEN] Refresh token rotated');
      }
      if (kDebugMode) debugPrint('✅ [TOKEN] Access token refreshed');

      // Resolve all queued requests
      for (final c in _queue) { c.complete(newAccess); }
      _queue.clear();

      // Retry original request
      final retried = await _retry(err.requestOptions, newAccess);
      handler.resolve(retried);
    } catch (e) {
      if (kDebugMode) debugPrint('❌ [TOKEN] Refresh failed: $e');
      for (final c in _queue) { c.completeError(e); }
      _queue.clear();
      if (_storage.isLoggedIn) {
        await _logout();
      }
      handler.next(err);
    } finally {
      _isRefreshing = false;
    }
  }

  Future<Response> _retry(RequestOptions req, String newToken) async {
    // If the original request was multipart, we MUST rebuild a fresh FormData.
    // Dio finalizes FormData after the first send — reusing it throws:
    // "Bad state: The FormData has already been finalized."
    dynamic data = req.data;
    final extra = req.extra;
    if (extra['_isMultipart'] == true) {
      data = await DioClient._buildFormData(
        fields:    extra['_multipartFields']    as Map<String, String>?,
        filePath:  extra['_multipartFilePath']  as String?,
        fileField: extra['_multipartFileField'] as String?,
      );
    }

    return _dio.request(
      req.path,
      data:            data,
      queryParameters: req.queryParameters,
      options: Options(
        method:  req.method,
        headers: {...req.headers, 'Authorization': '${ApiConstants.bearerPrefix}$newToken'},
        extra:   extra,
      ),
    );
  }

  Future<void> _logout() async {
    await _storage.clearAll();
    DioClient.onForceLogout?.call();
    Get.offAllNamed(AppRoutes.registrationScreen);
  }
}

