class Vehicle {
  const Vehicle({
    required this.id,
    required this.driverId,
    required this.placa,
    required this.marca,
    required this.modelo,
    this.anio,
    this.color,
    required this.isPrincipal,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String driverId;
  final String placa;
  final String marca;
  final String modelo;
  final int? anio;
  final String? color;
  final bool isPrincipal;
  final String createdAt;
  final String updatedAt;

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    return Vehicle(
      id: json['id'] as String? ?? '',
      driverId: json['driver_id'] as String? ?? '',
      placa: json['placa'] as String? ?? '',
      marca: json['marca'] as String? ?? '',
      modelo: json['modelo'] as String? ?? '',
      anio: _asInt(json['anio']),
      color: json['color'] as String?,
      isPrincipal: json['is_principal'] == true || json['is_principal'] == 'true',
      createdAt: json['created_at'] as String? ?? '',
      updatedAt: json['updated_at'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJsonCreate() {
    return {
      'placa': placa,
      'marca': marca,
      'modelo': modelo,
      if (anio != null) 'anio': anio,
      if (color != null) 'color': color,
      'is_principal': isPrincipal,
    };
  }

  static int? _asInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    return int.tryParse(value.toString());
  }
}
