class PaymentCreate {
  const PaymentCreate({
    required this.monto,
    required this.metodoPago,
    this.comprobanteUrl,
  });

  final double monto;
  final String metodoPago; // 'QR' | 'Efectivo'
  final String? comprobanteUrl;

  Map<String, dynamic> toJson() {
    return {
      'monto': monto,
      'metodo_pago': metodoPago,
      if (comprobanteUrl != null) 'comprobante_url': comprobanteUrl,
    };
  }
}

class PaymentResponse {
  const PaymentResponse({required this.id, required this.message});

  final String id;
  final String message;

  factory PaymentResponse.fromJson(Map<String, dynamic> json) {
    return PaymentResponse(
      id: json['id'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }
}

class RatingResponse {
  const RatingResponse({
    required this.id,
    required this.requestId,
    required this.mechanicId,
    required this.puntuacion,
    this.comment,
  });

  final String id;
  final String requestId;
  final String mechanicId;
  final double puntuacion;
  final String? comment;

  factory RatingResponse.fromJson(Map<String, dynamic> json) {
    double asDouble(dynamic v) {
      if (v == null) return 0.0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0.0;
    }

    return RatingResponse(
      id: json['id'] as String? ?? '',
      requestId: json['request_id'] as String? ?? '',
      mechanicId: json['mechanic_id'] as String? ?? '',
      puntuacion: asDouble(json['puntuacion']),
      comment: json['comment'] as String?,
    );
  }
}
