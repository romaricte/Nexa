sealed class AppException implements Exception {
  const AppException({required this.message, this.code, this.cause});

  final String message;
  final String? code;
  final Object? cause;

  @override
  String toString() => 'AppException(code: $code, message: $message)';
}

final class NetworkException extends AppException {
  const NetworkException({
    super.message = 'Connexion au service impossible.',
    super.code = 'NETWORK_ERROR',
    super.cause,
  });
}

final class ValidationException extends AppException {
  const ValidationException({
    required super.message,
    this.fieldErrors = const {},
    super.code = 'VALIDATION_ERROR',
    super.cause,
  });

  final Map<String, String> fieldErrors;
}

final class UnexpectedException extends AppException {
  const UnexpectedException({
    super.message = 'Une erreur inattendue est survenue.',
    super.code = 'UNEXPECTED_ERROR',
    super.cause,
  });
}
