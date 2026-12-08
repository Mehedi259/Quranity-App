import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/core/services/storage_service.dart';
import 'package:quranity/core/SubscriptionService/SubscriptionService.dart';
import 'package:quranity/core/services/auth_service/auth_service.dart';
import '../../../../core/config/revenuecat_config.dart';
import 'package:quranity/core/services/api_service.dart';
import 'package:quranity/core/network/api_constants.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// Models
// ═══════════════════════════════════════════════════════════════════════════════

class SubscriptionPlan {
  final int id;
  final String code;
  final String name;
  final String price;
  final int? durationDays;
  final bool isUnlimitedShorts;
  final bool isUnlimitedSeriesVideo;
  final bool isUnlimitedAiChatbot;
  final int? shortsDailyLimit;
  final int? seriesTrailersDailyLimit;
  final int? aiChatbotDailyLimit;
  final String description;
  final bool isActive;

  const SubscriptionPlan({
    required this.id,
    required this.code,
    required this.name,
    required this.price,
    this.durationDays,
    required this.isUnlimitedShorts,
    required this.isUnlimitedSeriesVideo,
    required this.isUnlimitedAiChatbot,
    this.shortsDailyLimit,
    this.seriesTrailersDailyLimit,
    this.aiChatbotDailyLimit,
    required this.description,
    required this.isActive,
  });

  bool get isFree => code == 'free';

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    return SubscriptionPlan(
      id: json['id'] as int? ?? 0,
      code: json['code'] as String? ?? 'free',
      name: json['name'] as String? ?? 'Free',
      price: json['price']?.toString() ?? '0.00',
      durationDays: json['duration_days'] as int?,
      isUnlimitedShorts: json['is_unlimited_shorts'] == true,
      isUnlimitedSeriesVideo: json['is_unlimited_series_video'] == true,
      isUnlimitedAiChatbot: json['is_unlimited_ai_chatbot'] == true,
      shortsDailyLimit: json['shorts_daily_limit'] as int?,
      seriesTrailersDailyLimit: json['series_trailers_daily_limit'] as int?,
      aiChatbotDailyLimit: json['ai_chatbot_daily_limit'] as int?,
      description: json['description'] as String? ?? '',
      isActive: json['is_active'] == true,
    );
  }
}

class UserSubscription {
  final int id;
  final SubscriptionPlan plan;
  final String status;
  final DateTime startsAt;
  final DateTime expiresAt;
  final DateTime? cancelledAt;

  const UserSubscription({
    required this.id,
    required this.plan,
    required this.status,
    required this.startsAt,
    required this.expiresAt,
    this.cancelledAt,
  });

  bool get isActive => status == 'active';

  factory UserSubscription.fromJson(Map<String, dynamic> json, SubscriptionPlan plan) {
    return UserSubscription(
      id: json['id'] as int? ?? 0,
      plan: plan,
      status: json['status'] as String? ?? 'active',
      startsAt: DateTime.tryParse(json['starts_at']?.toString() ?? '') ?? DateTime.now(),
      expiresAt: DateTime.tryParse(json['expires_at']?.toString() ?? '') ?? DateTime.now().add(const Duration(days: 30)),
      cancelledAt: json['cancelled_at'] != null ? DateTime.tryParse(json['cancelled_at'].toString()) : null,
    );
  }
}

class FeatureUsage {
  final String feature;
  final String usedOn;
  final int usedCount;

  const FeatureUsage({
    required this.feature,
    required this.usedOn,
    required this.usedCount,
  });

