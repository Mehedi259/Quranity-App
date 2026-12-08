// ============================================================================
// QURAN LIST CONTROLLER - WITH SELECTION & API INTEGRATION
// Location: lib/features/Quran/quran_list_controller.dart
// ============================================================================

import 'package:get/get.dart';
import '../../app/routes/app_routes.dart';
import '../../core/services/save_service.dart';
import '../../data/providers/quran_api_provider.dart';
import 'models/surah_model.dart';

class QuranListController extends GetxController {
  // Observable list of all Surahs
  final RxList<Surah> surahList = <Surah>[].obs;
  final RxList<Surah> filteredSurahList = <Surah>[].obs;

  // Selection state
  final RxSet<int> selectedSurahs = <int>{}.obs;
  final RxBool isSelectionMode = false.obs;

  // Loading state
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  // Selected tab (0 for Qur'an, 1 for Hadith)
  final RxInt selectedTab = 0.obs;

  // Last opened surah number — drives the "currently reading" gold border
  final RxInt lastOpenedSurahNumber = 0.obs;

  // API provider
  final QuranApiProvider _quranApi = QuranApiProvider();
  late SaveService _saveService;

  @override
  void onInit() {
    super.onInit();
    _saveService = Get.find<SaveService>();
    loadSurahs();
  }

  Future<void> loadSurahs() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final rawList = await _quranApi.getAllSurahs();

      final surahs = rawList
          .map((json) => Surah.fromAlQuranCloud(json))
          .toList();

      surahList.value = surahs;
      filteredSurahList.value = surahs;

      isLoading.value = false;
    } catch (e) {
      isLoading.value = false;
      errorMessage.value = e.toString();
      Get.snackbar(
        'error'.tr,
        'failed_to_load_surahs_snack'.tr,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  // Toggle selection for a Surah
  void toggleSelection(Surah surah) {
    if (selectedSurahs.contains(surah.number)) {
      selectedSurahs.remove(surah.number);
      if (selectedSurahs.isEmpty) {
        isSelectionMode.value = false;
      }
    } else {
      selectedSurahs.add(surah.number);
      isSelectionMode.value = true;
    }
  }

  // Check if a Surah is selected
  bool isSelected(int surahNumber) {
    return selectedSurahs.contains(surahNumber);
  }

  // Clear all selections
  void clearSelection() {
    selectedSurahs.clear();
    isSelectionMode.value = false;
  }

  // Select all Surahs
  void selectAll() {
    selectedSurahs.addAll(
      filteredSurahList.map((surah) => surah.number),
    );
    isSelectionMode.value = true;
  }

  // Navigate to Surah detail
  void navigateToSurahDetail(Surah surah) async {
    if (isSelectionMode.value) {
      toggleSelection(surah);
    } else {
      lastOpenedSurahNumber.value = surah.number;
      await Get.toNamed(
        AppRoutes.surahDetail,
        arguments: surah,
      );
      // Optional: If you want to update the highlight when returning from Detail (if Detail returned new surah ID)
      // if (result != null && result is int) { lastOpenedSurahNumber.value = result; }
    }
  }

  // Long press to enter selection mode
  void onLongPress(Surah surah) {
    isSelectionMode.value = true;
    toggleSelection(surah);
  }

  void changeTab(int index) async {
    selectedTab.value = index;
    if (index == 1) {
      await Get.toNamed(AppRoutes.hadithList);
      // Reset tab to Quran when returning
      selectedTab.value = 0;
    }
  }

  void goToSaved() => Get.toNamed(AppRoutes.savedScreen);

  bool isSurahSaved(int surahNumber) =>
      _saveService.isSurahSaved(surahNumber);

  Future<void> toggleSurahSave(Surah surah) =>
      _saveService.toggleSurah(surah);


  @override
  void onClose() {
    surahList.clear();
    filteredSurahList.clear();
    selectedSurahs.clear();
    super.onClose();
  }
}