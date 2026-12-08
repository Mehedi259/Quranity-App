import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/core/network/api_constants.dart';
import 'package:quranity/core/network/app_exceptions.dart';
import 'package:quranity/core/services/auth_service/auth_service.dart';
import 'package:quranity/core/services/storage_service.dart';

class EditProfileController extends GetxController {
  final _authService = Get.find<AuthService>();
  final _storage     = Get.find<StorageService>();

  // Form Controllers
  final fullNameController = TextEditingController();
  final emailController    = TextEditingController();

  // Currently selected local image path (picked from gallery/camera)
  final selectedImagePath = ''.obs;

  // Existing profile picture URL from the server (shown until user picks a new one)
  final existingPictureUrl = ''.obs;

  final ImagePicker _picker = ImagePicker();

  RxBool get isLoading => _authService.isLoading;

  // Cache version — only incremented after a successful profile picture update
  // This ensures CachedNetworkImage caches properly between screen visits
  // but forces a re-fetch when the picture actually changes.
  final _cacheVersion = 0.obs;

  /// Returns absolute image URL with stable cache key.
  /// CachedNetworkImage caches by URL — the ?v= param only changes
  /// when _cacheVersion increments (i.e. after a profile update).
  String get fullImageUrl {
    final url = existingPictureUrl.value;
    if (url.isEmpty) return '';
    String absUrl;
    if (url.startsWith('http://') || url.startsWith('https://')) {
      absUrl = url;
    } else {
      final base = ApiConstants.baseUrl.endsWith('/')
          ? ApiConstants.baseUrl.substring(0, ApiConstants.baseUrl.length - 1)
          : ApiConstants.baseUrl;
      absUrl = '$base$url';
    }
    // Strip stale ?v= param then append stable cache version
    final uri = Uri.tryParse(absUrl);
    if (uri == null) return absUrl;
    final clean = uri.replace(queryParameters: {}).toString();
    final cleanNoQ = clean.endsWith('?') ? clean.substring(0, clean.length - 1) : clean;
    return '$cleanNoQ?v=${_cacheVersion.value}';
  }

  @override
  void onInit() {
    super.onInit();
    _loadUserData();
    // Re-sync when AuthService.currentUser changes (e.g. after save completes)
    ever(_authService.currentUser, (_) => _syncFromCurrentUser());
  }

  /// Sync form fields from already-loaded currentUser (no network call)
  void _syncFromCurrentUser() {
    final user = _authService.currentUser.value;
    if (user == null) return;
    fullNameController.text  = user.fullName;
    emailController.text     = user.email;
    // Only update existingPictureUrl if selectedImagePath is empty
    // (don't overwrite a just-picked local image with old server URL)
    if (selectedImagePath.value.isEmpty) {
      existingPictureUrl.value = user.profilePicture ?? _storage.userPicture ?? '';
    }
  }

  @override
  void onClose() {
    // DON'T dispose TextEditingControllers here — GC handles it safely.
    super.onClose();
  }

  /// Load user data — shows cached data instantly, then fetches fresh from API
  void _loadUserData() {
    // Step 1: Load from cache immediately (instant, no network wait)
    final user = _authService.currentUser.value;
    if (user != null) {
      fullNameController.text  = user.fullName;
      emailController.text     = user.email;
      existingPictureUrl.value = user.profilePicture ?? _storage.userPicture ?? '';
      if (kDebugMode) debugPrint('👤 [EDIT PROFILE] Cache loaded: ${user.email} | pic: ${existingPictureUrl.value}');
    }

    // Step 2: Silently fetch fresh data from API without showing loader
    _fetchProfileFromApi();
  }

  /// Silently fetch fresh profile — updates fields with latest server data
  Future<void> _fetchProfileFromApi() async {
    try {
      if (kDebugMode) debugPrint('👤 [EDIT PROFILE] Silently fetching GET api/auth/me/');
      await _authService.getProfileSilently(); // updates currentUser → ever() fires → _syncFromCurrentUser()
      if (kDebugMode) debugPrint('✅ [EDIT PROFILE] Fresh profile loaded silently');
    } catch (e) {
      if (kDebugMode) debugPrint('❌ [EDIT PROFILE] API fetch failed: $e');
    }
  }

