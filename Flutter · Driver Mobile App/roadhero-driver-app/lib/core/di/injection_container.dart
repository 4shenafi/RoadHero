import 'package:get_it/get_it.dart';
import 'package:dio/dio.dart';
import '../api/dio_client.dart';
import '../api/auth_interceptor.dart';
import '../services/ai_mechanic_service.dart';
import '../services/connectivity_service.dart';
import '../../features/auth/data/datasources/auth_remote_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/home/data/datasources/home_remote_source.dart';
import '../../features/home/presentation/bloc/home_cubit.dart';
import '../../features/home/presentation/bloc/providers_cubit.dart';
import '../../features/home/presentation/bloc/request_cubit.dart';
import '../../features/home/presentation/bloc/provider_profile_cubit.dart';
import '../../features/support/data/datasources/support_remote_source.dart';
import '../../features/support/presentation/bloc/support_cubit.dart';

final sl = GetIt.instance;

Future<void> initDependencies() async {
  // ─── Core ──────────────────────────────────
  final dioClient = DioClient();
  sl.registerLazySingleton<Dio>(() => dioClient.dio);
  sl.registerLazySingleton<AuthInterceptor>(() => dioClient.authInterceptor);

  // ─── Services ──────────────────────────────
  sl.registerLazySingleton(() => AiMechanicService(sl<Dio>()));
  sl.registerLazySingleton(() => ConnectivityService());

  // ─── Auth ──────────────────────────────────
  sl.registerLazySingleton(() => AuthRemoteSource(sl<Dio>()));
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(sl<AuthRemoteSource>()),
  );
  sl.registerLazySingleton(() => AuthBloc(sl<AuthRepository>()));

  // ─── Home / Data ───────────────────────────
  sl.registerLazySingleton(() => HomeRemoteSource(sl<Dio>()));

  // ─── Support / Data ────────────────────────
  sl.registerLazySingleton(() => SupportRemoteSource(sl<Dio>()));

  // ─── Feature Cubits ────────────────────────
  sl.registerFactory(() => HomeCubit(sl<HomeRemoteSource>()));
  sl.registerFactory(() => ProvidersCubit(sl<HomeRemoteSource>()));
  sl.registerFactory(() => RequestCubit(sl<HomeRemoteSource>()));
  sl.registerFactory(() => ProviderProfileCubit(sl<HomeRemoteSource>()));
  sl.registerFactory(() => SupportCubit(sl<SupportRemoteSource>()));
  // TrackingCubit requires a requestId, so it's created inline where needed
}
