import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../model/remote_assessment.dart';
import '../repository/assessment_repository.dart';

class LiveAssignmentState {
  const LiveAssignmentState({
    this.assignment,
    this.busy = false,
    this.uploading = false,
    this.verified = false,
    this.progress,
    this.error,
    this.notice,
  });
  final RemoteAssignment? assignment;
  final bool busy, uploading, verified;
  final double? progress;
  final String? error, notice;
}

class LiveAssignmentCubit extends Cubit<LiveAssignmentState> {
  LiveAssignmentCubit(this._repository, this.id)
    : super(const LiveAssignmentState());
  final AssessmentRepository _repository;
  final String id;

  void _update(LiveAssignmentState next) {
    if (!isClosed) emit(next);
  }

  Future<void> load() async {
    if (isClosed || state.busy) return;
    final previous = state.assignment;
    _update(LiveAssignmentState(assignment: previous, busy: true));
    try {
      _update(
        LiveAssignmentState(
          assignment: await _repository.assignment(id),
          verified: true,
        ),
      );
    } on ApiException catch (e) {
      _update(
        LiveAssignmentState(
          assignment: previous,
          error: ApiFeedback.message(e),
        ),
      );
    } on Object {
      _update(
        LiveAssignmentState(
          assignment: previous,
          error: 'Unable to load the assignment. Please retry.',
        ),
      );
    }
  }

  Future<void> submit(String text, AssignmentAttachment? file) async {
    final assignment = state.assignment;
    if (isClosed ||
        state.busy ||
        !state.verified ||
        assignment == null ||
        assignment.submission?.graded == true) {
      return;
    }
    _update(
      LiveAssignmentState(
        assignment: assignment,
        busy: true,
        uploading: true,
        verified: true,
      ),
    );
    try {
      final result = await _repository.submitAssignment(
        id,
        text: text,
        attachment: file,
        onProgress: (sent, total) {
          if (total > 0 && state.uploading) {
            _update(
              LiveAssignmentState(
                assignment: assignment,
                busy: true,
                verified: true,
                uploading: true,
                progress: (sent / total).clamp(0.0, 1.0).toDouble(),
              ),
            );
          }
        },
      );
      _update(
        LiveAssignmentState(
          assignment: assignment.withSubmission(result),
          verified: true,
          notice: 'Assignment submitted.',
        ),
      );
    } on ApiException catch (e) {
      _update(
        LiveAssignmentState(
          assignment: assignment,
          verified:
              ![
                'ALREADY_GRADED',
                'TIMEOUT',
                'NETWORK_ERROR',
                'INVALID_RESPONSE',
              ].contains(e.code) &&
              (e.statusCode ?? 0) < 500,
          error: ApiFeedback.message(e),
        ),
      );
    } on Object {
      _update(
        LiveAssignmentState(
          assignment: assignment,
          verified: false,
          error:
              'Submission was not confirmed. Check the status before retrying.',
        ),
      );
    }
  }
}
