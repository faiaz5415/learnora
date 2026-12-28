import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import '../features/auth/bloc/auth_bloc.dart';
import '../features/auth/data/auth_api.dart';
import '../features/auth/data/session_store.dart';
import '../features/auth/repository/auth_repository.dart';
import '../features/shared_account/repository/profile_repository.dart';
import '../features/shared_account/repository/session_management_repository.dart';
import '../networks/api_access.dart';
import '../networks/dio/auth_interceptor.dart';
import '../networks/dio/dio.dart';

final locator = GetIt.instance;

void setupLocator() {
  locator
    ..registerLazySingleton(() => const FlutterSecureStorage())
    ..registerLazySingleton(() => SessionStore(locator()))
    // Dedicated non-intercepted client avoids recursive refresh.
    ..registerLazySingleton(
      () => ApiAccess(DioClient.create()),
      instanceName: 'auth',
    )
    ..registerLazySingleton(
      () => AuthApi(locator<ApiAccess>(instanceName: 'auth')),
    )
    ..registerLazySingleton(() => AuthRepository(locator(), locator()))
    ..registerLazySingleton<ApiAccess>(() {
      final dio = DioClient.create();
      dio.interceptors.add(AuthInterceptor(dio, locator(), locator()));
      return ApiAccess(dio);
    })
    ..registerLazySingleton(() => ProfileRepository(locator(), locator()))
    ..registerLazySingleton(
      () => SessionManagementRepository(locator(), locator()),
    )
    ..registerFactory(() => AuthBloc(locator()));
}