  factory FeatureUsage.fromJson(Map<String, dynamic> json) {
    return FeatureUsage(
      feature: json['feature'] as String,
      usedOn: json['used_on'] as String,
      usedCount: json['used_count'] as int,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// PlanType enum
// ═══════════════════════════════════════════════════════════════════════════════

enum PlanType { basic, weekly, monthly, yearly }

extension PlanTypeX on PlanType {
  String get apiCode {
    switch (this) {
      case PlanType.basic:   return 'free';
      case PlanType.weekly:  return 'weekly';
      case PlanType.monthly: return 'monthly';
      case PlanType.yearly:  return 'yearly';
    }
  }

  static PlanType fromCode(String code) {
    switch (code) {
      case 'weekly':  return PlanType.weekly;
      case 'monthly': return PlanType.monthly;
      case 'yearly':  return PlanType.yearly;
      default:        return PlanType.basic;
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// SubscriptionController
// ═══════════════════════════════════════════════════════════════════════════════

class SubscriptionController extends GetxController with WidgetsBindingObserver {
  // Service injected via Get — configured before this controller is put.
  late final SubscriptionService _service;

  // ── Observable State ───────────────────────────────────────────────────────
  final isLoading = false.obs;
  bool _hasNotifiedBackendCancel = false;
  bool _isConfigured = false;
  final hasActiveSubscription = false.obs;
  final currentPlan = PlanType.basic.obs;
  final Rxn<UserSubscription> activeSubscription = Rxn<UserSubscription>();
  final plans = <SubscriptionPlan>[].obs;
  final offeringsList = Rxn<Offerings>();

  // ── Computed ───────────────────────────────────────────────────────────────

  bool get hasUnlimitedShorts {
    if (activeSubscription.value != null) {
      return activeSubscription.value!.plan.isUnlimitedShorts;
    }
    final free = plans.firstWhereOrNull((p) => p.isFree);
    return free?.isUnlimitedShorts ?? false;
  }

  int get shortsDailyLimit {
    if (activeSubscription.value != null) {
      return activeSubscription.value!.plan.shortsDailyLimit ?? 9999;
    }
    final free = plans.firstWhereOrNull((p) => p.isFree);
    return free?.shortsDailyLimit ?? 3;
  }

  int get aiChatbotDailyLimit {
    if (activeSubscription.value != null) {
      return activeSubscription.value!.plan.aiChatbotDailyLimit ?? 9999;
    }
    final free = plans.firstWhereOrNull((p) => p.isFree);
    return free?.aiChatbotDailyLimit ?? 3;
  }

  bool get hasUnlimitedAiChatbot {
    if (activeSubscription.value != null) {
      return activeSubscription.value!.plan.isUnlimitedAiChatbot;
    }
    final free = plans.firstWhereOrNull((p) => p.isFree);
    return free?.isUnlimitedAiChatbot ?? false;
  }

  bool get hasUnlimitedSeriesVideo {
    if (activeSubscription.value != null) {
      return activeSubscription.value!.plan.isUnlimitedSeriesVideo;
    }
    final free = plans.firstWhereOrNull((p) => p.isFree);
    return free?.isUnlimitedSeriesVideo ?? false;
  }

  int get seriesTrailersDailyLimit {
    if (activeSubscription.value != null) {
      return activeSubscription.value!.plan.seriesTrailersDailyLimit ?? 9999;
    }
    final free = plans.firstWhereOrNull((p) => p.isFree);
    return free?.seriesTrailersDailyLimit ?? 3;
  }

  String get _todayString {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _service = Get.find<SubscriptionService>();
    _initRevenueCat();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isConfigured) {
      debugPrint('🔄 [SubscriptionController] App resumed — forcing subscription status refresh');
      fetchSubscriptionStatus(forceRefresh: true);
    }
  }
Future<void> _initRevenueCat() async {
  try {
    if (!RevenueCatConfig.isConfigured) {
      debugPrint('⚠️ [SubscriptionController] Skipping RC calls — not configured');
      return;
    }

    String? userId;
    if (Get.isRegistered<AuthService>()) {
      final user = Get.find<AuthService>().currentUser.value;
      if (user != null && user.id.isNotEmpty) {
        userId = user.id;
      }
    }
    if (userId == null &&
        Get.isRegistered<StorageService>() &&
        Get.find<StorageService>().isLoggedIn) {
      userId = await Get.find<StorageService>().getUserId();
    }

    debugPrint('📋 [SubscriptionController] Configuring RevenueCat with userId: $userId');
    await _service.configure(userId: userId);
    _isConfigured = true;

    await fetchSubscriptionStatus();
    await fetchPlans();
    _service.addCustomerInfoListener(_updateSubscriptionFromCustomerInfo);
  } catch (e) {
    debugPrint('❌ [SubscriptionController] Init error: $e');
  }
}
  // ── Identity sync ──────────────────────────────────────────────────────────

  Future<void> onUserLogin(String userId) async {
    try {
      // Guard: RevenueCat rejects empty / blank app user IDs with error code 14.
      var effectiveId = userId.trim();
      if (effectiveId.isEmpty) {
        // Fallback: try to get the user ID from StorageService
        if (Get.isRegistered<StorageService>()) {
          effectiveId = (await Get.find<StorageService>().getUserId())?.trim() ?? '';
        }
      }
      if (effectiveId.isEmpty) {
        debugPrint('⚠️ [SubscriptionController] onUserLogin skipped — no valid user ID');
        return;
      }

      final result = await _service.logIn(effectiveId);
      _updateSubscriptionFromCustomerInfo(result.customerInfo);
      
      // Auto-sync backend if they already have an active subscription
      if (hasActiveSubscription.value && Get.isRegistered<ApiService>()) {
        try {
          await Get.find<ApiService>().post(
            ApiConstants.subscriptionSubscribe,
            body: {'plan_code': currentPlan.value.apiCode},
          );
          if (Get.isRegistered<AuthService>()) {
            Get.find<AuthService>().getProfileSilently();
          }
          debugPrint('✅ [SubscriptionController] Backend synced on login.');
        } catch (e) {
          debugPrint('⚠️ [SubscriptionController] Backend sync failed on login: $e');
        }
      }

      await fetchPlans();
    } catch (e) {
      debugPrint('❌ [SubscriptionController] onUserLogin error: $e');
    }
  }

  Future<void> onUserLogout() async {
    try {
      final info = await _service.logOut();
      _updateSubscriptionFromCustomerInfo(info);
      clearState();
    } catch (e) {
      debugPrint('❌ [SubscriptionController] onUserLogout error: $e');
    }
  }

  // ── Subscription Status ────────────────────────────────────────────────────

  Future<void> fetchSubscriptionStatus({bool forceRefresh = false}) async {
    if (!_isConfigured) {
      debugPrint('⚠️ [SubscriptionController] fetchSubscriptionStatus skipped — SDK not configured yet');
      return;
    }
    try {
      if (forceRefresh) {
        debugPrint('🔄 [SubscriptionController] Invalidating customer info cache to force refresh...');
        await _service.invalidateCustomerInfoCache();
      }
      
      CustomerInfo? rcInfo;
      Map<String, dynamic>? backendData;

      try {
        rcInfo = await _service.getCustomerInfo();
      } catch (e) {
        debugPrint('❌ [SubscriptionController] RevenueCat fetch error: $e');
      }

      try {
        final response = await _service.getMySubscription();
        if (response != null && response is Map<String, dynamic>) {
          backendData = response.containsKey('data') ? response['data'] : response;
        }
      } catch (e) {
        debugPrint('⚠️ [SubscriptionController] Backend API fetch error: $e');
      }

      _processSubscription(rcInfo, backendData);
    } catch (e) {
      debugPrint('❌ [SubscriptionController] fetchSubscriptionStatus error: $e');
    }
  }

  void _processSubscription(CustomerInfo? rcInfo, Map<String, dynamic>? backendData) {
    bool rcHasActive = false;
    String productIdentifier = '';
    String latestPurchaseDate = '';
    String? expirationDate;

    if (rcInfo != null) {
      debugPrint('📋 [SubscriptionController] customerInfo.entitlements.active keys: ${rcInfo.entitlements.active.keys.toList()}');
      debugPrint('📋 [SubscriptionController] customerInfo.entitlements.all keys: ${rcInfo.entitlements.all.keys.toList()}');
      debugPrint('📋 [SubscriptionController] customerInfo.activeSubscriptions: ${rcInfo.activeSubscriptions}');

      var entitlement = rcInfo.entitlements.active[RevenueCatConfig.entitlementId];
      rcHasActive = entitlement != null;
      productIdentifier = entitlement?.productIdentifier ?? '';
      latestPurchaseDate = entitlement?.latestPurchaseDate ?? '';
      expirationDate = entitlement?.expirationDate;

      if (!rcHasActive) {
        if (rcInfo.entitlements.active.isNotEmpty) {
          final fallbackId = rcInfo.entitlements.active.keys.first;
          final fallbackEntitlement = rcInfo.entitlements.active[fallbackId]!;
          rcHasActive = true;
          productIdentifier = fallbackEntitlement.productIdentifier;
          latestPurchaseDate = fallbackEntitlement.latestPurchaseDate;
          expirationDate = fallbackEntitlement.expirationDate;
          debugPrint(
            '⚠️ [SubscriptionController] Target entitlement "${RevenueCatConfig.entitlementId}" not active, '
            'but found active fallback entitlement "$fallbackId". Using fallback to unlock features.',
          );
        } else if (rcInfo.activeSubscriptions.isNotEmpty) {
          rcHasActive = true;
          productIdentifier = rcInfo.activeSubscriptions.first;
          latestPurchaseDate = DateTime.now().toIso8601String();
          expirationDate = DateTime.now().add(const Duration(days: 30)).toIso8601String();
          debugPrint(
            '⚠️ [SubscriptionController] No active entitlements found, but found active subscription product identifier: "$productIdentifier". '
            'Unlocking features via raw active subscription fallback.',
          );
        }
      }
    }

    // Parse Backend Data
    bool backendHasActive = backendData?['has_active_subscription'] == true;
    SubscriptionPlan? backendPlan;
    UserSubscription? backendSub;

    if (backendData != null) {
      try {
        if (backendHasActive && backendData['subscription'] != null) {
          final subJson = backendData['subscription'] as Map<String, dynamic>;
          backendPlan = SubscriptionPlan.fromJson(subJson['plan'] as Map<String, dynamic>);
          backendSub = UserSubscription.fromJson(subJson, backendPlan);
        } else if (!backendHasActive && backendData['effective_plan'] != null) {
          backendPlan = SubscriptionPlan.fromJson(backendData['effective_plan'] as Map<String, dynamic>);
        }
      } catch (e) {
        debugPrint('⚠️ [SubscriptionController] Failed to parse backend plan: $e');
      }
    }

    bool finalIsActive = rcHasActive || backendHasActive;

    if (finalIsActive) {
      _hasNotifiedBackendCancel = false;

      // Sync backend if RC is active but backend is inactive
      if (rcHasActive && !backendHasActive && Get.isRegistered<ApiService>()) {
        final identifier = productIdentifier.toLowerCase();
        String planCode = 'monthly';
        if (identifier.contains('weekly')) planCode = 'weekly';
        else if (identifier.contains('yearly') || identifier.contains('annual')) planCode = 'yearly';

        Get.find<ApiService>().post(ApiConstants.subscriptionSubscribe, body: {'plan_code': planCode}).then((_) {
          debugPrint('✅ [SubscriptionController] Successfully synced missed RC purchase with backend');
        }).catchError((_) {});
        
        currentPlan.value = PlanTypeX.fromCode(planCode);
        final fallbackPlan = SubscriptionPlan(
          id: 1,
          code: planCode,
          name: planCode[0].toUpperCase() + planCode.substring(1),
          price: '',
          isUnlimitedShorts: true,
          isUnlimitedSeriesVideo: true,
          isUnlimitedAiChatbot: true,
          description: 'Active Premium Subscription',
          isActive: true,
        );
        activeSubscription.value = UserSubscription(
          id: 1,
          plan: fallbackPlan,
          status: 'active',
          startsAt: DateTime.tryParse(latestPurchaseDate) ?? DateTime.now(),
          expiresAt: DateTime.tryParse(expirationDate ?? '') ?? DateTime.now().add(const Duration(days: 30)),
        );
      } else {
        // Backend overrides
        if (backendPlan != null && backendSub != null) {
          currentPlan.value = PlanTypeX.fromCode(backendPlan.code);
          activeSubscription.value = backendSub;
        } else {
          // Fallback if backend plan parse failed but finalIsActive is true (RC active fallback).
          // Derive the plan from the store product instead of assuming monthly.
          final identifier = productIdentifier.toLowerCase();
          String planCode = 'monthly';
          if (identifier.contains('weekly')) {
            planCode = 'weekly';
          } else if (identifier.contains('yearly') || identifier.contains('annual')) {
            planCode = 'yearly';
          }
          currentPlan.value = PlanTypeX.fromCode(planCode);
          final fallbackPlan = SubscriptionPlan(
            id: 1, code: planCode, name: planCode[0].toUpperCase() + planCode.substring(1), price: '',
            isUnlimitedShorts: true, isUnlimitedSeriesVideo: true, 
            isUnlimitedAiChatbot: true, description: 'Active Premium Subscription', 
            isActive: true
          );
          activeSubscription.value = UserSubscription(
            id: 1, plan: fallbackPlan, status: 'active', 
            startsAt: DateTime.tryParse(latestPurchaseDate) ?? DateTime.now(), 
            expiresAt: DateTime.tryParse(expirationDate ?? '') ?? DateTime.now().add(const Duration(days: 30))
          );
        }
      }
    } else {
      activeSubscription.value = null;
      currentPlan.value = PlanType.basic;

      // Update free plan limits from backend
      if (backendPlan != null && backendPlan.isFree) {
        int index = plans.indexWhere((p) => p.isFree);
        if (index != -1) {
          plans[index] = backendPlan;
        } else {
          plans.insert(0, backendPlan);
        }
      }

      if (!_hasNotifiedBackendCancel && Get.isRegistered<ApiService>()) {
        _hasNotifiedBackendCancel = true;
        try {
          Get.find<ApiService>().post(ApiConstants.subscriptionCancel).then((_) {
            debugPrint('✅ [SubscriptionController] Backend notified of cancelled/expired subscription.');
            if (Get.isRegistered<AuthService>()) {
               Get.find<AuthService>().getProfileSilently();
            }
          }).catchError((e) {
            debugPrint('⚠️ [SubscriptionController] Failed to notify backend of cancel: $e');
          });
        } catch (e) {
          debugPrint('⚠️ [SubscriptionController] Failed to notify backend of cancel: $e');
        }
      }
    }

    hasActiveSubscription.value = finalIsActive;

    debugPrint(
      '📋 [Subscription] active=${hasActiveSubscription.value} '
      'plan=${currentPlan.value} '
      'unlimitedShorts=${hasUnlimitedShorts} '
      'aiLimit=${aiChatbotDailyLimit}',
    );
  }

  void _updateSubscriptionFromCustomerInfo(CustomerInfo customerInfo) {
    // When RC listener triggers, fetch from backend as well to sync everything
    fetchSubscriptionStatus();
  }

  void clearState() {
    hasActiveSubscription.value = false;
    currentPlan.value = PlanType.basic;
    activeSubscription.value = null;
  }

  // ── Offerings / Plans ──────────────────────────────────────────────────────

  Future<void> fetchPlans() async {
    if (!_isConfigured) {
      debugPrint('⚠️ [SubscriptionController] fetchPlans skipped — SDK not configured yet');
      return;
    }
    try {
      final offerings = await _service.getOfferings();
      offeringsList.value = offerings;

      if (offerings.current == null) {
        debugPrint('⚠️ [SubscriptionController] No current offering in RevenueCat');
        return;
      }

      final available = <SubscriptionPlan>[
        // Always include the free plan first
        const SubscriptionPlan(
          id: 0,
          code: 'free',
          name: 'Basic',
          price: 'Free',
          isUnlimitedShorts: false,
          isUnlimitedSeriesVideo: false,
          isUnlimitedAiChatbot: false,
          shortsDailyLimit: 3,
          seriesTrailersDailyLimit: 3,
          aiChatbotDailyLimit: 3,
          description: 'Access basic features with daily limits',
          isActive: true,
        ),
      ];

      for (final pkg in offerings.current!.availablePackages) {
        final p = pkg.storeProduct;
        final typeStr =
            pkg.packageType.toString().split('.').last.toLowerCase();
        final planCode =
            (typeStr == 'annual' || typeStr == 'yearly') ? 'yearly' : typeStr;

        available.add(SubscriptionPlan(
          id: available.length,
          code: planCode,
          name: p.title.replaceAll('(Quranity)', '').trim(),
          price: p.priceString,
          isUnlimitedShorts: true,
          isUnlimitedSeriesVideo: true,
          isUnlimitedAiChatbot: true,
          description: p.description,
          isActive: true,
        ));
      }

      plans.assignAll(available);
      debugPrint(
          '📋 [SubscriptionController] Loaded ${plans.length} plans');
    } catch (e) {
      debugPrint('❌ [SubscriptionController] fetchPlans error: $e');
    }
  }

  // ── Usage Tracking ─────────────────────────────────────────────────────────

  Future<int> fetchTodayUsageCount(String feature) async {
    try {
      final response = await _service.getUsage();
      final dynamic dataList = response['data'] ?? response;
      if (dataList is! List) return 0;

      final today = _todayString;
      for (final raw in dataList) {
        if (raw is! Map<String, dynamic>) continue;
        final usage = FeatureUsage.fromJson(raw);
        if (usage.feature == feature && usage.usedOn == today) {
          return usage.usedCount;
        }
      }
      return 0;
    } catch (e) {
      debugPrint('❌ [SubscriptionController] fetchTodayUsageCount error: $e');
      return 0;
    }
  }

  // ── Purchase ───────────────────────────────────────────────────────────────

  Future<void> subscribeTo(PlanType plan) async {
    try {
      isLoading.value = true;

      final offering = offeringsList.value?.current;
      if (offering == null) {
        throw Exception('No active offerings found in RevenueCat');
      }

      // Find matching package
      Package? packageToBuy;
      for (final pkg in offering.availablePackages) {
        final typeStr =
            pkg.packageType.toString().split('.').last.toLowerCase();
        final planCode =
            (typeStr == 'annual' || typeStr == 'yearly') ? 'yearly' : typeStr;
        if (planCode == plan.apiCode) {
          packageToBuy = pkg;
          break;
        }
      }

      if (packageToBuy == null) {
        throw Exception(
            'Product for ${plan.apiCode} not found in RevenueCat offerings. '
            'Make sure products are linked to the entitlement in the dashboard.');
      }

      final customerInfo = await _service.purchase(packageToBuy);
      _updateSubscriptionFromCustomerInfo(customerInfo);
      
      // Notify backend manually to bypass webhook issues
      try {
        if (Get.isRegistered<ApiService>()) {
          await Get.find<ApiService>().post(
            ApiConstants.subscriptionSubscribe,
            body: {'plan_code': plan.apiCode},
          );
          debugPrint('✅ [SubscriptionController] Backend notified of successful purchase.');
          
          // Refresh user profile so local db reflects the new subscription status
          if (Get.isRegistered<AuthService>()) {
             await Get.find<AuthService>().getProfileSilently();
          }
        }
      } catch (apiError) {
        debugPrint('⚠️ [SubscriptionController] Failed to notify backend: $apiError');
      }

      _showSuccessSnackbar('premium_user_message'.tr);
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      debugPrint('❌ [SubscriptionController] subscribeTo error: $code ${e.message}');
      if (code == PurchasesErrorCode.purchaseCancelledError) {
        // User closed the Play / App Store sheet — not an error.
      } else if (code == PurchasesErrorCode.paymentPendingError) {
        // Google Play "slow" payment methods (cash, some carriers): the
        // purchase completes later and arrives via the CustomerInfo listener.
        _showInfoSnackbar('Your payment is pending. Premium will unlock once it is confirmed.');
      } else if (code == PurchasesErrorCode.productAlreadyPurchasedError) {
        await _performRestore();
      } else {
        _showErrorSnackbar('subscription_failed_message'.tr);
      }
    } catch (e) {
      debugPrint('❌ [SubscriptionController] subscribeTo error: $e');
      _showErrorSnackbar('subscription_failed_message'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  // ── Cancel ─────────────────────────────────────────────────────────────────

  void cancelSubscription() {
    if (!hasActiveSubscription.value) {
      _showInfoSnackbar('no_active_subscription'.tr);
      return;
    }
    _showConfirmDialog(
      icon: Icons.cancel_outlined,
      iconColor: Colors.redAccent,
      title: 'Cancel Subscription',
      message: 'You will be redirected to the app store to manage '
          'your subscription.',
      confirmLabel: 'Manage',
      confirmColor: Colors.redAccent,
      confirmTextColor: Colors.white,
      onConfirm: _performCancel,
    );
  }

  Future<void> _performCancel() async {
    try {
      isLoading.value = true;
      final url = Platform.isIOS
          ? 'https://apps.apple.com/account/subscriptions'
          : 'https://play.google.com/store/account/subscriptions';
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('❌ [SubscriptionController] cancel error: $e');
      _showErrorSnackbar('could_not_open_subscription_page'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  // ── Restore ────────────────────────────────────────────────────────────────

  void restorePurchases() {
    _showConfirmDialog(
      icon: Icons.restore_rounded,
      iconColor: AppColors.primaryGold,
      title: 'Restore Purchases',
      message: 'Restore your previous subscription from the App Store?',
      confirmLabel: 'Restore',
      confirmColor: AppColors.primaryGold,
      confirmTextColor: Colors.black,
      onConfirm: _performRestore,
    );
  }

  Future<void> _performRestore() async {
    try {
      isLoading.value = true;
      await _service.invalidateCustomerInfoCache();
      final info = await _service.restorePurchases();
      _updateSubscriptionFromCustomerInfo(info);
      
      // Auto-sync backend after restore
      if (hasActiveSubscription.value && Get.isRegistered<ApiService>()) {
        try {
          await Get.find<ApiService>().post(
            ApiConstants.subscriptionSubscribe,
            body: {'plan_code': currentPlan.value.apiCode},
          );
          if (Get.isRegistered<AuthService>()) {
            Get.find<AuthService>().getProfileSilently();
          }
          debugPrint('✅ [SubscriptionController] Backend synced on restore.');
        } catch (e) {
          debugPrint('⚠️ [SubscriptionController] Backend sync failed on restore: $e');
        }
      }

      _showSuccessSnackbar('purchases_restored_success'.tr);
    } catch (e) {
      debugPrint('❌ [SubscriptionController] restore error: $e');
      _showErrorSnackbar('restore_failed'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  // ── Dialogs & Snackbars ────────────────────────────────────────────────────

  void _showConfirmDialog({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String message,
    required String confirmLabel,
    required Color confirmColor,
    required Color confirmTextColor,
    required VoidCallback onConfirm,
  }) {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1A),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.primaryGold.withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 28),
              ),
              const SizedBox(height: 16),
              Text(title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    fontFamily: 'SF Pro',
                  )),
              const SizedBox(height: 10),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFFA0A0A0),
                    height: 1.5,
                    fontFamily: 'SF Pro',
                  )),
              const SizedBox(height: 24),
              Row(children: [
                Expanded(
                  child: _dialogButton(
                    label: 'Cancel',
                    bg: const Color(0xFF2A2A2A),
                    textColor: Colors.white,
                    onTap: Get.back,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _dialogButton(
                    label: confirmLabel,
                    bg: confirmColor,
                    textColor: confirmTextColor,
                    onTap: () {
                      Get.back();
                      onConfirm();
                    },
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dialogButton({
    required String label,
    required Color bg,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 46,
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        alignment: Alignment.center,
        child: Text(label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: textColor,
              fontFamily: 'SF Pro',
            )),
      ),
    );
  }

  void _showSuccessSnackbar(String message) => Get.snackbar(
        'upgrade_success'.tr, message,
        backgroundColor: AppColors.primaryGold.withValues(alpha: 0.9),
        colorText: Colors.black,
        icon: const Icon(Icons.check_circle, color: Colors.black),
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 3),
      );

  void _showErrorSnackbar(String message) => Get.snackbar(
        'error'.tr, message,
        backgroundColor: const Color(0xFF3A1A1A),
        colorText: Colors.white,
        icon: const Icon(Icons.error_outline, color: Colors.white),
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 3),
      );

  void _showInfoSnackbar(String message) => Get.snackbar(
        'info'.tr, message,
        backgroundColor: const Color(0xFF2C1E00),
        colorText: AppColors.primaryGold,
        icon: const Icon(Icons.info_outline, color: AppColors.primaryGold),
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 2),
      );
}