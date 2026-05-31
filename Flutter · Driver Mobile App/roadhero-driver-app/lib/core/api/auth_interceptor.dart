import 'package:dio/dio.dart';
import '../utils/local_storage.dart';
import '../utils/logger.dart';
import '../error/exceptions.dart';
import '../di/injection_container.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import 'dart:io'; // Fixes 'HttpClient'
import 'package:flutter/foundation.dart'; // Fixes 'kIsWeb' and 'kDebugMode'
import 'package:dio/io.dart'; // Fixes 'IOHttpClientAdapter'

class AuthInterceptor extends Interceptor {
  final Dio dio;
  bool _isLoggingOut = false; // Guard flag to prevent infinite logout loop

  AuthInterceptor(this.dio);

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Skip auth header for public endpoints
    final publicPaths = [
      'auth/register',
      'auth/verify-otp',
      'auth/login',
      'auth/forgot-password',
      'auth/reset-password',
      'auth/token/refresh/',
      'meta/',
    ];

    final isPublic = publicPaths.any((p) => options.path.contains(p));

    if (!isPublic) {
      final token = await LocalStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }

    AppLogger.network(options.method, options.path);
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    AppLogger.network(
      response.requestOptions.method,
      response.requestOptions.path,
      statusCode: response.statusCode,
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // If we're already in the process of logging out, just pass through
    if (_isLoggingOut) {
      return handler.next(err);
    }

    // If it's a 401 AND it's NOT already a refresh/login/logout request
    if (err.response?.statusCode == 401) {
      final path = err.requestOptions.path;
      if (path.contains('auth/login') ||
          path.contains('auth/refresh') ||
          path.contains('token/refresh') ||
          path.contains('auth/logout')) {
        return handler.next(err);
      }

      try {
        final refreshToken = await LocalStorage.getRefreshToken();

        if (refreshToken == null || refreshToken.isEmpty) {
          _forceLogout();
          return handler.next(err);
        }

        final refreshDio = Dio(BaseOptions(baseUrl: dio.options.baseUrl));

        // Security bypass for debug mode
        if (!kIsWeb && kDebugMode) {
          refreshDio.httpClientAdapter = IOHttpClientAdapter(
            createHttpClient: () {
              final client = HttpClient();
              client.badCertificateCallback = (cert, host, port) => true;
              return client;
            },
          );
        }

        final refreshResponse = await refreshDio.post(
          'auth/token/refresh/',
          data: {'refresh': refreshToken},
        );

        final data = refreshResponse.data['data'] ?? refreshResponse.data;
        final newAccess = data['access'] ?? data['token'];

        if (newAccess != null) {
          await LocalStorage.saveTokens(
            access: newAccess,
            refresh: refreshToken,
          );
          final retryOptions = err.requestOptions;
          retryOptions.headers['Authorization'] = 'Bearer $newAccess';
          final retryResponse = await dio.fetch(retryOptions);
          return handler.resolve(retryResponse);
        }
      } catch (e) {
        // Refresh failed — force a ONE-TIME logout
        AppLogger.error('Token refresh failed - Logging out', e);
        _forceLogout();
      }
    }

    // Log the error response for debugging
    AppLogger.network(
      err.requestOptions.method,
      err.requestOptions.path,
      statusCode: err.response?.statusCode ?? 0,
    );
    if (err.response?.data != null) {
      AppLogger.error(
        'API Error ${err.response?.statusCode}: ${err.requestOptions.path}',
        err.response?.data,
      );
    }

    // Pass the error through if we can't fix it
    handler.next(err);
  }

  /// One-time forced logout: clears tokens and tells the bloc.
  /// Sets a guard flag so no further 401s trigger additional logouts.
  void _forceLogout() {
    if (_isLoggingOut) return; // Already done
    _isLoggingOut = true;
    LocalStorage.clearTokens();
    sl<AuthBloc>().add(LogoutRequested(forceLocalOnly: true));
  }

  /// Called after a successful login to reset the guard flag.
  void resetLogoutGuard() {
    _isLoggingOut = false;
  }
}
