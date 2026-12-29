enum OrderStatus { pending, paid, failed, cancelled }

class RemoteOrder {
  const RemoteOrder({
    required this.id,
    required this.courseId,
    required this.courseTitle,
    required this.amount,
    required this.currency,
    required this.provider,
    required this.status,
    required this.createdAt,
    this.paidAt,
  });
  final String id, courseId, courseTitle, currency, provider;
  final num amount;
  final OrderStatus status;
  final DateTime createdAt;
  final DateTime? paidAt;
  factory RemoteOrder.fromJson(Map<String, dynamic> json) => RemoteOrder(
    id: json['id'] as String,
    courseId: json['courseId'] as String,
    courseTitle: json['courseTitle'] as String,
    amount: json['amount'] as num,
    currency: json['currency'] as String,
    provider: json['provider'] as String,
    status: switch (json['status']) {
      'pending' => OrderStatus.pending,
      'paid' => OrderStatus.paid,
      'failed' => OrderStatus.failed,
      'cancelled' => OrderStatus.cancelled,
      _ => throw const FormatException('Unknown order status'),
    },
    createdAt: DateTime.parse(json['createdAt'] as String),
    paidAt: json['paidAt'] == null
        ? null
        : DateTime.parse(json['paidAt'] as String),
  );
  String get amountLabel => '$currency $amount';
}

class CheckoutResult {
  const CheckoutResult(this.order, this.paymentUri);
  final RemoteOrder order;
  final Uri paymentUri;
}

class CertificateIdentity {
  const CertificateIdentity({
    required this.serial,
    required this.studentName,
    required this.courseTitle,
    required this.instructorName,
    required this.issuedAt,
  });
  final String serial, studentName, courseTitle, instructorName;
  final DateTime issuedAt;
  factory CertificateIdentity.fromJson(Map<String, dynamic> json) =>
      CertificateIdentity(
        serial: json['serial'] as String,
        studentName: json['studentName'] as String,
        courseTitle: json['courseTitle'] as String,
        instructorName: json['instructorName'] as String,
        issuedAt: DateTime.parse(json['issuedAt'] as String),
      );
}

class RemoteCertificate {
  const RemoteCertificate(this.id, this.courseId, this.identity, this.pdfUrl);
  final String id, courseId, pdfUrl;
  final CertificateIdentity identity;
  factory RemoteCertificate.fromJson(Map<String, dynamic> json) =>
      RemoteCertificate(
        json['id'] as String,
        json['courseId'] as String,
        CertificateIdentity.fromJson(json),
        json['pdfUrl'] as String,
      );
}
