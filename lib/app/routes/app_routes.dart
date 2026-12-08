import 'package:get/get.dart';
import 'package:quranity/features/splash_screen/splash_screen.dart';
import 'package:quranity/features/splash_screen/getstarted_screen.dart';
import 'package:quranity/features/splash_screen/onboarding_screen.dart';
import 'package:quranity/features/splash_screen/gdpr_consent_screen.dart';
import 'package:quranity/features/splash_screen/att_permission_screen.dart';
import 'package:quranity/features/home/home_screen.dart';

import '../../features/MuslimAIScreen/Qalam_AI_Screen .dart';
import '../../features/MuslimAIScreen/chat_Screen/chat_binding.dart';
import '../../features/MuslimAIScreen/chat_Screen/chat_screen.dart';
import '../../features/Quran/Quran_List_View.dart';
import '../../features/Quran/hadith/hadith_list_binding.dart';
import '../../features/Quran/hadith/hadith_list_view.dart';
import '../../features/Quran/hadith/hadith_detail/hadith_detail_binding.dart';
import '../../features/Quran/hadith/hadith_detail/hadith_detail_view.dart';
import '../../features/saved/saved_screen.dart';
import '../../features/Quran/quran_list_binding.dart';
import '../../features/Quran/surah_detail_view/surah_detail_binding.dart';
import '../../features/Quran/surah_detail_view/surah_detail_view.dart';
import '../../features/ShortsScreen/shorts_screen.dart';
import '../../features/ShortsScreen/shorts_binding.dart';
import '../../features/ShortsScreen/all_shorts.dart';
import '../../features/authentication/forgot_password_screen.dart/forgot_password_binding.dart';
import '../../features/authentication/forgot_password_screen.dart/forgot_password_screen.dart';
import '../../features/authentication/registration_screen.dart';
import '../../features/authentication/reset_password/reset_binding.dart';
import '../../features/authentication/reset_password/reset_password.dart';
import '../../features/authentication/signIn_screen/login_binding.dart';
import '../../features/authentication/signIn_screen/login_screen.dart';
import '../../features/authentication/signup_screen/signup_binding.dart';
import '../../features/authentication/signup_screen/signup_screen.dart';
import '../../features/home/home_binding.dart';
import '../../features/settings/Support/contract_screen/contact_binding.dart';
import '../../features/settings/Support/contract_screen/contract_screen.dart';
import '../../features/settings/Support/help_faq_screen/help_faq_binding.dart';
import '../../features/settings/Support/help_faq_screen/help_faq_screen.dart';
import '../../features/settings/Support/support_binding.dart';
import '../../features/settings/Support/support_screen.dart';
import '../../features/settings/about_quranity/about_quranity.dart';
import '../../features/settings/account/account_binding.dart';
import '../../features/settings/account/account_screen.dart';
import '../../features/settings/account/change_password/change_password.dart';
import '../../features/settings/account/change_password/chyange_pass_binding.dart';
import '../../features/settings/account/edit_profile/edit_profile_binding.dart';
import '../../features/settings/account/edit_profile/edit_profile_screen.dart';
import '../../features/settings/account/edit_profile/profile_detail_screen.dart';
import '../../features/settings/account/subscription_screen/subscription_binding.dart';
import '../../features/settings/account/subscription_screen/subscription_screen.dart';
import '../../features/settings/legal_screen/legal_screen.dart';
import '../../features/settings/legal_screen/user-data-deletion_instructions/user-data-deletion_instructions.dart';
import '../../features/settings/settings/settings.dart';
import '../../features/settings/settings/settings_binding.dart';
import '../../features/settings/settings/Notifications/notification_screen.dart';
import '../../features/settings/settings/Notifications/notifications_binding.dart';
import '../../features/splash_screen/onboarding_binding/onboarding_binding.dart';
import '../../features/stories_screen/playing_videos/playing_videos.dart';
import '../../features/stories_screen/playing_videos/playing_videos_binding.dart';
import '../../features/stories_screen/stories_binding.dart';
import '../../features/stories_screen/stories_screen.dart';
import '../../features/stories_screen/video_details_screen.dart';
import '../../features/long_videos/long_videos_screen.dart';
import '../../features/long_videos/long_videos_binding.dart';

class AppRoutes {
  static const String splash = '/SplashScreen';
  static const String gdprConsent = '/GdprConsentScreen';
  static const String attPermission = '/AttPermissionScreen';
  static const String getStarted = '/GetStartedScreen';
  static const String onboarding = '/OnboardingScreen';
  static const String registrationScreen = '/RegistrationScreen';
  static const String home = '/IslamicPrayerTimesPage';
  static const String signup = '/SignupScreen';
  static const String verifyEmail = '/verify-email';
  static const String forgotPassword = '/forgot-password';
  static const String resetPassword = '/reset-password';
  static const String login = '/login';

  static const quranScreen = '/quran-list';
  static const surahDetail = '/surah-detail';

  static const String muslimAI = '/MuslimAIScreen';
  static const String chat = '/chat';

  static const String shorts = '/shorts';
  static const String shortsPlayer = '/shorts-player';
  static const String stories = '/stories';
  static const String videoPlayer = '/PlayingVideos';
  static const String videoDetails = '/video-details';
  static const String longVideos = '/long-videos';

  static const hadith = '/hadith';
  static const hadithList = '/hadith-list';
  static const hadithCollection = '/hadith-collection';
  static const hadithDetail = '/hadith-detail';

