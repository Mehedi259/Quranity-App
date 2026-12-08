class AppException implements Exception {
  final String message;
  final int? statusCode;

  const AppException(this.message, {this.statusCode});

  @override
  String toString() => 'AppException: $message (status: $statusCode)';
}

class NetworkException extends AppException {
  const NetworkException([super.message = 'No internet connection.'])
      : super(statusCode: 0);
}

class UnauthorizedException extends AppException {
  const UnauthorizedException(
      [super.message = 'Unauthorized. Please login again.'])
      : super(statusCode: 401);
}

class ForbiddenException extends AppException {
  final int? remaining;

  ForbiddenException({
    String message = 'Access denied.',
    this.remaining,
  }) : super(message, statusCode: 403);
}

class NotFoundException extends AppException {
  const NotFoundException([super.message = 'Resource not found.'])
      : super(statusCode: 404);
}

class ServerException extends AppException {
  const ServerException([super.message = 'Internal server error. Try again.'])
      : super(statusCode: 500);
}

class ValidationException extends AppException {
  final Map<String, dynamic>? errors;
  const ValidationException(
    super.message, {
    this.errors,
  }) : super(statusCode: 422);
}

class TimeoutException extends AppException {
  const TimeoutException([super.message = 'Request timed out. Try again.'])
      : super(statusCode: 408);
}
