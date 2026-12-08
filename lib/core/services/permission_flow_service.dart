import 'dart:io';
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/region_detector.dart';
import 'consent_service.dart';
import 'notification_service.dart';

class PermissionFlowService extends GetxService {
  // ═══════════════════════════════════════════════════════════════════════════
  // FEATURE FLAGS — flip to `true` to re-enable.
  // Disabled for the free-tier release: the app does not collect tracking-
  // grade data right now and showing these prompts is unnecessary friction.
  //
  // When re-enabling:
  //   • _gdprEnabled = true  → restores the GDPR consent dialog for EU/UK/EEA
  //   • _attEnabled  = true  → restores the iOS App Tracking Transparency
  //                            prompt that asks "Allow … to track …?"
  // No other code changes required.
  // ═══════════════════════════════════════════════════════════════════════════
  static const bool _gdprEnabled = false;
  static const bool _attEnabled  = false;

  static const _kFlowDone   = 'pf_flow_done';
  static const _kSkipCount  = 'pf_skip_count';
  static const _maxSkips    = 2;
  static const _stepGap     = Duration(milliseconds: 1800);
  // 10s gap after the other permission prompts (notifications, location, etc.)
  // before ATT appears — gives the user a moment to settle before the next
  // system dialog interrupts them.
  static const _attGap      = Duration(seconds: 10);

  bool _isRunning = false;

  /// Sequential permission flow — call after Home loads every launch.
  /// GDPR + Notifications run once; ATT runs every launch until determined.
  Future<void> runPermissionFlow() async {
    if (_isRunning) return;
    _isRunning = true;

    try {
      final prefs = await SharedPreferences.getInstance();

      // ── GDPR + Notifications — runs once ──────────────────────────────────
      if (prefs.getBool(_kFlowDone) != true) {
        final skips = prefs.getInt(_kSkipCount) ?? 0;
        if (skips >= _maxSkips) {
          await prefs.setBool(_kFlowDone, true);
          // fall through to ATT check below
        } else {
          if (_gdprEnabled && await RegionDetector.isEuOrUk) {
            final accepted = await _showGdprDialog();
            if (!accepted) {
              await prefs.setInt(_kSkipCount, skips + 1);
              return; // retry next launch; skip ATT until GDPR accepted
            }
          }
          await Future.delayed(_stepGap);
          await _requestNotifications();
          await prefs.setBool(_kFlowDone, true);
          // fall through to ATT
        }
      }

      // ── ATT (iOS only) — runs every launch until status is determined ──────
      // Pre-check status so we don't delay unnecessarily on subsequent launches
      if (_attEnabled && Platform.isIOS) {
        try {
          final preStatus = await AppTrackingTransparency.trackingAuthorizationStatus
              .timeout(const Duration(seconds: 5),
                  onTimeout: () => TrackingStatus.notSupported);
          if (preStatus == TrackingStatus.notDetermined) {
            await Future.delayed(_attGap);
            await _requestAtt();
          }
        } catch (e) {
          debugPrint('⚠️ [PermFlow] ATT pre-check: $e');
        }
      }
    } catch (e, st) {
      debugPrint('❌ [PermFlow] $e\n$st');
    } finally {
      _isRunning = false;
    }
  }

  // ── GDPR dialog ───────────────────────────────────────────────────────────
  Future<bool> _showGdprDialog() async {
    try {
      if (await Get.find<ConsentService>().hasAcceptedGdpr()) return true;

      final result = await Get.dialog<bool>(
        const _GdprDialog(),
        barrierDismissible: false,
      );
      return result == true;
    } catch (e) {
      debugPrint('⚠️ [PermFlow] GDPR: $e');
      return true; // dialog error — don't block user
    }
  }

  // ── Notifications ─────────────────────────────────────────────────────────
  Future<void> _requestNotifications() async {
    try {
      if (Firebase.apps.isEmpty) return;
      final settings = await FirebaseMessaging.instance
          .requestPermission(
            alert: true,
            badge: true,
            sound: true,
            announcement: false,
            carPlay: false,
            criticalAlert: false,
            provisional: false,
          )
          .timeout(const Duration(seconds: 30));

      if (settings.authorizationStatus == AuthorizationStatus.denied) return;

      // Android 12+: request exact alarm permission + battery optimization dialog.
      // Must come AFTER FCM permission so the user has already accepted notifications.
      if (Platform.isAndroid) {
        await Future.delayed(const Duration(milliseconds: 800));
        try {
          await Get.find<NotificationService>().requestAndroidSpecificPermissions();
        } catch (e) {
          debugPrint('⚠️ [PermFlow] Android-specific permissions: $e');
        }
      }
    } catch (e) {
      debugPrint('⚠️ [PermFlow] Notifications: $e');
    }
  }

  // ── ATT (iOS only) ────────────────────────────────────────────────────────
  Future<void> _requestAtt() async {
    if (!Platform.isIOS) return;
    try {
      final status = await AppTrackingTransparency.trackingAuthorizationStatus
          .timeout(const Duration(seconds: 5),
              onTimeout: () => TrackingStatus.notSupported);
      if (status != TrackingStatus.notDetermined) return;
      await Future.delayed(const Duration(milliseconds: 600));
      await AppTrackingTransparency.requestTrackingAuthorization()
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      debugPrint('⚠️ [PermFlow] ATT: $e');
    }
  }
}

// ── GDPR consent dialog (EU/UK only) ─────────────────────────────────────────
class _GdprDialog extends StatelessWidget {
  const _GdprDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF141414),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFD4AF37).withValues(alpha: 0.12),
                  border: Border.all(
                    color: const Color(0xFFD4AF37).withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                child: const Icon(Icons.shield_outlined,
                    color: Color(0xFFD4AF37), size: 28),
              ),
              const SizedBox(height: 16),
              Text(
                'gdpr_title'.tr,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'SF Pro Display',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'gdpr_subtitle'.tr,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'SF Pro',
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.55),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              _bullet(Icons.lock_outline,       'gdpr_point_1'.tr),
              const SizedBox(height: 10),
              _bullet(Icons.analytics_outlined,  'gdpr_point_2'.tr),
              const SizedBox(height: 10),
              _bullet(Icons.delete_outline,      'gdpr_point_3'.tr),
              const SizedBox(height: 10),
              _bullet(Icons.share_outlined,      'gdpr_point_4'.tr),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () async {
                    try {
                      await Get.find<ConsentService>().setGdprAccepted();
                    } catch (_) {}
                    Get.back(result: true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD4AF37),
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25)),
                    elevation: 0,
                  ),
                  child: Text('gdpr_accept'.tr,
                      style: const TextStyle(
                          fontFamily: 'SF Pro Display',
                          fontSize: 15,
                          fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 42,
                child: TextButton(
                  onPressed: () => Get.back(result: false),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white.withValues(alpha: 0.4),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25)),
                  ),
                  child: Text('gdpr_decline'.tr,
                      style: const TextStyle(
                          fontFamily: 'SF Pro',
                          fontSize: 13,
                          fontWeight: FontWeight.w500)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bullet(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFFD4AF37), size: 16),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'SF Pro',
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.7),
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}
