class ServiceRequest {
  const ServiceRequest({
    required this.id,
    required this.driverId,
    required this.vehicleId,
    required this.mechanicId,
    required this.categoryId,
    required this.estado,
    required this.descripcionText,
    required this.secundaryProblem,
    required this.latitud,
    required this.longitud,
    required this.fotoUrl,
    required this.iaParteAfectada,
    required this.costoEstimado,
    required this.costoFinal,
    required this.accDate,
    required this.compDate,
    required this.updatedAt,
    this.driverNombre,
    this.vehiculoPlaca,
    this.mechanicNombre,
    this.mechanicAvgRating,
    this.workshopQrPagoUrl,
    this.categoriaNombre,
    this.iaTipoDanio,
    this.iaConfianza,
    this.createdAt,
  });

  final String id;
  final String driverId;
  final String? driverNombre;
  final String vehicleId;
  final String? vehiculoPlaca;
  final String? mechanicNombre;
  final double? mechanicAvgRating;
  final String? workshopQrPagoUrl;
  final String? categoriaNombre;
  final String? mechanicId;
  final String? categoryId;
  final String estado;
  final String descripcionText;
  final String? secundaryProblem;
  final double latitud;
  final double longitud;
  final String? fotoUrl;
  final String? iaTipoDanio;
  final String? iaParteAfectada;
  final double? iaConfianza;
  final double? costoEstimado;
  final double? costoFinal;
  final String? accDate;
  final String? compDate;
  final String? createdAt;
  final String updatedAt;

  factory ServiceRequest.fromJson(Map<String, dynamic> json) {
    return ServiceRequest(
      id: json['id'] as String? ?? '',
      driverId: json['driver_id'] as String? ?? '',
      driverNombre: json['driver_nombre'] as String?,
      vehicleId: json['vehicle_id'] as String? ?? '',
      vehiculoPlaca: json['vehiculo_placa'] as String?,
      mechanicNombre: json['mechanic_nombre'] as String?,
      mechanicAvgRating: _asDouble(json['mechanic_avg_rating']),
      workshopQrPagoUrl: json['workshop_qr_pago_url'] as String?,
      categoriaNombre: json['categoria_nombre'] as String?,
      mechanicId: json['mechanic_id'] as String?,
      categoryId: json['category_id'] as String?,
      estado: json['estado'] as String? ?? '',
      descripcionText: json['descripcion_text'] as String? ?? '',
      secundaryProblem: json['secundary_problem'] as String?,
      latitud: _asDouble(json['latitud']) ?? 0,
      longitud: _asDouble(json['longitud']) ?? 0,
      fotoUrl: json['foto_url'] as String?,
      iaTipoDanio: json['ia_tipo_danio'] as String?,
      iaParteAfectada: json['ia_parte_afectada'] as String?,
      iaConfianza: _asDouble(json['ia_confianza']),
      costoEstimado: _asDouble(json['costo_estimado']),
      costoFinal: _asDouble(json['costo_final']),
      accDate: json['acc_date'] as String?,
      compDate: json['comp_date'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String? ?? '',
    );
  }

  static double? _asDouble(dynamic value) {
    if (value == null) {
      return null;
    }
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value.toString());
  }
}
