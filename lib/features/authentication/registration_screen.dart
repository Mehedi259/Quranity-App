import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:quranity/core/constants/app_assets.dart';
import 'package:quranity/app/theme/app_colors.dart';
import 'package:quranity/core/services/auth_service/auth_service.dart';
import 'package:quranity/core/network/app_exceptions.dart';
import '../../app/routes/app_routes.dart';
import 'package:quranity/core/network/api_constants.dart';

class RegistrationScreen extends StatelessWidget {
  const RegistrationScreen({super.key});

  // Loading states for social sign-in buttons
  static final RxBool _isGoogleLoading = false.obs;
  static final RxBool _isAppleLoading = false.obs;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(AppAssets.registration),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              children: [
                const SizedBox(height: 40),

                // App Icon
                Image.asset(
                  AppAssets.appLogo,
                  width: 180,
                  height: 180,
                ),

                const Spacer(),
                const SizedBox(height: 40),

                SizedBox(
                  width: double.infinity,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Welcome Text
                      Text(
                        'welcome'.tr,
                        textAlign: TextAlign.start,
                        style: const TextStyle(
                          color: Color(0xFFF4F4F4),
                          fontSize: 26,
                          fontFamily: 'SF Pro',
                          fontWeight: FontWeight.w700,
                          height: 1.54,
                          letterSpacing: -0.90,
                        ),
                      ),

                      // Subtitle
                      Text(
                        'registration_subtitle'.tr,
                        textAlign: TextAlign.start,
                        style: const TextStyle(
                          color: AppColors.subtitle,
                          fontSize: 14,
                          fontFamily: 'SF Pro',
                          fontWeight: FontWeight.w400,
                          height: 1.43,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // ==========================================
                // TOP SECTION: GOOGLE & APPLE (Big Buttons)
                // ==========================================

                // Google Button (Filled Style)
                Obx(() => _buildBigSocialButton(
                  text: 'sign_in_with_google'.tr,
                  svgPath: 'assets/icons/google.svg',
                  isFilled: true,
                  isLoading: _isGoogleLoading.value,
                  onPressed: (_isGoogleLoading.value || _isAppleLoading.value)
                      ? null
                      : () => _handleGoogleSignIn(context),
                )),

                const SizedBox(height: 14),

                // Apple Button (Outlined Style)
                Obx(() => _buildBigSocialButton(
                  text: 'sign_in_with_apple'.tr,
                  svgPath: 'assets/icons/apple.svg',
                  isFilled: false,
                  isLoading: _isAppleLoading.value,
                  onPressed: (_isGoogleLoading.value || _isAppleLoading.value)
                      ? null
                      : () => _handleAppleSignIn(context),
                )),

                const SizedBox(height: 7),

                // Divider with Text
                _buildDividerWithText(),

                const SizedBox(height: 7),

                // ==========================================
                // BOTTOM SECTION: SIGN IN & SIGN UP (Small Buttons)
                // ==========================================
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Sign In (Small)
                    Expanded(
                      child: _buildSmallActionButton(
                        label: 'sign_in'.tr,
                        backgroundColor:AppColors.backgroundDark,
                        borderColor: AppColors.medGrey,
                        onPressed: () {
                          Get.toNamed(AppRoutes.login);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Sign Up (Small)
                    Expanded(
                      child: _buildSmallActionButton(
                        label: 'sign_up'.tr,
                        backgroundColor: AppColors.backgroundDark,
                        borderColor: AppColors.medGrey,
                        onPressed: () {
                          Get.toNamed(AppRoutes.signup);
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================================
  // WIDGET: BIG SOCIAL BUTTON (Replaces CustomPrimaryButton style)
  // ============================================================================
  Widget _buildBigSocialButton({
    required String text,
    required String svgPath,
    required bool isFilled,
    bool isLoading = false,
    VoidCallback? onPressed,
  }) {
    // Colors based on CustomPrimaryButton logic (Filled = Gold, Outlined = Transparent)
    final Color backgroundColor = isFilled ? AppColors.primaryGold : Colors.transparent;
    final Color borderColor = isFilled ? Colors.transparent : AppColors.primaryGold;
    final Color textColor = isFilled ? Colors.black : const Color(0xFFF4F4F4);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12), // Assuming 12 radius
        child: Container(
          width: double.infinity,
          height: 52, // Standard height for primary buttons
          decoration: BoxDecoration(
            color: backgroundColor,
            border: Border.all(color: borderColor, width: 1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: isLoading
              ? Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: textColor,
                    ),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: SvgPicture.asset(
                        svgPath,
                        // If button is gold, icon might need specific color handling,
                        // but usually Google/Apple icons are kept original.
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      text,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16, // Matching typical primary button size
                        fontFamily: 'SF Pro',
                        fontWeight: FontWeight.w700,
                        height: 1.56,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // ============================================================================
  // WIDGET: SMALL ACTION BUTTON (Replaces old Social Button style)
  // ============================================================================
  Widget _buildSmallActionButton({
    required String label,
    required Color backgroundColor,
    required Color borderColor,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 45,
          decoration: BoxDecoration(
            color: backgroundColor,
            border: Border.all(
              color: borderColor,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFFF4F4F4),
                fontSize: 14,
                fontFamily: 'SF Pro',
                fontWeight: FontWeight.w600,
                height: 1.43,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================================
  // DIVIDER WITH TEXT
  // ============================================================================
  Widget _buildDividerWithText() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            color: const Color(0xFF3F3F3F),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'or_continue_with'.tr,
            style: const TextStyle(
              color: AppColors.subtitle,
              fontSize: 12,
              fontFamily: 'SF Pro',
              fontWeight: FontWeight.w400,
              height: 1.33,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 1,
            color: const Color(0xFF3F3F3F),
          ),
        ),
      ],
    );
  }

  // ============================================================================
  // LOGIC HANDLERS
  // ============================================================================
  /// Handles Google Sign-In flow with proper error handling and validation.
  /// 
  /// Flow:
  /// 1. Initialize GoogleSignIn with serverClientId (Web client ID from Firebase)
  /// 2. Sign out first to ensure clean account picker
  /// 3. Get user account and authentication tokens
  /// 4. Validate idToken presence (required for backend verification)
  /// 5. Send idToken + email to backend for authentication
  /// 6. Navigate to home on success
  Future<void> _handleGoogleSignIn(BuildContext context) async {
    // Re-entrancy guard — double-tap or pending flow should never start a second one.
    if (_isGoogleLoading.value || _isAppleLoading.value) return;

    GoogleSignIn? googleSignIn;
    _isGoogleLoading.value = true;

    try {
      // Locate AuthService defensively. If the binding ever fails to register
      // it, surface a user-visible message instead of throwing into the void.
      if (!Get.isRegistered<AuthService>()) {
        debugPrint('[GOOGLE_SIGNIN] ❌ AuthService not registered');
        _showErrorSnackbar(context, 'error'.tr);
        return;
      }
      final authService = Get.find<AuthService>();

      // Construct the Google Sign-In client. If the constructor itself ever
      // throws (e.g. misconfigured Info.plist), the outer catch handles it.
      googleSignIn = GoogleSignIn(
        serverClientId: ApiConstants.googleWebServerClientId,
        scopes: const ['email', 'profile'],
      );

      // Best-effort sign-out to force the account picker. Errors here are
      // non-fatal — must not abort the actual sign-in attempt.
      try {
        await googleSignIn.signOut();
      } catch (e) {
        debugPrint('[GOOGLE_SIGNIN] signOut (pre-flow) skipped: $e');
      }

      // Present the Google account picker. This can throw PlatformException
      // when the user cancels via system back, when the URL callback fails,
      // when the keychain is locked, or when the SDK rejects the config.
      GoogleSignInAccount? account;
      try {
        account = await googleSignIn.signIn();
      } on PlatformException catch (e) {
        debugPrint('[GOOGLE_SIGNIN] ❌ PlatformException on signIn: '
            'code=${e.code} message=${e.message}');
        // sign_in_canceled (Android) / -5 (iOS) are user-cancellations.
        final cancelled = e.code == 'sign_in_canceled' ||
            e.code == '-5' ||
            (e.message?.toLowerCase().contains('cancel') ?? false);
        if (!cancelled) {
          _showErrorSnackbar(context, 'google_signin_failed'.tr);
        }
        return;
      }

      if (account == null) {
        debugPrint('[GOOGLE_SIGNIN] User cancelled sign-in');
        return;
      }

      // Pull tokens — also wrapped because authentication() is a native call.
      final String? idToken;
      try {
        final GoogleSignInAuthentication auth = await account.authentication;
        idToken = auth.idToken;
      } on PlatformException catch (e) {
        debugPrint('[GOOGLE_SIGNIN] ❌ PlatformException on authentication: '
            'code=${e.code} message=${e.message}');
        _showErrorSnackbar(context, 'google_signin_token_error'.tr);
        return;
      }

      debugPrint('[GOOGLE_SIGNIN] Sign-in successful, idToken present: '
          '${idToken != null && idToken.isNotEmpty}');

      if (idToken == null || idToken.isEmpty) {
        debugPrint('[GOOGLE_SIGNIN] ❌ ID Token is null/empty');
        _showErrorSnackbar(context, 'google_signin_token_error'.tr);
        return;
      }

      // Send idToken to backend for verification and authentication.
      await authService.loginWithGoogleToken(
        idToken: idToken,
        fallbackEmail: account.email,
        fallbackName: account.displayName,
      );

      debugPrint('[GOOGLE_SIGNIN] ✅ Backend authentication successful');

      // Navigate to home — `Get.offAllNamed` does not require context.mounted.
      Get.offAllNamed(AppRoutes.home);

      // Success snackbar — schedule against Get.context so it survives even
      // if the original BuildContext is gone after navigation.
      Future.delayed(const Duration(milliseconds: 500), () {
        final ctx = Get.context;
        if (ctx != null) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(
              content: Text('welcome_back'.tr),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      });
    } on AppException catch (e) {
      debugPrint('[GOOGLE_SIGNIN] ❌ Backend Error: ${e.message}');
      _safeSignOut(googleSignIn);

      final lower = e.message.toLowerCase();
      final wrongProvider = lower.contains('apple') ||
          lower.contains('different provider') ||
          lower.contains('another provider');
      _showErrorSnackbar(
        context,
        wrongProvider ? 'registered_with_apple'.tr : e.message,
        duration: const Duration(seconds: 5),
      );
    } on PlatformException catch (e) {
      debugPrint('[GOOGLE_SIGNIN] ❌ Outer PlatformException: '
          'code=${e.code} message=${e.message}');
      _safeSignOut(googleSignIn);
      _showErrorSnackbar(context, 'google_signin_failed'.tr);
    } catch (e, stackTrace) {
      debugPrint('[GOOGLE_SIGNIN] ❌ Unexpected Error: $e');
      debugPrint('[GOOGLE_SIGNIN] Stack trace: $stackTrace');
      _safeSignOut(googleSignIn);

      final raw = e.toString();
      String errorMessage;
      if (raw.contains('SocketException') ||
          raw.toLowerCase().contains('network')) {
        errorMessage = 'no_internet_check_network'.tr;
      } else if (raw.contains('PlatformException')) {
        errorMessage = 'google_signin_failed'.tr;
      } else {
        errorMessage = 'google_signin_failed'.tr;
      }
      _showErrorSnackbar(context, errorMessage);
    } finally {
      _isGoogleLoading.value = false;
    }
  }

  /// Fire-and-forget sign-out used in error paths so the next attempt presents
  /// a fresh account picker. Any thrown exception is swallowed.
  static void _safeSignOut(GoogleSignIn? client) {
    if (client == null) return;
    () async {
      try {
        await client.signOut();
      } catch (_) {}
    }();
  }

  /// Centralised snackbar helper that prefers the live BuildContext but falls
  /// back to GetX's context so messages survive across navigation.
  static void _showErrorSnackbar(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 4),
  }) {
    final ctx = context.mounted ? context : Get.context;
    if (ctx == null) return;
    ScaffoldMessenger.of(ctx).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: duration,
      ),
    );
  }

  /// Handles Apple Sign-In flow with proper error handling and validation.
  /// 
  /// Flow:
  /// 1. Request Apple ID credential with email and fullName scopes
  /// 2. Extract identityToken (JWT) from credential
  /// 3. Send identityToken + email/name to backend for authentication
  /// 4. Navigate to home on success
  /// 
  /// Note: Apple only provides email and name on FIRST sign-in.
  /// Subsequent sign-ins will have null email/name - backend must handle this.
  Future<void> _handleAppleSignIn(BuildContext context) async {
    // Re-entrancy guard.
    if (_isGoogleLoading.value || _isAppleLoading.value) return;

    _isAppleLoading.value = true;
    try {
      if (!Get.isRegistered<AuthService>()) {
        debugPrint('[APPLE_SIGNIN] ❌ AuthService not registered');
        _showErrorSnackbar(context, 'error'.tr);
        return;
      }
      final authService = Get.find<AuthService>();

      debugPrint('[APPLE_SIGNIN] Requesting Apple ID credential...');

      // Request Apple ID credential. The native sheet can throw
      // SignInWithAppleAuthorizationException (cancel/failed/unknown) and
      // SignInWithAppleNotSupportedException on unsupported platforms.
      final AuthorizationCredentialAppleID credential;
      try {
        credential = await SignInWithApple.getAppleIDCredential(
          scopes: const [
            AppleIDAuthorizationScopes.email,
            AppleIDAuthorizationScopes.fullName,
          ],
        );
      } on SignInWithAppleAuthorizationException catch (e) {
        debugPrint('[APPLE_SIGNIN] ❌ AuthorizationException: '
            'code=${e.code} message=${e.message}');
        // Cancelled by user — stay silent.
        if (e.code == AuthorizationErrorCode.canceled) return;
        _showErrorSnackbar(context, 'apple_signin_token_error'.tr);
        return;
      } on SignInWithAppleNotSupportedException catch (e) {
        debugPrint('[APPLE_SIGNIN] ❌ NotSupported: ${e.message}');
        _showErrorSnackbar(context, 'apple_not_available_android'.tr);
        return;
      } on PlatformException catch (e) {
        debugPrint('[APPLE_SIGNIN] ❌ PlatformException: '
            'code=${e.code} message=${e.message}');
        _showErrorSnackbar(context, 'apple_signin_token_error'.tr);
        return;
      }

      final String? identityToken = credential.identityToken;
      final String? email = credential.email;
      final String fullName =
          '${credential.givenName ?? ''} ${credential.familyName ?? ''}'.trim();

      debugPrint('[APPLE_SIGNIN] Sign-in successful, '
          'identity token present: ${identityToken != null && identityToken.isNotEmpty}');

      if (identityToken == null || identityToken.isEmpty) {
        debugPrint('[APPLE_SIGNIN] ❌ Identity Token is null/empty');
        _showErrorSnackbar(context, 'apple_signin_token_error'.tr);
        return;
      }

      await authService.loginWithAppleToken(
        idToken: identityToken,
        fallbackEmail: email,
        fallbackName: fullName.isEmpty ? null : fullName,
      );

      debugPrint('[APPLE_SIGNIN] ✅ Backend authentication successful');

      Get.offAllNamed(AppRoutes.home);

      Future.delayed(const Duration(milliseconds: 500), () {
        final ctx = Get.context;
        if (ctx != null) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(
              content: Text('welcome_back'.tr),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      });
    } on AppException catch (e) {
      debugPrint('[APPLE_SIGNIN] ❌ Backend Error: ${e.message}');

      final lower = e.message.toLowerCase();
      final wrongProvider = lower.contains('google') ||
          lower.contains('different provider') ||
          lower.contains('another provider');
      _showAppleErrorSnackbar(
        context,
        wrongProvider ? 'registered_with_google'.tr : e.message,
      );
    } on PlatformException catch (e) {
      debugPrint('[APPLE_SIGNIN] ❌ Outer PlatformException: '
          'code=${e.code} message=${e.message}');
      _showAppleErrorSnackbar(context, 'apple_signin_token_error'.tr);
    } catch (e, stackTrace) {
      debugPrint('[APPLE_SIGNIN] ❌ Unexpected Error: $e');
      debugPrint('[APPLE_SIGNIN] Stack trace: $stackTrace');

      final raw = e.toString();
      String errorMessage;
      if (raw.contains('webAuthenticationOptions')) {
        errorMessage = 'apple_not_available_android'.tr;
      } else if (raw.contains('SocketException') ||
          raw.toLowerCase().contains('network')) {
        errorMessage = 'no_internet_check_network'.tr;
      } else if (raw.contains('SignInWithAppleAuthorizationException')) {
        errorMessage = 'apple_signin_cancelled'.tr;
      } else {
        errorMessage = 'apple_signin_token_error'.tr;
      }
      _showAppleErrorSnackbar(context, errorMessage);
    } finally {
      _isAppleLoading.value = false;
    }
  }

  /// Apple's branded error snackbar — kept separate so the visual treatment
  /// (rounded card + icon) stays unchanged from the original implementation.
  static void _showAppleErrorSnackbar(
    BuildContext context,
    String errorMessage,
  ) {
    final ctx = context.mounted ? context : Get.context;
    if (ctx == null) return;
    ScaffoldMessenger.of(ctx).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.backgroundMedium,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.notificationRed),
        ),
        content: Row(
          children: [
            const Icon(Icons.error_outline,
                color: AppColors.notificationRed, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                errorMessage,
                style: const TextStyle(
                  color: AppColors.textWhite,
                  fontFamily: 'SF Pro',
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

}



































// import 'package:flutter/material.dart';
// import 'package:flutter_svg/flutter_svg.dart';
// import 'package:get/get.dart';
// import 'package:get/get_core/src/get_main.dart';
// import 'package:quranity/core/constants/app_assets.dart';
// import 'package:quranity/app/theme/app_colors.dart';
// import '../../app/routes/app_routes.dart';
// import '../../widgets/customPrimaryButton.dart';
//
// class RegistrationScreen extends StatelessWidget {
//   const RegistrationScreen({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Container(
//         width: double.infinity,
//         height: double.infinity,
//         decoration: BoxDecoration(
//           image: DecorationImage(
//             image:  AssetImage(AppAssets. registration),
//             fit: BoxFit.cover,
//           ),
//         ),
//         child: SafeArea(
//           child:   Padding(
//             padding:  const EdgeInsets.symmetric(horizontal: 16.0),
//             child: Column(
//               children:  [
//                 const SizedBox(height: 40),
//
//                 // App Icon
//                 Image. asset(
//                   AppAssets.appLogo,
//                   width: 180,
//                   height: 180,
//                 ),
//
//                 const Spacer(),
//                 const SizedBox(height:  40),
//
//                 SizedBox(
//                   width: double. infinity,
//                   child: Column(
//                     mainAxisAlignment:  MainAxisAlignment.start,
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       // Welcome Text
//                       const Text(
//                         'Welcome!  ',
//                         textAlign: TextAlign.start,
//                         style: TextStyle(
//                           color:   Color(0xFFF4F4F4),
//                           fontSize: 26,
//                           fontFamily: 'SF Pro',
//                           fontWeight: FontWeight.w700,
//                           height: 1.54,
//                           letterSpacing: -0.90,
//                         ),
//                       ),
//
//                       const SizedBox(height: 5),
//
//                       // Subtitle
//                       RichText(
//                         textAlign: TextAlign.start,
//                         text: TextSpan(
//                           children: [
//                             TextSpan(
//                               text: 'Now continue after register in ',
//                               style: TextStyle(
//                                 color: AppColors.subtitle,
//                                 fontSize: 14,
//                                 fontFamily: 'SF Pro',

