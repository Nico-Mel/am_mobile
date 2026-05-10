import 'package:flutter/material.dart';

import '../models/service_request.dart';
import '../services/api_service.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  final ApiService _api = ApiService();
  late Future<List<ServiceRequest>> _requestsFuture;

  @override
  void initState() {
    super.initState();
    _requestsFuture = _api.getMisAuxilios();
  }

  Future<void> _refresh() async {
    setState(() {
      _requestsFuture = _api.getMisAuxilios();
    });
    await _requestsFuture;
  }

  Widget _paymentCard(ServiceRequest req) {
    final bool completed = (req.costoFinal != null && req.costoFinal! > 0) || req.estado.toLowerCase().contains('complet');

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      req.vehiculoPlaca ?? 'Vehículo',
                      style: const TextStyle(color: Color(0xFF1F3A5F), fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      req.categoriaNombre ?? req.iaTipoDanio ?? 'Servicio',
                      style: const TextStyle(color: Color(0xFF6B7280)),
                    ),
                  ],
                ),
                Chip(
                  label: Text(completed ? 'Completado' : 'Pendiente'),
                  backgroundColor: completed ? const Color(0xFFD1FAE5) : const Color(0xFFFFF7ED),
                  labelStyle: TextStyle(color: completed ? const Color(0xFF065F46) : const Color(0xFF92400E)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text('Costo base: Bs ${req.costoEstimado?.toStringAsFixed(2) ?? '0.00'}', style: const TextStyle(color: Color(0xFF374151))),
                Text('Costo final: Bs ${req.costoFinal?.toStringAsFixed(2) ?? '-'}', style: const TextStyle(color: Color(0xFF374151), fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 8),
            if ((req.descripcionText).trim().isNotEmpty)
              Text(req.descripcionText, style: const TextStyle(color: Color(0xFF6B7280))),
            if (!completed) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
                  label: const Text('Pagar con QR', style: TextStyle(color: Colors.white, fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1F3A5F),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () => _showPaymentModal(req), // Llama al modal
                ),
              ),
            ],
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showPaymentModal(ServiceRequest req) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Escanea para Pagar',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF1F3A5F), fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Monto total:', style: TextStyle(color: Colors.grey)),
            Text(
              'Bs ${req.costoFinal?.toStringAsFixed(2) ?? req.costoEstimado?.toStringAsFixed(2) ?? '0.00'}',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Color(0xFF1F3A5F)),
            ),
            const SizedBox(height: 20),
            // El contenedor del QR
            Container(
              width: 220,
              height: 220,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE5E7EB), width: 2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  'AQUI_PON_TU_URL_DE_AWS.png', // <--- ¡CAMBIA ESTO POR TU LINK REAL!
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const Center(child: CircularProgressIndicator());
                  },
                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: Icon(Icons.broken_image, size: 50, color: Colors.grey),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Una vez realizada la transferencia, presiona confirmar.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey, fontSize: 16)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1F3A5F),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Navigator.pop(context); // Cierra el QR
              _showRatingModal(req); // ¡Abre el de las estrellitas!
            },
            child: const Text('Confirmar Pago', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
  void _showRatingModal(ServiceRequest req) {
    int estrellas = 5;
    final TextEditingController comentarioController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false, // Obliga a calificar
      builder: (context) => StatefulBuilder(
        builder: (context, setStateModal) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('¡Pago Exitoso!', textAlign: TextAlign.center, style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('¿Qué tal el servicio del mecánico?', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF1F3A5F))),
                const SizedBox(height: 16),
                // Selector simple de estrellas (Dropwdown)
                DropdownButton<int>(
                  value: estrellas,
                  isExpanded: true,
                  items: [1, 2, 3, 4, 5].map((int value) {
                    return DropdownMenuItem<int>(
                      value: value,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(value.toString(), style: const TextStyle(fontSize: 18)),
                          const SizedBox(width: 8),
                          const Icon(Icons.star, color: Color(0xFFFFD700)),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setStateModal(() => estrellas = val!);
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: comentarioController,
                  decoration: InputDecoration(
                    hintText: 'Escribe un comentario...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: Color(0xFF1F3A5F))),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
            actions: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1F3A5F)),
                  onPressed: () async {
                    try {
                      // Aquí llama a tu API
                      await _api.createRating(req.id, estrellas, comentarioController.text);
                      if (!context.mounted) return;
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Gracias por tu calificación!', style: TextStyle(color: Colors.white)), backgroundColor: Colors.green));
                      _refresh(); // Recarga la lista para que salga 'Completado'
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
                    }
                  },
                  child: const Text('Enviar Calificación', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          );
        }
      ),
    );
  }
  double _computeAverageRating(List<ServiceRequest> items) {
    final values = items.map((e) => e.mechanicAvgRating).where((v) => v != null).map((v) => v!).toList();
    if (values.isEmpty) return 0.0;
    final sum = values.reduce((a, b) => a + b);
    return sum / values.length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1F3A5F),
        foregroundColor: Colors.white,
        title: const Text('Pagos y Calificaciones', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<ServiceRequest>>(
          future: _requestsFuture,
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
                    child: Text(snapshot.error.toString().replaceFirst('Exception: ', ''), style: const TextStyle(color: Color(0xFFDC2626))),
                  ),
                ],
              );
            }

            final items = snapshot.data ?? <ServiceRequest>[];
            final avg = _computeAverageRating(items);

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const <Widget>[
                          Text('Rating Promedio', style: TextStyle(color: Color(0xFF6B7280))),
                        ],
                      ),
                      Row(
                        children: <Widget>[
                          const Icon(Icons.star, color: Color(0xFFFFD700)),
                          const SizedBox(width: 6),
                          Text(avg.toStringAsFixed(1), style: const TextStyle(color: Color(0xFF1F3A5F), fontWeight: FontWeight.w700, fontSize: 16)),
                        ],
                      ),
                    ],
                  ),
                ),
                if (items.isEmpty)
                  const Center(child: Text('No hay pagos o servicios recientes.', style: TextStyle(color: Color(0xFF6B7280))))
                else ...items.map(_paymentCard),
              ],
            );
          },
        ),
      ),
    );
  }
}
