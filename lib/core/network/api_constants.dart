class ApiConstants {
  ApiConstants._();

  // ─── Backend API (Quranity server) ─────────────────────────────────────────
static const String backendBaseUrl = 'https://api.quranity.app/';
  //static const String backendBaseUrl = 'http://10.10.7.51:8002/';

  static const int connectTimeout = 30000;
  static const int receiveTimeout = 30000;
  static const int sendTimeout = 30000;

  // Auth
  static const String login = 'api/auth/login';
  static const String register = 'api/auth/register';
  static const String verifyEmail = 'api/auth/verify-email';
  static const String refreshToken = 'api/auth/token/refresh';
  static const String profile = 'api/auth/me';
  static const String updateProfile = 'api/auth/profile';
  static const String changePassword = 'api/auth/password/change';
  static const String forgotPassword = 'api/auth/password/forgot';
  static const String verifyForgotPasswordOTP = 'api/auth/password/verify-otp';
  static const String resetPassword = 'api/auth/password/reset';
  static const String deleteAccount = 'api/auth/delete-account';
  static const String googleTokenLogin = 'api/auth/google/token-login';
  static const String appleTokenLogin =
      'api/auth/apple/token-login'; // ← add করো

  // OAuth client IDs
  // Web client ID is used as serverClientId to obtain Google idToken for backend verification.
  static const String googleWebServerClientId =
      '610402735913-83fj3gmaep6se7occ0j2bv8hhsnddmpg.apps.googleusercontent.com';

  // Prayer
  static const String prayerTimeByCity = 'api/prayer-time';
  static const String prayerTimeByLatLon = 'api/prayer-time';
  static const String salahTimes = 'auth/api/prayer-times';

  // Notifications
  static const String notificationPreferences =
      'auth/api/notification-preferences';
  static const String videoNotifications = 'api/video-series/notifications';
  static const String videoNotificationsReadAll =
      'api/video-series/notifications/read-all';
  static const String saveToken = 'api/save-token';
  static const String deleteToken = 'api/delete-token/';

  // Othe backend endpoints
  static const String locations = 'auth/api/locations';
  static const String dailyVerse = 'api/daily-verse';
  static const String chatbot = 'api/chatbot';
  static const String videos = 'api/videos';
  static const String videoSeries = 'api/video-series';
  static const String videoDownloadSuffix = 'download';
  static const String translate = 'auth/api/translate';
  static const String contactFeedback = 'api/auth/contact-feedback';

  // Common headers
  static const String contentType = 'application/json';
  static const String accept = 'application/json';
  static const String authorization = 'Authorization';
  static const String bearerPrefix = 'Bearer ';

  // ─── Third-party APIs ──────────────────────────────────────────────────────
  // Quran API
  static const String quranBaseUrl = 'https://api.alquran.cloud/v1';
  static const String quranSurahList = '/surah';
  static String quranSurahDetail(int surahNumber) =>
      '/surah/$surahNumber/editions/quran-uthmani,en.sahih,en.transliteration';
  static String quranSurahAudio(int surahNumber) =>
      '/surah/$surahNumber/ar.alafasy';
  static String quranAyahAudioUrl(int globalAyahNumber) =>
      'https://cdn.islamic.network/quran/audio/128/ar.alafasy/$globalAyahNumber.mp3';

  // Hadith API
  static const String hadithCdnPrimary =
      'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1';
  static const String hadithCdnFallback =
      'https://raw.githubusercontent.com/fawazahmed0/hadith-api/main';
  static List<String> hadithEditionUrls(String edition) => [
        '$hadithCdnPrimary/editions/$edition.min.json',
        '$hadithCdnPrimary/editions/$edition.json',
        '$hadithCdnFallback/editions/$edition.min.json',
        '$hadithCdnFallback/editions/$edition.json',
      ];


  // its for  shorts subscriptions
  // ─── Subscriptions ──────────────────────────────────────────────────────────
  static const String subscriptionMe = 'api/subscriptions/me';
  static const String subscriptionPlans = 'api/subscriptions/plans';
  static const String subscriptionUsage = 'api/subscriptions/usage';
  static const String subscriptionSubscribe = 'api/subscriptions/subscribe';
  static const String subscriptionCancel = 'api/subscriptions/cancel';
  static const String subscriptionCheckAccess = 'api/subscriptions/check-access';
  // ─── Backward-compatible aliases (safe migration) ─────────────────────────
  static const String baseUrl = backendBaseUrl;
  static const String notifications = notificationPreferences;
  static const String prayerNotifications = salahTimes;
  static const String lectureSeries = videoSeries;
}
