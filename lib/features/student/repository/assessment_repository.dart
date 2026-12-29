import 'dart:io';

import 'package:dio/dio.dart';
import 'package:mime/mime.dart';

import '../../../networks/api_access.dart';
import '../../../networks/endpoints.dart';
import '../../../networks/exception_handler/api_exception.dart';
import '../model/remote_assessment.dart';

class AssessmentRepository {
  AssessmentRepository(this._api);
  final ApiAccess _api;
  Json _map(Object? data) => Map<String, dynamic>.from(data as Map);
  Future<List<T>> _list<T>(String path, T Function(Json) decode) =>
      _api.request(
        method: 'GET',
        path: path,
        decode: (data) => (data as List)
            .map((row) => decode(_map(row)))
            .toList(growable: false),
      );
  Future<List<RemoteQuiz>> quizzes(String courseId) =>
      _list(Endpoints.quizzes(courseId), RemoteQuiz.fromJson);
  Future<RemoteQuiz> quiz(String id) => _api.request(
    method: 'GET',
    path: Endpoints.quiz(id),
    decode: (data) => RemoteQuiz.fromJson(_map(data)),
  );
  Future<QuizAttempt> start(String id) => _api.request(
    method: 'POST',
    path: Endpoints.quizAttempts(id),
    decode: (data) {
      final result = QuizAttempt.fromJson(_map(data));
      if (result.quizId != id) throw const FormatException('Unexpected quiz');
      return result;
    },
  );
  QuizAttempt _attempt(Object? data, String id) {
    final result = QuizAttempt.fromJson(_map(data));
    if (result.id != id) throw const FormatException('Unexpected attempt');
    return result;
  }

  Future<QuizAttempt> attempt(String id) => _api.request(
    method: 'GET',
    path: Endpoints.attempt(id),
    decode: (data) => _attempt(data, id),
  );
  Json _answerBody(Map<String, List<int>> answers) => {
    'answers': [
      for (final entry in answers.entries)
        if (entry.value.isNotEmpty)
          {'questionId': entry.key, 'selected': entry.value},
    ],
  };
  Future<QuizAttempt> saveAnswers(String id, Map<String, List<int>> answers) =>
      _api.request(
        method: 'PUT',
        path: Endpoints.attemptAnswers(id),
        body: _answerBody(answers),
        decode: (data) => _attempt(data, id),
      );
  Future<QuizAttempt> submit(String id, Map<String, List<int>> answers) =>
      _api.request(
        method: 'POST',
        path: Endpoints.submitAttempt(id),
        body: _answerBody(answers),
        decode: (data) => _attempt(data, id),
      );

  Future<List<RemoteAssignment>> assignments(String courseId) =>
      _list(Endpoints.assignments(courseId), RemoteAssignment.fromJson);
  Future<RemoteAssignment> assignment(String id) => _api.request(
    method: 'GET',
    path: Endpoints.assignment(id),
    decode: (data) => RemoteAssignment.fromJson(_map(data)),
  );
  Future<RemoteSubmission> submitAssignment(
    String id, {
    required String text,
    AssignmentAttachment? attachment,
    void Function(int, int)? onProgress,
  }) async {
    if (text.trim().isEmpty && attachment == null) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'Enter an answer or attach a file.',
      );
    }
    MultipartFile? file;
    if (attachment != null) {
      try {
        final source = File(attachment.path);
        if (!await source.exists()) {
          throw const FileSystemException('File not found');
        }
        if (await source.length() != attachment.size) {
          throw const FileSystemException('File changed');
        }
        final mime = lookupMimeType(attachment.name);
        file = await MultipartFile.fromFile(
          attachment.path,
          filename: attachment.name,
          contentType: mime == null ? null : DioMediaType.parse(mime),
        );
      } on FileSystemException {
        throw const ApiException(
          code: 'FILE_UNAVAILABLE',
          message: 'The selected file is no longer available. Select it again.',
        );
      }
    }
    return _api.request(
      method: 'POST',
      path: Endpoints.submission(id),
      body: FormData.fromMap({
        if (text.trim().isNotEmpty) 'text': text.trim(),
        if (file != null) 'file': file,
      }),
      options: Options(
        sendTimeout: const Duration(minutes: 5),
        receiveTimeout: const Duration(minutes: 2),
      ),
      onSendProgress: onProgress,
      decode: (data) {
        final result = RemoteSubmission.fromJson(_map(data));
        if (result.assignmentId != id) {
          throw const FormatException('Unexpected submission');
        }
        return result;
      },
    );
  }
}
