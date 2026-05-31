class ServerException implements Exception {
  final String message;
  final int? statusCode;
  final String? errorCode;
  ServerException(this.message, {this.statusCode, this.errorCode});

  @override
  String toString() => message;
}

class NetworkException implements Exception {
  final String message;
  NetworkException([this.message = 'No internet connection. Please check your network.']);

  @override
  String toString() => message;
}

class CacheException implements Exception {
  final String message;
  CacheException([this.message = 'Cache error occurred.']);

  @override
  String toString() => message;
}

class UnauthorizedException implements Exception {
  final String message;
  UnauthorizedException([this.message = 'Session expired. Please log in again.']);

  @override
  String toString() => message;
}
