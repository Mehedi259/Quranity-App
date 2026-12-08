// ============================================================================
// SURAH DETAIL CONTROLLER - WITH API INTEGRATION + AUDIO
// ============================================================================
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import '../../../core/services/save_service.dart';
import '../../../data/providers/quran_api_provider.dart';
import '../models/surah_model.dart';
import 'ayah_model.dart';

class SurahDetailController extends GetxController {
  // â”€â”€ Observables â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  final RxList<Ayah> ayahs = <Ayah>[].obs;
  final RxBool isLoading = false.obs;
  final RxInt currentPage = 1.obs;
  final RxString surahName = ''.obs;
  final RxString errorMessage = ''.obs;

  // Reading progress (0.0 - 1.0)
  final RxDouble readingProgress = 0.0.obs;

  // Currently visible ayah index
  final RxInt currentAyahIndex = 0.obs;

  // Show transliteration toggle
  final RxBool showTransliteration = false.obs;

  // â”€â”€ Audio â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  late AudioPlayer _audioPlayer;
  final RxBool isPlaying = false.obs;
  final RxBool isAudioLoading = false.obs;
  final RxInt playingAyahIndex = (-1).obs;
  final RxDouble audioProgress = 0.0.obs;   // 0.0â€“1.0 for current ayah
  List<String> _ayahAudioUrls = [];

  // â”€â”€ Scroll â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  late ScrollController scrollController;

  // ── Surah data ───────────────────────────────────────────────────────────────
  Surah? surah;
  final QuranApiProvider _quranApi = QuranApiProvider();
  late SaveService _saveService;
  final RxBool isSaved = false.obs;

  // â”€â”€ Selection â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  final RxSet<int> selectedAyahs = <int>{}.obs;
  final Rx<Ayah?> currentSelectedAyah = Rx<Ayah?>(null);

  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  @override
  void onInit() {
    super.onInit();
    _audioPlayer = AudioPlayer();
    scrollController = ScrollController();
    scrollController.addListener(_onScroll);

    _audioPlayer.playerStateStream.listen(_onPlayerStateChanged);
    _audioPlayer.positionStream.listen(_onPositionChanged);
    _audioPlayer.processingStateStream.listen(_onProcessingState);

    surah = Get.arguments as Surah?;
    if (surah != null) {
      surahName.value = surah!.nameEnglish;
      _saveService = Get.find<SaveService>();
      isSaved.value = _saveService.isSurahSaved(surah!.number);
      loadAyahs();
    }
  }

  // â”€â”€ Scroll listener â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  void _onScroll() {
    if (!scrollController.hasClients) return;
    final max = scrollController.position.maxScrollExtent;
    if (max <= 0) return;
    final current = scrollController.offset;
    readingProgress.value = (current / max).clamp(0.0, 1.0);

