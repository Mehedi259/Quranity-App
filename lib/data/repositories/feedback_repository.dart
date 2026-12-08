import '../../core/network/app_exceptions.dart';
import '../providers/feedback_provider.dart';

/// Business logic wrapper around [FeedbackProvider].
/// Returns null on success, or an error string on failure.
class FeedbackRepository {
  final FeedbackProvider _provider = FeedbackProvider();

  // ─── Submit Contact Feedback ──────────────────────────────────────────────
  /// [email]   — logged-in user's email
  /// [message] — feedback text entered by the user
  ///
  /// Returns `null` on success. Returns an error [String] on failure.
  Future<String?> submitFeedback({
    required String email,
    required String message,
  }) async {
    try {
      await _provider.submitFeedback(email: email, message: message);
      return null; // success
    } on AppException catch (e) {
      return e.message;
    } catch (e) {
      return 'Something went wrong. Please try again.';
    }
  }
}
