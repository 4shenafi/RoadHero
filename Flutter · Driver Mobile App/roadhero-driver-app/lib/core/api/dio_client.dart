import 'package:dio/dio.dart';
import '../config/app_config.dart';
import 'auth_interceptor.dart';

class DioClient {
  late final Dio dio;
  late final AuthInterceptor authInterceptor;

  DioClient() {
    dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // This adds the token handling and logging
    authInterceptor = AuthInterceptor(dio);
    dio.interceptors.add(authInterceptor);

    // REMOVED: The badCertificateCallback.
    // Because you use https://roadhero.online, security is handled automatically.
  }
}
