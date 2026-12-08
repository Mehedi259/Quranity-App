import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:quranity/core/config/revenuecat_config.dart';
import 'package:quranity/core/services/api_service.dart';
import 'package:quranity/core/network/api_constants.dart';

class SubscriptionService extends GetxService {
  late final ApiService _apiService;

  @override
  void onInit() {
    super.onInit();
    _apiService = Get.find<ApiService>();
  }

  Future<void> configure({String? userId}) async {
    if (!RevenueCatConfig.isConfigured) {
    debugPrint('❌ [SubscriptionService] Key empty! .env file check করো');
    debugPrint('   Apple key: "${RevenueCatConfig.apiKeySafe}"');
    return;
  }
    await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.error);
    final config = PurchasesConfiguration(RevenueCatConfig.apiKey);
    if (userId != null && userId.isNotEmpty) {
      config.appUserID = userId;
    }
    await Purchases.configure(config);
    debugPrint('✅ [SubscriptionService] RevenueCat configured');
  }

  Future<LogInResult> logIn(String userId) => Purchases.logIn(userId);
  Future<CustomerInfo> logOut() => Purchases.logOut();
  Future<CustomerInfo> getCustomerInfo() => Purchases.getCustomerInfo();
  void addCustomerInfoListener(CustomerInfoUpdateListener listener) =>
      Purchases.addCustomerInfoUpdateListener(listener);
  Future<Offerings> getOfferings() => Purchases.getOfferings();
  Future<CustomerInfo> purchase(Package package) async {
    final result = await Purchases.purchase(PurchaseParams.package(package));
    return result.customerInfo;
  }
  Future<CustomerInfo> restorePurchases() => Purchases.restorePurchases();
  Future<void> invalidateCustomerInfoCache() => Purchases.invalidateCustomerInfoCache();

  Future<dynamic> getUsage() => _apiService.get(ApiConstants.subscriptionUsage);
  Future<dynamic> getMySubscription() => _apiService.get(ApiConstants.subscriptionMe);
  Future<dynamic> getPlans() => _apiService.get(ApiConstants.subscriptionPlans);
}