    if (ayahs.isNotEmpty) {
      final approxIndex = ((current / max) * ayahs.length)
          .floor()
          .clamp(0, ayahs.length - 1);
      currentAyahIndex.value = approxIndex;
      if (ayahs[approxIndex].page > 0) {
        currentPage.value = ayahs[approxIndex].page;
      }
    }
  }

  // â”€â”€ Audio listeners â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  void _onPlayerStateChanged(PlayerState state) {
    isPlaying.value = state.playing;
    isAudioLoading.value =
        state.processingState == ProcessingState.loading ||
        state.processingState == ProcessingState.buffering;
  }

  void _onPositionChanged(Duration position) {
    final duration = _audioPlayer.duration;
    if (duration != null && duration.inMilliseconds > 0) {
      audioProgress.value =
          (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
    }
  }

  void _onProcessingState(ProcessingState state) {
    // Auto-advance to next ayah when current finishes
    if (state == ProcessingState.completed) {
      _playNextAyah();
    }
  }

  // â”€â”€ Load ayahs from API â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Future<void> loadAyahs() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final data = await _quranApi.getSurahDetail(surah!.number);

      final arabicEdition = data['arabic'] as Map<String, dynamic>;
      final englishEdition = data['english'] as Map<String, dynamic>;
      final translitEdition = data['transliteration'] as Map<String, dynamic>;

      final arabicAyahs =
          List<Map<String, dynamic>>.from(arabicEdition['ayahs']);
      final englishAyahs =
          List<Map<String, dynamic>>.from(englishEdition['ayahs']);
      final translitAyahs =
          List<Map<String, dynamic>>.from(translitEdition['ayahs']);

      final mergedAyahs = <Ayah>[];
      for (int i = 0; i < arabicAyahs.length; i++) {
        mergedAyahs.add(Ayah.fromAlQuranCloud(
          arabicAyah: arabicAyahs[i],
          englishAyah: englishAyahs[i],
          translitAyah: translitAyahs[i],
        ));
      }

      ayahs.value = mergedAyahs;
      if (mergedAyahs.isNotEmpty) {
        currentPage.value = mergedAyahs.first.page;
      }

      isLoading.value = false;

      // Pre-load audio URLs in background
      _loadAudioUrls();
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

  // â”€â”€ Load audio URLs â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Future<void> _loadAudioUrls() async {
    try {
      _ayahAudioUrls =
          await _quranApi.getSurahAyahAudioUrls(surah!.number);
    } catch (_) {
      // Build fallback URLs using global ayah number
      _ayahAudioUrls = ayahs
          .map((a) => QuranApiProvider.ayahAudioUrl(a.number))
          .toList();
    }
  }

  // â”€â”€ Play / Pause toggle â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Future<void> togglePlayPause() async {
    if (isPlaying.value) {
      await _audioPlayer.pause();
    } else {
      if (playingAyahIndex.value < 0 || playingAyahIndex.value >= ayahs.length) {
        await _playAyahAt(0);
      } else {
        await _audioPlayer.play();
      }
    }
  }

  // ── Play specific ayah index ──────────────────────────────────────────────
  Future<void> _playAyahAt(int index) async {
    if (index < 0 || index >= ayahs.length) return;
    if (_ayahAudioUrls.isEmpty) await _loadAudioUrls();
    // Fallback: build URLs directly from global ayah numbers
    if (_ayahAudioUrls.isEmpty || index >= _ayahAudioUrls.length) {
      _ayahAudioUrls = ayahs
          .map((a) => QuranApiProvider.ayahAudioUrl(a.number))
          .toList();
    }
    if (index >= _ayahAudioUrls.length) return;

    try {
      isAudioLoading.value = true;
      playingAyahIndex.value = index;
      currentAyahIndex.value = index;

      final url = _ayahAudioUrls[index];
      await _audioPlayer.stop();
      await _audioPlayer.setUrl(url);
      await _audioPlayer.play();
      isAudioLoading.value = false;

      // Scroll to this ayah
      _scrollToAyah(index);
    } catch (e) {
      isAudioLoading.value = false;
      isPlaying.value = false;
      playingAyahIndex.value = -1;
      debugPrint('[Audio] Error playing ayah $index: $e');
      Get.snackbar(
        'error'.tr,
        'check_internet_retry'.tr,
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 3),
      );
    }
  }

  void _playNextAyah() {
    final next = playingAyahIndex.value + 1;
    if (next < ayahs.length) {
      _playAyahAt(next);
    } else {
      // Surah finished
      isPlaying.value = false;
      playingAyahIndex.value = -1;
      audioProgress.value = 0.0;
    }
  }

  // â”€â”€ Navigation â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  void scrollToPrevAyah() {
    if (isPlaying.value) {
      final prev = playingAyahIndex.value - 1;
      if (prev >= 0) _playAyahAt(prev);
    } else {
      if (currentAyahIndex.value > 0) {
        currentAyahIndex.value--;
        _scrollToAyah(currentAyahIndex.value);
      }
    }
  }

  void scrollToNextAyah() {
    if (isPlaying.value) {
      _playNextAyah();
    } else {
      if (currentAyahIndex.value < ayahs.length - 1) {
        currentAyahIndex.value++;
        _scrollToAyah(currentAyahIndex.value);
      }
    }
  }

  void _scrollToAyah(int index) {
    if (!scrollController.hasClients || ayahs.isEmpty) return;
    final max = scrollController.position.maxScrollExtent;
    final targetOffset = (index / ayahs.length) * max;
    scrollController.animateTo(targetOffset,
        duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
  }

  void toggleTransliteration() {
    showTransliteration.value = !showTransliteration.value;
  }

  void toggleAyahSelection(Ayah ayah) {
    if (selectedAyahs.contains(ayah.numberInSurah)) {
      selectedAyahs.remove(ayah.numberInSurah);
      currentSelectedAyah.value = null;
    } else {
      selectedAyahs.add(ayah.numberInSurah);
      currentSelectedAyah.value = ayah;
    }
  }

  bool isAyahSelected(int ayahNumber) =>
      selectedAyahs.contains(ayahNumber);

  void clearSelection() {
    selectedAyahs.clear();
    currentSelectedAyah.value = null;
  }

  Future<void> toggleSave() async {
    if (surah == null) return;
    await _saveService.toggleSurah(surah!);
    isSaved.value = _saveService.isSurahSaved(surah!.number);
    Get.snackbar(
      isSaved.value ? 'saved'.tr : 'removed'.tr,
      isSaved.value
          ? 'saved_to_bookmarks'.trParams({'name': surah!.nameEnglish})
          : 'removed_from_bookmarks'.trParams({'name': surah!.nameEnglish}),
      snackPosition: SnackPosition.TOP,
      duration: const Duration(seconds: 2),
      backgroundColor: const Color(0xFF1E1E1E),
      colorText: const Color(0xFFCCA766),
    );
  }

  @override
  void onClose() {
    _audioPlayer.dispose();
    scrollController.removeListener(_onScroll);
    scrollController.dispose();
    ayahs.clear();
    selectedAyahs.clear();
    super.onClose();
  }
}
