import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import '../features/auth/bloc/auth_bloc.dart';
import '../features/admin/repository/admin_user_repository.dart';
import '../features/auth/data/auth_api.dart';
import '../features/auth/data/session_store.dart';
import '../features/auth/repository/auth_repository.dart';
import '../features/shared_account/repository/profile_repository.dart';
import '../features/shared_account/repository/session_management_repository.dart';
import '../features/student/repository/course_repository.dart';
import '../features/management/repository/management_repository.dart';
import '../features/management/repository/managed_quiz_repository.dart';
import '../features/management/repository/teaching_repository.dart';
import '../features/student/repository/commerce_repository.dart';
import '../features/student/repository/assessment_repository.dart';
import '../features/student/repository/student_activity_repository.dart';
import '../features/student/repository/learning_local_repository.dart';
import '../features/student/repository/learning_sync_service.dart';
import '../features/student/repository/media_download_repository.dart';
import '../networks/api_access.dart';
import '../networks/realtime/realtime_service.dart';
import '../features/discussion/repository/discussion_repository.dart';
import '../features/shared_account/repository/notification_repository.dart';
import '../features/shared_account/bloc/notification_badge_cubit.dart';
import '../features/shared_account/bloc/push_registration_cubit.dart';
import '../networks/dio/auth_interceptor.dart';
import '../networks/dio/dio.dart';

final locator = GetIt.instance;

void setupLocator() {
  locator
    ..registerLazySingleton(() => const FlutterSecureStorage())
    ..registerLazySingleton(
      () => SessionStore(
        locator(),
        onSessionEnded: (sessionId) {
          locator<RealtimeService>().stopIfSession(sessionId);
          locator<LearningSyncService>().stopIfSession(sessionId);
          locator<NotificationBadgeCubit>().stopIfSession(sessionId);
          locator<PushRegistrationCubit>().stopIfSession(sessionId);
          // Do not await a network worker while SessionStore's writer is held.
          // Its session guard revokes access immediately; cleanup then cancels and removes files.
          unawaited(
            locator<MediaDownloadRepository>()
                .purgeSession(sessionId)
                .catchError((Object _) {}),
          );
        },
      ),
    )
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
    ..registerLazySingleton(() => CourseRepository(locator()))
    ..registerLazySingleton(() => ManagementRepository(locator()))
    ..registerLazySingleton(() => ManagedQuizRepository(locator(), locator()))
    ..registerLazySingleton(() => AdminUserRepository(locator(), locator()))
    ..registerLazySingleton(() => TeachingRepository(locator()))
    ..registerLazySingleton(
      () => CommerceRepository(
        locator(),
        locator<ApiAccess>(instanceName: 'auth'),
      ),
    )
    ..registerLazySingleton(() => AssessmentRepository(locator()))
    ..registerLazySingleton(() => StudentActivityRepository(locator()))
    ..registerLazySingleton(() => LearningLocalRepository(locator(), locator()))
    ..registerLazySingleton(() => MediaDownloadRepository(locator(), locator()))
    ..registerLazySingleton(
      () => RealtimeService(locator(), locator()),
      dispose: (service) => service.dispose(),
    )
    ..registerLazySingleton(
      () => LearningSyncService(locator(), locator(), locator(), locator()),
      dispose: (service) => service.dispose(),
    )
    ..registerLazySingleton(() => DiscussionRepository(locator()))
    ..registerLazySingleton(() => NotificationRepository(locator()))
    ..registerLazySingleton(
      () => PushRegistrationCubit(locator(), locator()),
      dispose: (push) => push.close(),
    )
    ..registerLazySingleton(
      () => NotificationBadgeCubit(locator(), locator(), locator()),
      dispose: (badge) => badge.close(),
    )
    ..registerFactory(() => AuthBloc(locator()));
}
