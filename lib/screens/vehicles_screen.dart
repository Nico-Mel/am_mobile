import 'package:flutter/material.dart';

import '../models/vehicle.dart';
import '../services/api_service.dart';

class VehiclesScreen extends StatefulWidget {
  const VehiclesScreen({super.key});

  @override
  State<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends State<VehiclesScreen> {
  final ApiService _api = ApiService();
  late Future<List<Vehicle>> _vehiculosFuture;

  @override
  void initState() {
    super.initState();
    _vehiculosFuture = _api.getVehiculos();
  }

  Future<void> _refresh() async {
    setState(() {
      _vehiculosFuture = _api.getVehiculos();
    });
    await _vehiculosFuture;
  }

  Widget _vehicleCard(Vehicle v) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.06),
            blurRadius: 12,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    v.placa,
                    style: const TextStyle(
                      color: Color(0xFF1F3A5F),
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${v.marca} ${v.modelo}',
                    style: const TextStyle(color: Color(0xFF4B5563)),
                  ),
                  if (v.color case final color?) ...[
                    const SizedBox(height: 6),
                    Text('Color: $color', style: const TextStyle(color: Color(0xFF6B7280))),
                  ],
                ],
              ),
            ),
            ElevatedButton(
              onPressed: () => _showVehicleForm(vehicle: v),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1F3A5F),
                foregroundColor: Colors.white,
              ),
              child: const Text('Editar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showVehicleForm({Vehicle? vehicle}) async {
    final placaCtl = TextEditingController(text: vehicle?.placa ?? '');
    final marcaCtl = TextEditingController(text: vehicle?.marca ?? '');
    final modeloCtl = TextEditingController(text: vehicle?.modelo ?? '');
    final colorCtl = TextEditingController(text: vehicle?.color ?? '');
    final anioCtl = TextEditingController(text: vehicle?.anio?.toString() ?? '');

    final formKey = GlobalKey<FormState>();

    final result = await showModalBottomSheet<bool>(
      isScrollControlled: true,
      context: context,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      vehicle == null ? 'Agregar Vehículo' : 'Editar Vehículo',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF1F3A5F)),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: placaCtl,
                      decoration: const InputDecoration(labelText: 'Placa'),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: marcaCtl,
                      decoration: const InputDecoration(labelText: 'Marca'),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: modeloCtl,
                      decoration: const InputDecoration(labelText: 'Modelo'),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: colorCtl,
                      decoration: const InputDecoration(labelText: 'Color'),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: anioCtl,
                      decoration: const InputDecoration(labelText: 'Año'),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: const Text('Cancelar'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1F3A5F)),
                          onPressed: () async {
                            if (!formKey.currentState!.validate()) return;

                            try {
                              final placa = placaCtl.text.trim();
                              final marca = marcaCtl.text.trim();
                              final modelo = modeloCtl.text.trim();
                              final color = colorCtl.text.trim().isEmpty ? null : colorCtl.text.trim();
                              final anio = anioCtl.text.trim().isEmpty ? null : int.tryParse(anioCtl.text.trim());

                              if (vehicle == null) {
                                await _api.addVehiculo(
                                  placa: placa,
                                  marca: marca,
                                  modelo: modelo,
                                  anio: anio,
                                  color: color,
                                );
                              } else {
                                final changes = <String, dynamic>{
                                  'placa': placa,
                                  'marca': marca,
                                  'modelo': modelo,
                                  ...(anio != null ? {'anio': anio} : {}),
                                  ...(color != null ? {'color': color} : {}),
                                };
                                await _api.updateVehiculo(vehicle.id, changes);
                              }

                              if (!mounted) return;
                              // ignore: use_build_context_synchronously
                              Navigator.of(context).pop(true);
                            } catch (e) {
                              // Show simple error
                              if (!mounted) return;
                              // ignore: use_build_context_synchronously
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
                            }
                          },
                          child: const Text('Guardar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    if (result == true) {
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1F3A5F),
        foregroundColor: Colors.white,
        title: const Text('Mis Vehículos', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Vehicle>>(
          future: _vehiculosFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Text(
                      snapshot.error.toString().replaceFirst('Exception: ', ''),
                      style: const TextStyle(color: Color(0xFFDC2626)),
                    ),
                  ),
                ],
              );
            }

            final vehiculos = snapshot.data ?? <Vehicle>[];
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                if (vehiculos.isEmpty) ...[
                  const SizedBox(height: 40),
                  const Center(child: Text('No tienes vehículos registrados.', style: TextStyle(color: Color(0xFF6B7280), fontSize: 15))),
                ],
                ...vehiculos.map(_vehicleCard),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showVehicleForm(),
        backgroundColor: const Color(0xFF1F3A5F),
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}
