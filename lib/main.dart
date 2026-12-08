import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'core/services/screen_security_service/Initial_Binding/InitialBinding.dart';
import 'widgets/firebase_options.dart';
import 'app/routes/app_routes.dart';
import 'app/theme/app_theme.dart';
import 'core/localization/app_translations.dart';
import 'core/localization/language_controller.dart';
import 'core/network/dio_client.dart';
import 'core/services/api_service.dart';
import 'core/services/auth_service/auth_service.dart';
import 'core/services/onboarding_service.dart';
import 'core/services/consent_service.dart';
import 'core/services/permission_flow_service.dart';
import 'core/services/storage_service.dart';
import 'core/services/translation_service.dart';
import 'core/services/save_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/screen_security_service/screen_security_service.dart';
import 'features/settings/account/subscription_screen/subscription_controller.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:quranity/core/SubscriptionService/SubscriptionService.dart';

// Firebase Background Message Handler is defined in notification_service.dart
// as `firebaseMessagingBackgroundHandler` (top-level, @pragma vm:entry-point)

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Global error handlers ────────────────────────────────────────────────
  // Catch framework errors (build, layout, paint) and prevent app crash.
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('🛑 [FLUTTER] Uncaught: ${details.exception}');
  };
  // Catch any uncaught async errors that escape Dart zones.
  WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
    debugPrint('🛑 [DART] Uncaught: $error\n$stack');
    return true; // mark handled — keep app alive
  };

   await dotenv.load(fileName: ".env");
   debugPrint('✅ [MAIN] .env loaded');

  // ── Firebase Initialization ───────────────────────────────────────────────
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Register background handler (defined in notification_service.dart)
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    debugPrint('✅ [MAIN] Firebase initialized');
  } catch (e) {
    debugPrint('⚠️ [MAIN] Firebase init error: $e');
  }

  // ── Lock orientation to portrait (prevents layout issues on home screen) ──
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );

  // ── Initialize core services ───────────────────────────────────────────────
  debugPrint('🚀 [MAIN] Initializing StorageService...');
  await Get.putAsync<StorageService>(
        () async => StorageService().init(),
    permanent: true,
  );
  debugPrint('✅ [MAIN] StorageService ready');

  // ── Initialize Dio (after StorageService so interceptor can read tokens) ──
  DioClient().init();
  debugPrint('✅ [MAIN] DioClient ready');

  // Auth service depends on StorageService
  Get.put<AuthService>(AuthService(), permanent: true);
  Get.put<OnboardingService>(OnboardingService(), permanent: true);
  Get.put<ConsentService>(ConsentService(), permanent: true);
  Get.put<PermissionFlowService>(PermissionFlowService(), permanent: true);
  debugPrint('✅ [MAIN] AuthService ready');

  // ApiService — used by all feature controllers (Shorts, etc.)
  Get.put<ApiService>(ApiService(), permanent: true);
  debugPrint('✅ [MAIN] ApiService ready');

  // TranslationService — syncs user language with backend
  Get.put<TranslationService>(TranslationService(), permanent: true);
  debugPrint('✅ [MAIN] TranslationService ready');

  // ── Initialize Notification Service (FCM & Local Notifications) ───────────
  try {
    await Get.putAsync<NotificationService>(
          () async => NotificationService().init(),
      permanent: true,
    );
    debugPrint('✅ [MAIN] NotificationService ready');
  } catch (e) {
    debugPrint('❌ [MAIN] NotificationService failed: $e');
  }

  // ── Initialize Subscription Service ──────────────────────────────────────
  Get.put<SubscriptionService>(SubscriptionService(), permanent: true);
  Get.put<SubscriptionController>(SubscriptionController(), permanent: true);

  // Other services
  Get.put(LanguageController(), permanent: true);

  // SaveService — persists saved Surahs & Hadith collections
  try {
    await Get.putAsync<SaveService>(
          () async {
        final s = SaveService();
        await s.loadSaved();
        return s;
      },
      permanent: true,
    );
    debugPrint('✅ [MAIN] SaveService ready');
  } catch (e) {
    debugPrint('❌ [MAIN] SaveService failed: $e');
  }

  // Initialize Screen Security Service (Screenshot & Screen Recording Protection)
  try {
    Get.put(ScreenSecurityService(), permanent: true);
    debugPrint('✅ [MAIN] ScreenSecurityService enabled');
  } catch (e) {
    debugPrint('❌ [MAIN] ScreenSecurityService failed: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(393, 852),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return GetMaterialApp(
          title: 'Quranity',
          debugShowCheckedModeBanner: false,

          // Bindings
          initialBinding: InitialBinding(),

          // Translations
          translations: AppTranslations(),
          locale: Get.find<LanguageController>().currentLocale.value,
          fallbackLocale: const Locale('en', 'US'),

          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.system,

          // Premium Default Transitions (Global)
          defaultTransition: Transition.fadeIn,
          transitionDuration: const Duration(milliseconds: 200),
          initialRoute: AppRoutes.splash,
          navigatorKey: Get.key,
          getPages: AppRoutes.pages,
        );
      },
    );
  }
}