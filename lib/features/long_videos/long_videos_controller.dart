import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/network/api_constants.dart';
import '../../core/services/api_service.dart';
import 'models/long_video_model.dart';

class LongVideosController extends GetxController {
  late final ApiService _apiService;

  // ─── Observable State ────────────────────────────────────────────────────────
  final videos      = <LongVideoModel>[].obs;
  final isLoading   = true.obs;
  final isRefreshing = false.obs;
  final errorMsg    = ''.obs;

  // ─── Lifecycle ───────────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    _apiService = Get.find<ApiService>();
    fetchLongVideos();
  }

  // ─── Fetch ───────────────────────────────────────────────────────────────────
  Future<void> fetchLongVideos({bool isRefresh = false}) async {
    try {
      if (isRefresh) {
        isRefreshing.value = true;
      } else {
        isLoading.value = true;
      }
      errorMsg.value = '';

      final dynamic response = await _apiService.get(
        ApiConstants.videos,
        queryParameters: {'keyword': 'long'},
      );

      final List<dynamic> rawList = switch (response) {
        List()                                        => response,
        Map<String, dynamic> m when m['data'] is List => m['data'] as List,
        Map<String, dynamic> m when m['results'] is List => m['results'] as List,
        _                                             => <dynamic>[],
      };

      final parsed = rawList
          .whereType<Map>()
          .map((e) => LongVideoModel.fromJson(Map<String, dynamic>.from(e)))
          .where((v) => v.videoFile.isNotEmpty && v.videoType == 'long')
          .toList();

      videos.assignAll(parsed);
      debugPrint('✅ [LongVideos] Fetched ${parsed.length} long video(s)');
    } catch (e, stack) {
      errorMsg.value = 'failed_to_load_videos'.tr;
      debugPrint('❌ [LongVideos] Fetch error: $e\n$stack');
    } finally {
      isLoading.value   = false;
      isRefreshing.value = false;
    }
  }

  /// Pull-to-refresh handler exposed to the View
  Future<void> onRefresh() => fetchLongVideos(isRefresh: true);
}
