import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/features/student/bloc/commerce_cubit.dart';
import 'package:learnora/features/student/model/commerce.dart';
import 'package:learnora/features/student/repository/commerce_repository.dart';
import 'package:learnora/networks/api_access.dart';
import 'package:learnora/networks/exception_handler/api_exception.dart';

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
    return responses.removeAt(0);
  }

  void json(Object? data, {int status = 200, bool paged = false}) {
    responses.add(
      ResponseBody.fromString(
        jsonEncode({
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

  @override
  void close({bool force = false}) {}
}

Map<String, Object?> order({String status = 'pending'}) => {
  'id': 'order1',
  'courseId': 'course1',
  'courseTitle': 'Course',
  'amount': 1200,
  'currency': 'BDT',
  'provider': 'mock',
  'status': status,
  'createdAt': '2026-12-29T00:00:00Z',
  'paidAt': null,
};

Map<String, Object?> certificate() => {
  'id': 'cert1',
  'serial': 'serial1',
  'courseId': 'course1',
  'courseTitle': 'Course',
  'studentName': 'Student',
  'instructorName': 'Teacher',
  'issuedAt': '2026-12-29T00:00:00Z',
  'pdfUrl': '/api/v1/certificates/cert1/pdf?token=test',
};

void main() {
  late Dio dio;
  late _Adapter adapter;
  late CommerceRepository repo;
  setUp(() {
    adapter = _Adapter();
    dio = Dio(
      BaseOptions(baseUrl: 'https://jobs-task-api.bornocode.com/api/v1'),
    )..httpClientAdapter = adapter;
    repo = CommerceRepository(ApiAccess(dio), ApiAccess(dio));
  });
  tearDown(() => dio.close(force: true));

  test(
    'checkout checks history, creates once and confirms order via GET',
    () async {
      adapter.json([], paged: true);
      adapter.json({
        'order': order(),
        'paymentUrl': 'https://example.test/payment',
      }, status: 201);
      final cubit = CheckoutCubit(repo, 'course1');
      await cubit.begin();
      expect(cubit.state.order!.status, OrderStatus.pending);
      expect(cubit.state.paymentUri!.scheme, 'https');
      await cubit.begin();
      expect(adapter.requests.map((r) => r.method), ['GET', 'POST']);
      expect(adapter.requests.last.path, '/courses/course1/checkout');
      adapter.json(order(status: 'paid'));
      await cubit.refresh();
      expect(adapter.requests.last.path, '/orders/order1');
      expect(cubit.state.order!.status, OrderStatus.paid);
      expect(cubit.state.paymentUri, isNull);
      await cubit.close();
    },
  );

  test('existing pending order prevents duplicate checkout', () async {
    adapter.json([order()], paged: true);
    final cubit = CheckoutCubit(repo, 'course1');
    await cubit.begin();
    expect(cubit.state.order!.id, 'order1');
    expect(cubit.state.paymentUri, isNull);
    expect(adapter.requests.single.method, 'GET');
    await cubit.close();
  });

  test('invalid payment URL is rejected', () async {
    adapter.json({
      'order': order(),
      'paymentUrl': 'http://example.test/payment',
    }, status: 201);
    await expectLater(repo.checkout('course1'), throwsA(isA<ApiException>()));
  });

  test('certificate list, claim, public verify and signed PDF', () async {
    adapter.json([certificate()], paged: true);
    final cert = (await repo.certificates(1)).items.single;
    expect(adapter.requests.last.path, '/me/certificates');
    adapter.json(certificate());
    expect((await repo.claim('course1')).id, cert.id);
    expect(adapter.requests.last.path, '/courses/course1/certificate');
    expect(adapter.requests.last.method, 'POST');
    adapter.json(certificate());
    expect((await repo.verify('serial1')).serial, 'serial1');
    expect(adapter.requests.last.path, '/certificates/verify/serial1');
    adapter.responses.add(
      ResponseBody.fromBytes(
        utf8.encode('%PDF-1.7'),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/pdf'],
        },
      ),
    );
    final pdf = await repo.pdf(cert, CancelToken());
    expect(utf8.decode(pdf), '%PDF-1.7');
    expect(adapter.requests.last.uri.path, '/api/v1/certificates/cert1/pdf');
    expect(adapter.requests.last.headers['Authorization'], isNull);
  });

  test('signed PDF expiration keeps server error code', () async {
    final cert = RemoteCertificate.fromJson(certificate());
    adapter.responses.add(
      ResponseBody.fromString(
        jsonEncode({
          'success': false,
          'error': {'code': 'MEDIA_URL_EXPIRED', 'message': 'Expired'},
        }),
        401,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );
    await expectLater(
      repo.pdf(cert, CancelToken()),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'MEDIA_URL_EXPIRED'),
      ),
    );
  });
}
