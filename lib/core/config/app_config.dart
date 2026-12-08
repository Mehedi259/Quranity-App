class AppConfig {
  AppConfig._();

  /// Set to `true` when subscription/IAP features are ready to launch.
  /// When `false`:
  ///   - All users are treated as premium (no paywalls, no popups)
  ///   - Subscription screen entry is hidden from account settings
  ///   - Daily limits in Shorts and Stories are disabled
  ///   - Chat message limit is removed
  static const bool kSubscriptionEnabled = true;
}
