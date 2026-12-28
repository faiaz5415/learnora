import 'dart:async';

import 'package:dio/dio.dart';

import '../../features/auth/data/session_store.dart';
import '../../features/auth/repository/auth_repository.dart';
import '../endpoints.dart';
import '../exception_handler/api_exception.dart';

/// Never use this client for external checkout URLs or signed media.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._dio, this._store, this._repository);
  final Dio _dio;
  final SessionStore _store;
  final AuthRepository _repository;

  static const _sessionKey = 'learnora.sessionId';
  static const _retriedKey = 'learnora.authRetried';

  bool _trusted(RequestOptions options) {
    final base = Uri.parse(Endpoints.baseUrl);
    final prefix = base.path.endsWith('/') ? base.path : '${base.path}/';
    final uri = options.uri;
    return uri.scheme == base.scheme &&
        uri.host == base.host &&
        uri.port == base.port &&
        uri.path.startsWith(prefix);
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!_trusted(options)) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: const ApiException(
            code: 'UNTRUSTED_ORIGIN',
            message: 'Invalid API destination.',
          ),
        ),
      );
      return;
    }
    final session = _store.current;
    if (session == null ||
        (options.extra[_sessionKey] != null &&
            options.extra[_sessionKey] != session.sessionId)) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: const ApiException(
            code: 'TOKEN_MISSING',
            message: 'Please sign in again.',
          ),
        ),
      );
      return;
    }
    options.followRedirects = false;
    options.headers['Authorization'] = 'Bearer ${session.accessToken}';
    options.extra[_sessionKey] = session.sessionId;
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;
    final sessionId = request.extra[_sessionKey];
    final failure = ApiException.fromDio(err);
    final current = _store.current;
    if (!_trusted(request) ||
        current == null ||
        sessionId != current.sessionId) {
      handler.next(err);
      return;
    }
    if (AuthRepository.sessionInvalidCodes.contains(failure.code)) {
      try {
        await _store.invalidateIfCurrent(current.sessionId, failure.message);
      } on Object {
        /* The in-memory session has already been invalidated. */
      }
      handler.next(err);
      return;
    }
    if (failure.code != 'TOKEN_EXPIRED' || request.extra[_retriedKey] == true) {
      handler.next(err);
      return;
    }

    // Refresh even when a multipart/stream body cannot safely be replayed.
    // That operation must be explicitly rebuilt and retried by its caller.
    try {
      final usedToken = request.headers['Authorization'];
      final session = usedToken == 'Bearer ${current.accessToken}'
          ? await _repository.refresh()
          : current;
      if (_store.current?.sessionId != session.sessionId) {
        handler.next(err);
        return;
      }
      if (request.data is FormData || request.data is Stream) {
        handler.reject(
          DioException(
            requestOptions: request,
            error: const ApiException(
              code: 'RETRY_UPLOAD',
              message: 'Session renewed. Please retry the upload.',
            ),
          ),
        );
        return;
      }
      final response = await _dio.fetch<dynamic>(
        request.copyWith(
          headers: {
            ...request.headers,
            'Authorization': 'Bearer ${session.accessToken}',
          },
          extra: {...request.extra, _retriedKey: true},
        ),
      );
      handler.resolve(response);
    } on DioException catch (error) {
      handler.reject(error);
    } on ApiException catch (error) {
      handler.reject(DioException(requestOptions: request, error: error));
    } on Object {
      handler.next(err);
    }
  }
}
