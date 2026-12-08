import 'dart:io';
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConsentService {
  static const _gdprKey        = 'gdpr_accepted';
  static const _attSkippedKey  = 'att_skipped'; // user tapped "Not Now" N times

  // ── GDPR ──────────────────────────────────────────────────────────────────
  Future<bool> hasAcceptedGdpr() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_gdprKey) ?? false;
  }

  Future<void> setGdprAccepted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_gdprKey, true);
  }

  // ── ATT ───────────────────────────────────────────────────────────────────

  /// Returns true when the ATT screen should be skipped:
  ///   • Non-iOS platform (Android, web, etc.)
  ///   • iOS system already has a definitive answer (authorized / denied /
  ///     restricted) — no point showing the prompt again.
  ///   • User tapped "Not Now" twice — we stop pestering them; they can
  ///     enable tracking later in iOS Settings.
  Future<bool> hasHandledAtt() async {
    if (!Platform.isIOS) return true;

    try {
      final status = await AppTrackingTransparency.trackingAuthorizationStatus;

      // System already has a definitive answer — skip our pre-prompt.
      if (status != TrackingStatus.notDetermined) return true;

      // Status is notDetermined — check how many times user tapped "Not Now".
      final prefs = await SharedPreferences.getInstance();
      final skips = prefs.getInt(_attSkippedKey) ?? 0;
      return skips >= 2; // stop showing after 2 skips
    } catch (_) {
      return true; // package error — don't block user
    }
  }

  /// Call after user taps "Allow" and the system dialog is shown.
  /// No prefs write needed — iOS system status is the source of truth.
  Future<void> markAttShown() async {}

  /// Call when user taps "Not Now" on our custom pre-prompt screen.
  /// Increments the skip counter so we don't pester indefinitely.
  Future<void> markAttSkipped() async {
    final prefs = await SharedPreferences.getInstance();
    final skips = prefs.getInt(_attSkippedKey) ?? 0;
    await prefs.setInt(_attSkippedKey, skips + 1);
  }

  /// Current iOS tracking status — callers can use this for analytics gating.
  Future<TrackingStatus> attStatus() async {
    if (!Platform.isIOS) return TrackingStatus.notSupported;
    try {
      return await AppTrackingTransparency.trackingAuthorizationStatus;
    } catch (_) {
      return TrackingStatus.notSupported;
    }
  }
}
