import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../../auth/model/auth_session.dart';
import '../repository/admin_user_repository.dart';

class AdminUserState {
  const AdminUserState({
    this.user,
    this.busy = false,
    this.error,
    this.saved = false,
    this.deleted = false,
    this.verified = false,
  });
  final AuthUser? user;
  final bool busy, saved, deleted, verified;
  final String? error;
}

class AdminUserCubit extends Cubit<AdminUserState> {
  AdminUserCubit(this._repository, this.actor, {AuthUser? target})
    : super(AdminUserState(user: target));
  final AdminUserRepository _repository;
  final AuthUser actor;

  Future<void> load(String id) => _run(() => _repository.detail(actor, id));
  Future<void> save({
    required String name,
    required String email,
    required String password,
    required AppRole role,
    AuthUser? target,
  }) => _run(
    () => target == null
        ? _repository.create(
            actor,
            name: name,
            email: email,
            password: password,
            role: role,
          )
        : _repository.update(
            actor,
            target,
            name: name == target.name ? null : name,
            role: role == target.role ? null : role,
          ),
    saved: true,
  );
  Future<void> toggle(AuthUser target) =>
      _run(() => _repository.update(actor, target, active: !target.isActive));
  Future<void> delete(AuthUser target) => _run(() async {
    await _repository.delete(actor, target);
    return target;
  }, deleted: true);

  Future<void> _run(
    Future<AuthUser> Function() operation, {
    bool saved = false,
    bool deleted = false,
  }) async {
    if (isClosed || state.busy) return;
    final old = state;
    emit(AdminUserState(user: old.user, busy: true, verified: old.verified));
    try {
      final result = await operation();
      if (!isClosed) {
        emit(
          AdminUserState(
            user: result,
            verified: true,
            saved: saved,
            deleted: deleted,
          ),
        );
      }
    } on Object catch (error) {
      if (!isClosed) {
        emit(
          AdminUserState(
            user: old.user,
            error: error is ApiException
                ? ApiFeedback.message(error)
                : 'Unable to complete this request. Please try again.',
          ),
        );
      }
    }
  }
}
