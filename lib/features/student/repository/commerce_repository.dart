import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../networks/api_access.dart';
import '../../../networks/endpoints.dart';
import '../../../networks/exception_handler/api_exception.dart';
import '../model/activity_page.dart';
import '../model/commerce.dart';

class CommerceRepository {
  CommerceRepository(this._api, this._public);
  final ApiAccess _api, _public;

  Map<String, dynamic> _map(Object? data) =>
      Map<String, dynamic>.from(data as Map);

  Future<ActivityPage<T>> _page<T>(
    String path,
    int page,
    T Function(Map<String, dynamic>) decode,
  ) => _api.request(
    method: 'GET',
    path: path,
    query: {'page': page, 'limit': 20},
    decode: (_) => throw const FormatException('Missing pagination'),
    decodeWithMeta: (data, meta) => ActivityPage.fromJson(data, meta, decode),
  );

  Future<ActivityPage<RemoteOrder>> orders(int page) =>
      _page(Endpoints.myOrders, page, RemoteOrder.fromJson);

  Future<RemoteOrder> order(String id) => _api.request(
    method: 'GET',
    path: Endpoints.order(id),
    decode: (data) {
      final order = RemoteOrder.fromJson(_map(data));
      if (order.id != id) throw const FormatException('Order mismatch');
      return order;
    },
  );

  // Check history before every checkout, including after a lost POST response.
  Future<RemoteOrder?> pendingOrder(String courseId) async {
    for (var page = 1; page <= 100; page++) {
      final result = await orders(page);
      for (final order in result.items) {
        if (order.courseId == courseId && order.status == OrderStatus.pending) {
          return order;
        }
      }
      if (!result.hasNext) return null;
      if (result.page != page) break;
    }
    throw const ApiException(
      code: 'ORDER_CHECK_FAILED',
      message: 'Unable to check all existing orders. Please contact support.',
    );
  }

  Future<CheckoutResult> checkout(String courseId) => _api.request(
    method: 'POST',
    path: Endpoints.checkout(courseId),
    decode: (data) {
      final json = _map(data);
      final order = RemoteOrder.fromJson(_map(json['order']));
      if (order.courseId != courseId) {
        throw const FormatException('Course mismatch');
      }
      final paymentUrl = json['paymentUrl'] as String;
      if (paymentUrl.trim().isEmpty) {
        throw const FormatException('Missing payment URL');
      }
      final uri = Uri.parse('${Endpoints.baseUrl}/').resolve(paymentUrl);
      if (uri.scheme != 'https' ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty) {
        throw const FormatException('Invalid payment URL');
      }
      return CheckoutResult(order, uri);
    },
  );

  Future<ActivityPage<RemoteCertificate>> certificates(int page) =>
      _page(Endpoints.myCertificates, page, RemoteCertificate.fromJson);

  Future<RemoteCertificate> claim(String courseId) => _api.request(
    method: 'POST',
    path: Endpoints.certificate(courseId),
    decode: (data) {
      final result = RemoteCertificate.fromJson(_map(data));
      if (result.courseId != courseId) {
        throw const FormatException('Course mismatch');
      }
      return result;
    },
  );

  Future<CertificateIdentity> verify(String serial) => _public.request(
    method: 'GET',
    path: Endpoints.verifyCertificate(serial),
    decode: (data) {
      final result = CertificateIdentity.fromJson(_map(data));
      if (result.serial != serial) {
        throw const FormatException('Serial mismatch');
      }
      return result;
    },
  );

  // Signed PDF URLs use the unauthenticated API client and never carry a bearer.
  Future<Uint8List> pdf(
    RemoteCertificate certificate,
    CancelToken cancel,
  ) async {
    final base = Uri.parse('${Endpoints.baseUrl}/');
    final uri = base.resolve(certificate.pdfUrl);
    final expected = Uri.parse(
      '${Endpoints.baseUrl}${Endpoints.certificatePdf(certificate.id)}',
    );
    if (uri.scheme != 'https' ||
        uri.origin != expected.origin ||
        uri.path != expected.path ||
        uri.userInfo.isNotEmpty) {
      throw const ApiException(
        code: 'INVALID_RESPONSE',
        message: 'Invalid certificate PDF URL.',
      );
    }
    const maxBytes = 15 * 1024 * 1024;
    try {
      final response = await _public.dio.get<List<int>>(
        uri.toString(),
        options: Options(
          responseType: ResponseType.bytes,
          headers: {'Accept': 'application/pdf'},
          followRedirects: false,
        ),
        cancelToken: cancel,
        onReceiveProgress: (received, total) {
          if (received > maxBytes || total > maxBytes) {
            cancel.cancel('PDF too large');
          }
        },
      );
      final bytes = response.data;
      if (bytes == null ||
          bytes.length < 5 ||
          bytes.length > maxBytes ||
          String.fromCharCodes(bytes.take(5)) != '%PDF-') {
        throw const ApiException(
          code: 'INVALID_RESPONSE',
          message: 'Invalid certificate PDF.',
        );
      }
      return Uint8List.fromList(bytes);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}
