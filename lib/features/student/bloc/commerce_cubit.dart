import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../model/commerce.dart';
import '../repository/commerce_repository.dart';

class CheckoutState {
  const CheckoutState({
    this.order,
    this.paymentUri,
    this.busy = false,
    this.error,
  });
  final RemoteOrder? order;
  final Uri? paymentUri;
  final bool busy;
  final String? error;
}

class CheckoutCubit extends Cubit<CheckoutState> {
  CheckoutCubit(this._repository, this.courseId, {RemoteOrder? initial})
    : super(CheckoutState(order: initial));
  final CommerceRepository _repository;
  final String courseId;

  Future<void> begin() async {
    if (isClosed || state.busy || state.order != null) return;
    emit(const CheckoutState(busy: true));
    try {
      final pending = await _repository.pendingOrder(courseId);
      if (isClosed) return;
      if (pending != null) {
        emit(CheckoutState(order: pending));
        return;
      }
      final result = await _repository.checkout(courseId);
      if (!isClosed) {
        emit(CheckoutState(order: result.order, paymentUri: result.paymentUri));
      }
    } on ApiException catch (error) {
      if (!isClosed) {
        emit(CheckoutState(error: ApiFeedback.message(error)));
      }
    } on Object {
      if (!isClosed) {
        emit(
          const CheckoutState(
            error:
                'Checkout could not be confirmed. Check payment history before trying again.',
          ),
        );
      }
    }
  }

  Future<void> refresh() async {
    final previous = state;
    final order = previous.order;
    if (isClosed || previous.busy || order == null) return;
    emit(
      CheckoutState(order: order, paymentUri: previous.paymentUri, busy: true),
    );
    try {
      final fresh = await _repository.order(order.id);
      if (!isClosed) {
        emit(
          CheckoutState(
            order: fresh,
            paymentUri: fresh.status == OrderStatus.pending
                ? previous.paymentUri
                : null,
          ),
        );
      }
    } on ApiException catch (error) {
      if (!isClosed) {
        emit(
          CheckoutState(
            order: order,
            paymentUri: previous.paymentUri,
            error: ApiFeedback.message(error),
          ),
        );
      }
    } on Object {
      if (!isClosed) {
        emit(
          CheckoutState(
            order: order,
            paymentUri: previous.paymentUri,
            error: 'Unable to verify the latest order status.',
          ),
        );
      }
    }
  }
}

class CommerceActionState<T> {
  const CommerceActionState({this.result, this.busy = false, this.error});
  final T? result;
  final bool busy;
  final String? error;
}

class CommerceActionCubit<T> extends Cubit<CommerceActionState<T>> {
  CommerceActionCubit() : super(CommerceActionState<T>());
  Future<void> run(Future<T> Function() action) async {
    if (isClosed || state.busy) return;
    emit(CommerceActionState<T>(busy: true));
    try {
      final result = await action();
      if (!isClosed) emit(CommerceActionState<T>(result: result));
    } on ApiException catch (error) {
      if (!isClosed) {
        emit(CommerceActionState<T>(error: ApiFeedback.message(error)));
      }
    } on Object {
      if (!isClosed) {
        emit(
          CommerceActionState<T>(
            error: 'Unable to complete this request. Please retry.',
          ),
        );
      }
    }
  }
}
