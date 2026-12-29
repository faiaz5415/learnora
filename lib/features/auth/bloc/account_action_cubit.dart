import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';

enum AccountActionStatus { idle, loading, success, failure }

final class AccountActionState {
  const AccountActionState(this.status, {this.error});
  final AccountActionStatus status;
  final ApiException? error;
  bool get isLoading => status == AccountActionStatus.loading;
}

/// Route-scoped, prevents duplicate writes and ignores results after disposal.
class AccountActionCubit extends Cubit<AccountActionState> {
  AccountActionCubit()
    : super(const AccountActionState(AccountActionStatus.idle));

  void clearFeedback() {
    if (!isClosed && !state.isLoading) {
      emit(const AccountActionState(AccountActionStatus.idle));
    }
  }

  Future<void> execute(Future<void> Function() action) async {
    if (state.isLoading || isClosed) return;
    emit(const AccountActionState(AccountActionStatus.loading));
    try {
      await action();
      if (!isClosed) {
        emit(const AccountActionState(AccountActionStatus.success));
      }
    } on ApiException catch (error) {
      if (!isClosed) {
        emit(AccountActionState(AccountActionStatus.failure, error: error));
      }
    } on Object {
      if (!isClosed) {
        emit(
          const AccountActionState(
            AccountActionStatus.failure,
            error: ApiException(
              code: 'UNKNOWN',
              message: 'Unable to complete the request. Please try again.',
            ),
          ),
        );
      }
    }
  }
}
