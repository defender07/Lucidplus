/// Base class for all application-specific exceptions
abstract class AppException implements Exception {
  final String message;
  final String? code;

  AppException(this.message, [this.code]);

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  NetworkException([super.message = 'No Internet Connection']);
}

class ServerException extends AppException {
  ServerException([super.message = 'Server Error Occurred', super.code]);
}

class CacheException extends AppException {
  CacheException([super.message = 'Cache Error Occurred']);
}

class AuthException extends AppException {
  AuthException(super.message, [super.code]);
}

class ValidationException extends AppException {
  ValidationException(super.message);
}

class GeneralException extends AppException {
  GeneralException([super.message = 'An unexpected error occurred']);
}
