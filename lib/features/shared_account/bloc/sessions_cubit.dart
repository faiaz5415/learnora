import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../model/account_session.dart';
import '../repository/session_management_repository.dart';

final class SessionsState {
  const SessionsState({
    this.devices,
    this.isBusy = false,
    this.error,
    this.notice,
  });

  // null means the initial list has not loaded; [] is a confirmed empty list.
  final List<AccountSession>? devices;
  final bool isBusy;
  final ApiException? error;
  final String? notice;
}

class SessionsCubit extends Cubit<SessionsState> {
  SessionsCubit(this._repository, this._userId) : super(const SessionsState());
  final SessionManagementRepository _repository;
  final String _userId;

  Future<void> load() => _run(() async {
    final devices = await _repository.list(_userId);
    return SessionsState(devices: devices);
  });

  Future<void> revoke(AccountSession device) => _run(() async {
    await _repository.revoke(_userId, device);
    return SessionsState(
      devices: state.devices?.where((item) => item.id != device.id).toList(),
      notice: device.isCurrent ? null : 'Device signed out.',
    );
  });

  Future<void> logoutAll() => _run(() async {
    await _repository.logoutAll(_userId);
    return const SessionsState(devices: []);
  });

  Future<void> _run(Future<SessionsState> Function() action) async {
    if (isClosed || state.isBusy) return;
    final existing = state.devices;
    emit(SessionsState(devices: existing, isBusy: true));
    try {
      final result = await action();
      if (!isClosed) emit(result);
    } on ApiException catch (error) {
      if (!isClosed) emit(SessionsState(devices: existing, error: error));
    } on Object {
      if (!isClosed) {
        emit(
          SessionsState(
            devices: existing,
            error: const ApiException(
              code: 'UNKNOWN',
              message: 'Unable to complete the request. Please try again.',
            ),
          ),
        );
      }
    }
  }
}
