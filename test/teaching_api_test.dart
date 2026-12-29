import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/features/management/bloc/curriculum_cubits.dart';
import 'package:learnora/features/management/model/teaching_content.dart';
import 'package:learnora/features/management/repository/teaching_repository.dart';
import 'package:learnora/networks/exception_handler/api_exception.dart';
import 'package:learnora/networks/api_access.dart';

class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final responses = <ResponseBody>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (requestStream != null) {
      await requestStream.drain<void>();
    }
    return responses.removeAt(0);
  }

  void ok(Object? data, {int status = 200, bool paged = false}) {
    responses.add(
      ResponseBody.fromString(
        status == 204
            ? ''
            : jsonEncode({
                'success': true,
                'data': data,
                if (paged) 'meta': {'page': 1, 'hasNext': false},
              }),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );
  }

  void fail(String code, String message, int status) {
    responses.add(
      ResponseBody.fromString(
        jsonEncode({
          'success': false,
          'error': {'code': code, 'message': message},
        }),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );
  }

  @override
  void close({bool force = false}) {}
}

const draft = LessonDraft(
  title: 'Reading material',
  type: TeachingContentType.article,
  preview: true,
  content: 'Read this.',
);

Map<String, Object?> lesson(String id, int position, {int rev = 1}) => {
  'id': id,
  'courseId': 'course1',
  'title': id,
  'type': 'article',
  'position': position,
  'rev': rev,
  'isPreview': true,
  'content': 'Read this.',
  'mediaId': null,
  'durationSeconds': null,
};

Map<String, Object?> media({String kind = 'video', String status = 'ready'}) =>
    {
      'id': 'file1',
      'kind': kind,
      'mimeType': kind == 'pdf' ? 'application/pdf' : 'video/mp4',
      'fileName': kind == 'pdf' ? 'lesson.pdf' : 'lesson.mp4',
      'sizeBytes': 12,
      'path': 'uploads/file1',
      'hlsStatus': status,
      'createdAt': '2026-12-29T00:00:00Z',
    };

void main() {
  late _Adapter adapter;
  late Dio dio;
  late TeachingRepository repo;
  setUp(() {
    adapter = _Adapter();
    dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter;
    repo = TeachingRepository(ApiAccess(dio));
  });
  tearDown(() => dio.close(force: true));

  test(
    'lesson list, create, detail, revision update, reorder and delete',
    () async {
      adapter.ok([lesson('b', 2), lesson('a', 1)]);
      expect((await repo.lessons('course1')).map((e) => e.id), ['a', 'b']);
      adapter.ok(lesson('c', 3), status: 201);
      expect((await repo.createLesson('course1', draft)).id, 'c');
      expect(adapter.requests.last.data, draft.toJson());
      adapter.ok(lesson('c', 3, rev: 7));
      final current = await repo.lesson('course1', 'c');
      adapter.ok(lesson('c', 3, rev: 8));
      expect((await repo.updateLesson(current, draft)).rev, 8);
      expect(adapter.requests.last.method, 'PATCH');
      expect(adapter.requests.last.data['rev'], 7);
      expect(adapter.requests.last.data['mediaId'], isNull);
      adapter.ok([lesson('b', 1), lesson('c', 2), lesson('a', 3)]);
      final reordered = await repo.reorder('course1', ['b', 'c', 'a']);
      expect(reordered.map((e) => e.id), ['b', 'c', 'a']);
      expect(adapter.requests.last.data, {
        'lessonIds': ['b', 'c', 'a'],
      });
      expect(adapter.requests.last.path, '/courses/course1/lessons/order');
      adapter.ok(null, status: 204);
      await repo.deleteLesson('c');
      expect(adapter.requests.last.method, 'DELETE');
      expect(adapter.requests.last.path, '/lessons/c');
    },
  );

  test(
    'failed reorder retains previous verified order and locks mutations',
    () async {
      final cubit = CurriculumCubit(repo, 'course1');
      addTearDown(cubit.close);
      adapter.ok([lesson('a', 1), lesson('b', 2)]);
      await cubit.refresh();
      adapter.ok([lesson('a', 1), lesson('b', 2)]);
      await cubit.move(0, 1);
      expect(cubit.state.lessons.map((e) => e.id), ['a', 'b']);
      expect(cubit.state.verified, isFalse);
      expect(cubit.state.error, isNotNull);
      await cubit.move(0, 1);
      expect(adapter.requests.length, 2);
    },
  );

  test('revision conflict blocks repeat save without reopening', () async {
    final cubit = LessonEditorCubit(repo, 'course1', 'a');
    addTearDown(cubit.close);
    adapter.ok(lesson('a', 1, rev: 7));
    await cubit.load();
    adapter.fail('REVISION_CONFLICT', 'Lesson has changed.', 409);
    await cubit.save(draft);
    expect(cubit.state.blocked, isTrue);
    expect(cubit.state.error, 'Lesson has changed.');
    await cubit.save(draft);
    expect(adapter.requests.length, 2);
  });

  test('media pagination, detail, reprocess and in-use deletion', () async {
    adapter.ok([media()], paged: true);
    expect((await repo.media(1)).items.single.id, 'file1');
    expect(adapter.requests.last.queryParameters, {'page': 1, 'limit': 20});
    adapter.ok(media());
    expect((await repo.mediaDetail('file1')).processing, isFalse);
    adapter.ok(media(status: 'processing'));
    expect((await repo.reprocess('file1')).processing, isTrue);
    expect(adapter.requests.last.path, '/media/file1/hls');
    adapter.fail('MEDIA_IN_USE', 'Media is in use.', 409);
    await expectLater(
      repo.deleteMedia('file1'),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'MEDIA_IN_USE'),
      ),
    );
    adapter.ok(null, status: 204);
    await repo.deleteMedia('file1');
    expect(adapter.requests.last.method, 'DELETE');
  });

  test(
    'upload uses multipart file and validates kind before sending',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'learnora-teaching-',
      );
      final file = File('${directory.path}${Platform.pathSeparator}lesson.pdf');
      await file.writeAsString('%PDF sample');
      addTearDown(() async {
        await file.delete();
        await directory.delete();
      });
      final selection = TeachingMediaFile(
        name: 'lesson.pdf',
        path: file.path,
        size: await file.length(),
      );
      await expectLater(
        repo.upload(
          selection,
          cancel: CancelToken(),
          requiredKind: MediaKind.video,
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.code,
            'code',
            'UNSUPPORTED_MEDIA',
          ),
        ),
      );
      expect(adapter.requests, isEmpty);
      final cancelled = CancelToken()..cancel();
      await expectLater(
        repo.upload(selection, cancel: cancelled),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'CANCELLED')),
      );
      expect(adapter.requests, isEmpty);
      adapter.ok(media(kind: 'pdf'), status: 201);
      final uploaded = await repo.upload(
        selection,
        cancel: CancelToken(),
        requiredKind: MediaKind.pdf,
      );
      expect(uploaded.kind, MediaKind.pdf);
      final request = adapter.requests.single;
      expect(request.path, '/media');
      expect(request.method, 'POST');
      final form = request.data as FormData;
      expect(form.files.single.key, 'file');
      expect(form.files.single.value.filename, 'lesson.pdf');
      expect(form.files.single.value.contentType.toString(), 'application/pdf');
    },
  );
}
