// ============================================================================
// HADITH DETAIL CONTROLLER
// ============================================================================

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../data/providers/hadith_api_provider.dart';
import '../../../../core/services/save_service.dart';
import '../hadith_collection_model.dart';

class HadithDetailController extends GetxController {
  final RxList<HadithChapter> chapters = <HadithChapter>[].obs;
  final RxList<HadithItem> hadiths = <HadithItem>[].obs;
  final RxBool isLoadingHadiths = false.obs;
  final RxBool isLoadingCollection = true.obs;
  final RxString errorMessage = ''.obs;
  final RxInt selectedChapterIndex = 0.obs;

  final RxInt currentPage = 1.obs;
  static const int _perPage = 20;
  final RxBool hasMore = true.obs;

  late HadithCollection collection;
  final HadithApiProvider _api = HadithApiProvider();
  late SaveService _saveService;
  final RxBool isSaved = false.obs;

  @override
  void onInit() {
    super.onInit();
    _saveService = Get.find<SaveService>();
    collection = Get.arguments as HadithCollection;
    isSaved.value = _saveService.isHadithSaved(collection.id);
    _loadCollection();
  }

  /// Load full collection data from API, then show chapters + first chapter hadiths
  Future<void> _loadCollection() async {
    try {
      isLoadingCollection.value = true;
      errorMessage.value = '';

      // This fetches ALL hadiths for the collection and caches them
      await _api.ensureCollectionLoaded(collection.id);

      // Now chapters are available
      chapters.value = _api.getChapters(collection.id);

      isLoadingCollection.value = false;

      if (chapters.isNotEmpty) {
        loadHadithsForChapter(0);
      } else {
        errorMessage.value = 'No chapters found for this collection.';
      }
    } catch (e) {
      isLoadingCollection.value = false;
      errorMessage.value = e.toString().replaceAll('Exception: ', '');
      debugPrint('[HadithDetail] Collection load error: $e');
    }
  }

  // ── Select a chapter and load its hadiths ─────────────────────────────────
  Future<void> loadHadithsForChapter(int chapterIndex) async {
    if (chapterIndex >= chapters.length) return;
    selectedChapterIndex.value = chapterIndex;
    hadiths.clear();
    currentPage.value = 1;
    hasMore.value = true;
    errorMessage.value = '';
    await _fetchPage();
  }

  // ── Load next page ─────────────────────────────────────────────────────────
  Future<void> loadMore() async {
    if (!hasMore.value || isLoadingHadiths.value) return;
    currentPage.value++;
    await _fetchPage(append: true);
  }

  Future<void> _fetchPage({bool append = false}) async {
    final ch = chapters[selectedChapterIndex.value];
    try {
      isLoadingHadiths.value = true;
      errorMessage.value = '';

      final items = await _api.getHadithsForChapterBilingual(
        collectionId: collection.id,
        bookNumber: ch.bookNumber,
        page: currentPage.value,
        perPage: _perPage,
      );

      if (append) {
        hadiths.addAll(items);
      } else {
        hadiths.value = items;
      }

      // Check if more pages exist using cached total
      final cachedTotal = _api.getCachedTotal(collection.id, ch.bookNumber);
      if (cachedTotal >= 0) {
        hasMore.value = hadiths.length < cachedTotal;
      } else {
        hasMore.value = items.length >= _perPage;
      }

      isLoadingHadiths.value = false;
    } catch (e) {
      isLoadingHadiths.value = false;
      errorMessage.value = e.toString().replaceAll('Exception: ', '');
      debugPrint('[HadithDetail] Error: $e');
      if (!append) {
        Get.snackbar(
          'Error',
          'Could not load hadiths. Check internet connection.',
          snackPosition: SnackPosition.TOP,
          duration: const Duration(seconds: 3),
          backgroundColor: const Color(0xFF1E1E1E),
          colorText: Colors.white,
        );
      }
    }
  }

  Future<void> retry() async {
    if (chapters.isEmpty) {
      // Retry full collection load
      await _loadCollection();
    } else {
      currentPage.value = 1;
      hadiths.clear();
      hasMore.value = true;
      errorMessage.value = '';
      await _fetchPage();
    }
  }

  Future<void> toggleSave() async {
    await _saveService.toggleHadith(collection);
    isSaved.value = _saveService.isHadithSaved(collection.id);
    Get.snackbar(
      isSaved.value ? 'Saved' : 'Removed',
      isSaved.value
          ? '${collection.nameEnglish} saved to bookmarks'
          : '${collection.nameEnglish} removed from bookmarks',
      snackPosition: SnackPosition.TOP,
      duration: const Duration(seconds: 2),
      backgroundColor: const Color(0xFF1E1E1E),
      colorText: const Color(0xFFCCA766),
    );
  }
}
