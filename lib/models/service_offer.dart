class ServiceOffer {
  const ServiceOffer({
    required this.id,
    required this.requestId,
    required this.mechanicId,
    this.mechanicNombre,
    this.mechanicAvgRating,
    required this.precioOfertado,
    this.tiempoLlegadaMinutos,
    this.estado,
    this.createdAt,
  });

  final String id;
  final String requestId;
  final String mechanicId;
  final String? mechanicNombre;
  final double? mechanicAvgRating;
  final double precioOfertado;
  final int? tiempoLlegadaMinutos;
  final String? estado;
  final String? createdAt;

  factory ServiceOffer.fromJson(Map<String, dynamic> json) {
    double asDouble(dynamic v) {
      if (v == null) return 0.0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0.0;
    }

    return ServiceOffer(
      id: json['id'] as String? ?? '',
      requestId: json['request_id'] as String? ?? '',
      mechanicId: json['mechanic_id'] as String? ?? '',
      mechanicNombre: json['mechanic_nombre'] as String?,
      mechanicAvgRating: json['mechanic_avg_rating'] == null ? null : asDouble(json['mechanic_avg_rating']),
      precioOfertado: asDouble(json['precio_ofertado']),
      tiempoLlegadaMinutos: json['tiempo_llegada_minutos'] is int ? json['tiempo_llegada_minutos'] as int : (json['tiempo_llegada_minutos'] == null ? null : int.tryParse(json['tiempo_llegada_minutos'].toString())),
      estado: json['estado'] as String?,
      createdAt: json['created_at'] as String?,
    );
  }
}
