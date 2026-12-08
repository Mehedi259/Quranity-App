import 'package:get/get.dart';

import '../network/dio_client.dart';

/// High-level API service — wraps DioClient with GET/POST helpers.
/// Feature-specific providers should extend or use this service.
class ApiService extends GetxService {
  final DioClient _client = DioClient();

  // ─── Generic GET ────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
  }) async {
    return await _client.get(endpoint, queryParameters: queryParameters);
  }

  // ─── Generic POST ───────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> post(
    String endpoint, {
    Map<String, dynamic>? body,
  }) async {
    return await _client.post(endpoint, body: body);
  }

  // ─── Generic PUT ────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> put(
    String endpoint, {
    Map<String, dynamic>? body,
  }) async {
    return await _client.put(endpoint, body: body);
  }

  // ─── Generic PATCH ──────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> patch(
    String endpoint, {
    Map<String, dynamic>? body,
  }) async {
    return await _client.patch(endpoint, body: body);
  }

  // ─── Generic DELETE ─────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> delete(
    String endpoint, {
    Map<String, dynamic>? body,
  }) async {
    return await _client.delete(endpoint, body: body);
  }



}