  /// Change Profile Photo
  void changePhoto() {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Color(0xFF2A2A2A),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('select_photo_source'.tr,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white)),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: AppColors.primaryGold),
              title: Text('camera'.tr, style: const TextStyle(color: Colors.white)),
              onTap: () { Get.back(); _pickImage(ImageSource.camera); },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: AppColors.primaryGold),
              title: Text('gallery'.tr, style: const TextStyle(color: Colors.white)),
              onTap: () { Get.back(); _pickImage(ImageSource.gallery); },
            ),
            ListTile(
              leading: const Icon(Icons.cancel_outlined, color: Colors.red),
              title: Text('cancel'.tr, style: const TextStyle(color: Colors.white)),
              onTap: () => Get.back(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(source: source, imageQuality: 80);
      if (file != null) {
        selectedImagePath.value = file.path;
        if (kDebugMode) debugPrint('🖼️ [EDIT PROFILE] Image picked: ${file.path}');
      }
    } catch (e) {
      if (kDebugMode) debugPrint('❌ [EDIT PROFILE] Image pick error: $e');
    }
  }

  bool _validateForm() {
    if (fullNameController.text.trim().isEmpty) {
      _showError('validation_error'.tr, 'empty_name_error'.tr);
      return false;
    }
    if (emailController.text.trim().isEmpty || !GetUtils.isEmail(emailController.text.trim())) {
      _showError('validation_error'.tr, 'invalid_email_error'.tr);
      return false;
    }
    return true;
  }

  /// Save Profile Changes — PATCH api/auth/profile/
  Future<void> saveChanges() async {
    if (!_validateForm()) return;

    try {
      if (kDebugMode) {
        debugPrint('👤 [EDIT PROFILE] Calling PATCH api/auth/profile/');
        debugPrint('👤 [EDIT PROFILE] full_name: ${fullNameController.text.trim()}');
        if (selectedImagePath.value.isNotEmpty) {
          debugPrint('👤 [EDIT PROFILE] picture: ${selectedImagePath.value}');
        }
      }

      // Step 1 — PATCH profile (internally: PATCH → cache → getProfileSilently)
      await _authService.updateProfile(
        fullName:    fullNameController.text.trim(),
        picturePath: selectedImagePath.value.isNotEmpty
            ? selectedImagePath.value
            : null,
      );

      // Step 2 — After updateProfile + getProfileSilently completes,
      // currentUser now has the FULL fresh data from server including new picture URL.
      final freshUser = _authService.currentUser.value;
      if (freshUser != null) {
        fullNameController.text  = freshUser.fullName;
        emailController.text     = freshUser.email;

        // Server returns absolute or relative URL — normalize it
        final rawPic = freshUser.profilePicture ?? '';
        existingPictureUrl.value = rawPic;

        // Increment cache version so CachedNetworkImage re-fetches the new picture
        _cacheVersion.value++;

        // Clear local file path — we now show the server URL instead
        selectedImagePath.value = '';

        if (kDebugMode) {
          debugPrint('✅ [EDIT PROFILE] Synced from server | pic: $rawPic');
          debugPrint('✅ [EDIT PROFILE] Full URL: $fullImageUrl');
        }
      }

      _showSuccess('profile_updated_title'.tr, 'profile_updated_message'.tr);

      // Brief pause so user sees the updated avatar before going back
      await Future.delayed(const Duration(milliseconds: 800));
      Get.back();

    } catch (e) {
      final message = e is AppException ? e.message : e.toString();
      if (kDebugMode) debugPrint('❌ [EDIT PROFILE] Error: $message');
      _showError('error'.tr, message);
    }
  }

  void _showSuccess(String title, String message) => Get.snackbar(
        title, message,
        backgroundColor: Colors.green.withValues(alpha: 0.9),
        colorText: Colors.white,
        icon: const Icon(Icons.check_circle, color: Colors.white),
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 3),
      );

  void _showError(String title, String message) => Get.snackbar(
        title, message,
        backgroundColor: Colors.red.withValues(alpha: 0.9),
        colorText: Colors.white,
        icon: const Icon(Icons.error, color: Colors.white),
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 3),
      );
}