  static const savedScreen = '/saved';

  static const accountScreen = '/AccountScreen';
  static const editProfileScreen = '/EditProfileScreen';
  static const profileDetail = '/ProfileDetailScreen';
  static const changePasswordScreen = '/ChangePasswordScreen';
  static const subscriptionScreen = '/SubscriptionScreen';

  static const settingsScreen = '/SettingsScreen';
  static const supportScreen = '/SupportScreen';
  static const feedbackDialog = '/FeedbackDialog';
  static const String notificationsScreen = '/NotificationsScreen';

  static const String helpFaq = '/help-faq';
  static const String contactSupport = '/contact-support';
  static const String feedback = '/feedback';

  static const String aboutQuranityScreen = '/AboutQuranityScreen';
  static const String legalScreen = '/LegalScreen';
  static const String userDataDeletion = '/UserDataDeletionScreen';

  static List<GetPage> pages = [
    GetPage(
      name: splash,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const SplashScreen(),
    ),
    GetPage(
      name: gdprConsent,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 300),
      page: () => const GdprConsentScreen(),
    ),
    GetPage(
      name: attPermission,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 300),
      page: () => const AttPermissionScreen(),
    ),
    GetPage(
      name: getStarted,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const GetStartedScreen(),
    ),
    GetPage(
      name: onboarding,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const OnboardingScreen(),
      binding: OnboardingBinding(),
    ),
    GetPage(
      name: registrationScreen,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const RegistrationScreen(),
    ),
    GetPage(
      name: AppRoutes.home,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const HomeScreen(),
      binding: HomeBinding(),
    ),
    GetPage(
      name: signup,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const SignupScreen(),
      binding: SignupBinding(),
    ),
    GetPage(
      name: login,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const LoginScreen(),
      binding: LoginBinding(),
    ),
    GetPage(
      name: forgotPassword,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const ForgotPasswordScreen(),
      binding: ForgotPasswordBinding(),
    ),
    GetPage(
      name: resetPassword,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const ResetPasswordScreen(),
      binding: ResetPasswordBinding(),
    ),
    GetPage(
      name: AppRoutes.muslimAI,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const MuslimAIScreen(),
    ),
    GetPage(
      name: chat,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const ChatScreen(),
      binding: ChatBinding(),
    ),
    GetPage(
      name: AppRoutes.shorts,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const AllShortsScreen(),
    ),
    GetPage(
      name: AppRoutes.shortsPlayer,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const ShortsScreen(),
      binding: ShortsBinding(),
    ),
    GetPage(
      name: AppRoutes.stories,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => StoriesScreen(),
      binding: StoriesBinding(),
    ),
    GetPage(
      name: AppRoutes.videoPlayer,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const PlayingVideos(),
      binding: PlayingVideosBinding(),
    ),
    GetPage(
      name: AppRoutes.videoDetails,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const VideoDetailsScreen(),
    ),
    GetPage(
      name: AppRoutes.longVideos,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const LongVideosScreen(),
      binding: LongVideosBinding(),
    ),
    GetPage(
      name: AppRoutes.quranScreen,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const QuranListView(),
      binding: QuranListBinding(),
    ),
    GetPage(
      name: AppRoutes.surahDetail,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const SurahDetailView(),
      binding: SurahDetailBinding(),
    ),
    GetPage(
      name: AppRoutes.hadith,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const HadithListView(),
      binding: HadithListBinding(),
    ),
    GetPage(
      name: AppRoutes.hadithList,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const HadithListView(),
      binding: HadithListBinding(),
    ),
    GetPage(
      name: AppRoutes.hadithDetail,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const HadithDetailView(),
      binding: HadithDetailBinding(),
    ),
    GetPage(
      name: AppRoutes.savedScreen,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const SavedScreen(),
    ),
    GetPage(
      name: AppRoutes.accountScreen,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const AccountScreen(),
      binding: AccountBinding(),
    ),
    GetPage(
      name: editProfileScreen,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const EditProfileScreen(),
      binding: EditProfileBinding(),
    ),
    GetPage(
      name: profileDetail,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const ProfileDetailScreen(),
    ),
    GetPage(
      name: changePasswordScreen,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const ChangePasswordScreen(),
      binding: ChangePasswordBinding(),
    ),
    GetPage(
      name: subscriptionScreen,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const SubscriptionScreen(),
      binding: SubscriptionBinding(),
    ),
    GetPage(
      name: settingsScreen,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const SettingsScreen(),
      binding: SettingsBinding(),
    ),
    GetPage(
      name: notificationsScreen,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const NotificationsScreen(),
      binding: NotificationsBinding(),
    ),
    GetPage(
      name: supportScreen,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const SupportScreen(),
      binding: SupportBinding(),
    ),
    GetPage(
      name: AppRoutes.helpFaq,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const HelpFaqScreen(),
      binding: HelpFaqBinding(),
    ),
    GetPage(
      name: AppRoutes.contactSupport,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const ContactSupportScreen(),
      binding: ContactSupportBinding(),
    ),
    GetPage(
      name: AppRoutes.aboutQuranityScreen,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const AboutQuranityScreen(),
    ),
    GetPage(
      name: AppRoutes.legalScreen,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const LegalScreen(),
    ),
    GetPage(
      name: AppRoutes.userDataDeletion,
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      page: () => const UserDataDeletionScreen(),
    ),
  ];
}
