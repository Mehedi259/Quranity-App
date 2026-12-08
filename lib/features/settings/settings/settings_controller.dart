import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/core/localization/language_controller.dart';
import 'package:quranity/core/services/notification_service.dart';

class SettingsController extends GetxController {
  // Observable Settings
  final selectedLanguage = ''.obs;
  final selectedTheme = ''.obs;
  final selectedVideoQuality = ''.obs;
  final notificationsEnabled = true.obs;

  @override
  void onInit() {
    super.onInit();
    _loadSettings();
  }

  /// Load saved settings
  void _loadSettings() {
    final languageController = Get.find<LanguageController>();
    selectedLanguage.value = languageController.getCurrentLanguageName();
    selectedTheme.value = 'dark';
    selectedVideoQuality.value = 'coming_soon_value';
    
    // Check global notification state
    if (Get.isRegistered<NotificationService>()) {
      notificationsEnabled.value = Get.find<NotificationService>().isNotificationsEnabled.value;
    }

    print('📱 Settings loaded');
  }

  /// Get notification status text
  String get notificationStatus =>
      notificationsEnabled.value ? 'on'.tr : 'off'.tr;

  /// ============================================================================
  /// LANGUAGE SETTING
  /// ============================================================================
  void openLanguageSettings() {
    final languageController = Get.find<LanguageController>();
    _showLanguageDialog(languageController);
  }

  void _showLanguageDialog(LanguageController languageController) {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF2A2A2A),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Title
              Text(
                'select_language_title'.tr,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  fontFamily: 'SF Pro',
                ),
              ),

              const SizedBox(height: 20),

              // Options
              ...languageController.languages.keys.map((langName) =>
                _buildOptionItem(
                  option: langName.toLowerCase().tr,
                  isSelected: languageController.getCurrentLanguageName() == langName,
                  onTap: () {
                    Get.back();
                    languageController.changeLanguage(langName);
                    selectedLanguage.value = langName;
                  },
                ),
              ),

              const SizedBox(height: 12),

              // Cancel Button
              TextButton(
                onPressed: () => Get.back(),
                child: Text(
                  'cancel'.tr,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryGold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// ============================================================================
  /// THEME SETTING
  /// ============================================================================
  void openThemeSettings() {
    _showOptionsDialog(
      title: 'select_theme_title'.tr,
      options: ['dark'],
      currentValue: selectedTheme.value,
      onSelect: (value) {
        selectedTheme.value = value;
        _saveSettings();
      },
    );
  }

  /// ============================================================================
  /// VIDEO QUALITY SETTING (Coming Soon - Non-functional)
  /// ============================================================================
  void openVideoQualitySettings() {
    // Coming soon - do nothing
    print('📹 Video Quality: Coming soon');
  }

  /// ============================================================================
  /// NOTIFICATIONS SETTING
  /// ============================================================================
  void toggleNotifications() {
    notificationsEnabled.value = !notificationsEnabled.value;
    _saveSettings();
  }

  void openNotificationsSettings() {
    // Navigate to notifications screen
  }

  /// ============================================================================
  /// OPTIONS DIALOG
  /// ============================================================================
  void _showOptionsDialog({
    required String title,
    required List<String> options,
    required String currentValue,
    required Function(String) onSelect,
  }) {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF2A2A2A),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Title
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  fontFamily: 'SF Pro',
                ),
              ),

              const SizedBox(height: 20),

              // Options
              ...options.map((option) => _buildOptionItem(
                option: option.tr,
                isSelected: option == currentValue,
                onTap: () {
                  Get.back();
                  onSelect(option);
                },
              )),

              const SizedBox(height: 12),

              // Cancel Button
              TextButton(
                onPressed: () => Get.back(),
                child: Text(
                  'cancel'.tr,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryGold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Option Item Widget
  Widget _buildOptionItem({
    required String option,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryGold.withAlpha((0.2 * 255).toInt())
              : Colors.white.withAlpha((0.05 * 255).toInt()),
          borderRadius: BorderRadius.circular(12),
          border: isSelected
              ? Border.all(color: AppColors.primaryGold, width: 1.5)
              : null,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                option,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected ? AppColors.primaryGold : Colors.white,
                  fontFamily: 'SF Pro',
                ),
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle,
                color: AppColors.primaryGold,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }

  /// ============================================================================
  /// SAVE SETTINGS
  /// ============================================================================
  void _saveSettings() {
    // TODO: Save to SharedPreferences or local storage
    // await prefs.setString('language', selectedLanguage.value);
    // await prefs.setString('theme', selectedTheme.value);
    // await prefs.setString('videoQuality', selectedVideoQuality.value);
    // await prefs.setBool('notifications', notificationsEnabled.value);

    print('💾 Settings saved');
  }
}
