import 'dart:io';
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quranity/app/routes/app_routes.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/core/services/consent_service.dart';

class AttPermissionScreen extends StatefulWidget {
  const AttPermissionScreen({super.key});

  @override
  State<AttPermissionScreen> createState() => _AttPermissionScreenState();
}

class _AttPermissionScreenState extends State<AttPermissionScreen> {
  bool _requesting = false;

  // ── Guard: skip the entire screen if ATT already handled ─────────────────
  @override
  void initState() {
    super.initState();
    _checkIfAlreadyHandled();
  }

  Future<void> _checkIfAlreadyHandled() async {
    if (!Platform.isIOS) {
      _proceed();
      return;
    }
    try {
      final status = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (status != TrackingStatus.notDetermined) {
        // iOS already has an answer — skip our screen immediately.
        _proceed();
      }
    } catch (_) {
      _proceed();
    }
  }

  // ── Allow ─────────────────────────────────────────────────────────────────
  Future<void> _onAllow() async {
    if (_requesting) return;
    setState(() => _requesting = true);

    try {
      if (Platform.isIOS) {
        // Brief delay ensures our UI is fully visible before the system dialog
        // appears — required by Apple for the pre-prompt pattern.
        await Future.delayed(const Duration(milliseconds: 300));

        final status =
            await AppTrackingTransparency.requestTrackingAuthorization();
        debugPrint('🔍 [ATT] User response: $status');
      }
    } catch (e) {
      debugPrint('⚠️ [ATT] requestTrackingAuthorization error: $e');
    } finally {
      await Get.find<ConsentService>().markAttShown();
      _proceed();
    }
  }

  // ── Not Now ───────────────────────────────────────────────────────────────
  Future<void> _onSkip() async {
    await Get.find<ConsentService>().markAttSkipped();
    _proceed();
  }

  void _proceed() => Get.offAllNamed(AppRoutes.registrationScreen);

  // ── UI ────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 56),

              // Icon
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryGold.withValues(alpha: 0.1),
                  border: Border.all(
                    color: AppColors.primaryGold.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.track_changes_outlined,
                  color: AppColors.primaryGold,
                  size: 46,
                ),
              ),

              const SizedBox(height: 32),

              // Title
              Text(
                'att_title'.tr,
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

              const SizedBox(height: 14),

              // Body
              Text(
                'att_body'.tr,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'SF Pro',
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withValues(alpha: 0.6),
                  height: 1.6,
                ),
              ),

              const SizedBox(height: 36),

              _BenefitRow(
                icon: Icons.auto_awesome_outlined,
                text: 'att_benefit_1'.tr,
              ),
              const SizedBox(height: 16),
              _BenefitRow(
                icon: Icons.bar_chart_outlined,
                text: 'att_benefit_2'.tr,
              ),
              const SizedBox(height: 16),
              _BenefitRow(
                icon: Icons.security_outlined,
                text: 'att_benefit_3'.tr,
              ),

              const Spacer(),

              // System dialog note
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.white.withValues(alpha: 0.35),
                      size: 16,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'att_system_note'.tr,
                        style: TextStyle(
                          fontFamily: 'SF Pro',
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.4),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Allow button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _requesting ? null : _onAllow,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGold,
                    foregroundColor: Colors.black,
                    disabledBackgroundColor:
                        AppColors.primaryGold.withValues(alpha: 0.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                    elevation: 0,
                  ),
                  child: _requesting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : Text(
                          'att_allow'.tr,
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

              // Not Now button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton(
                  onPressed: _requesting ? null : _onSkip,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white.withValues(alpha: 0.4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: Text(
                    'att_skip'.tr,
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
}

class _BenefitRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _BenefitRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primaryGold, size: 20),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'SF Pro',
              fontSize: 14,
              color: Colors.white.withValues(alpha: 0.75),
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}
