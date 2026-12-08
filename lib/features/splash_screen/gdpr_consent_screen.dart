import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:quranity/app/routes/app_routes.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/core/services/consent_service.dart';

class GdprConsentScreen extends StatelessWidget {
  const GdprConsentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 48),

              // Icon
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryGold.withValues(alpha: 0.12),
                  border: Border.all(
                    color: AppColors.primaryGold.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  color: AppColors.primaryGold,
                  size: 38,
                ),
              ),

              const SizedBox(height: 28),

              // Title
              Text(
                'gdpr_title'.tr,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'SF Pro Display',
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.4,
                  height: 1.3,
                ),
              ),

              const SizedBox(height: 12),

              // Subtitle
              Text(
                'gdpr_subtitle'.tr,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'SF Pro',
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withValues(alpha: 0.55),
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 32),

              // Policy card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF141414),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    _PolicyRow(
                      icon: Icons.lock_outline,
                      text: 'gdpr_point_1'.tr,
                    ),
                    const SizedBox(height: 16),
                    _PolicyRow(
                      icon: Icons.analytics_outlined,
                      text: 'gdpr_point_2'.tr,
                    ),
                    const SizedBox(height: 16),
                    _PolicyRow(
                      icon: Icons.delete_outline,
                      text: 'gdpr_point_3'.tr,
                    ),
                    const SizedBox(height: 16),
                    _PolicyRow(
                      icon: Icons.share_outlined,
                      text: 'gdpr_point_4'.tr,
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // Policy note
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: TextStyle(
                    fontFamily: 'SF Pro',
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.4),
                    height: 1.5,
                  ),
                  children: [
                    TextSpan(text: 'gdpr_note_prefix'.tr),
                    TextSpan(
                      text: 'gdpr_note_link'.tr,
                      style: const TextStyle(
                        color: AppColors.primaryGold,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.primaryGold,
                      ),
                      recognizer: TapGestureRecognizer()
                        ..onTap = () async {
                          final uri = Uri.parse('https://quranity.app/en/privacy');
                          if (await canLaunchUrl(uri)) launchUrl(uri, mode: LaunchMode.externalApplication);
                        },
                    ),
                    TextSpan(text: 'gdpr_note_suffix'.tr),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Accept button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _onAccept,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGold,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'gdpr_accept'.tr,
                    style: const TextStyle(
                      fontFamily: 'SF Pro Display',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Decline button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton(
                  onPressed: _onDecline,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white.withValues(alpha: 0.45),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: Text(
                    'gdpr_decline'.tr,
                    style: const TextStyle(
                      fontFamily: 'SF Pro',
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onAccept() async {
    await Get.find<ConsentService>().setGdprAccepted();
    Get.offAllNamed(AppRoutes.attPermission);
  }

  void _onDecline() {
    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'gdpr_decline_title'.tr,
          style: const TextStyle(
            color: Colors.white,
            fontFamily: 'SF Pro Display',
            fontWeight: FontWeight.w700,
            fontSize: 17,
          ),
        ),
        content: Text(
          'gdpr_decline_body'.tr,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.65),
            fontFamily: 'SF Pro',
            fontSize: 14,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'gdpr_decline_cancel'.tr,
              style: const TextStyle(color: AppColors.primaryGold),
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicyRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _PolicyRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.primaryGold.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppColors.primaryGold, size: 16),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'SF Pro',
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.75),
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}
