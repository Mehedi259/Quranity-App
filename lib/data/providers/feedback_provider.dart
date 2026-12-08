import '../../core/network/api_constants.dart';
import '../../core/network/dio_client.dart';

/// Raw API layer for the feedback / contact feature.
/// POST api/auth/contact-feedback
/// Body: { "email": "...", "message": "..." }
class FeedbackProvider {
  final DioClient _client = DioClient();

  // ─── Submit Contact Feedback ──────────────────────────────────────────────
  Future<Map<String, dynamic>> submitFeedback({
    required String email,
    required String message,
  }) async {
    return await _client.post(
      ApiConstants.contactFeedback,
      body: {
        'email': email,
        'message': message,
      },
    );
  }
}
