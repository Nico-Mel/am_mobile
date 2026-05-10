import 'package:flutter/material.dart';

import '../models/service_request.dart';
import '../models/service_offer.dart';
import '../services/api_service.dart';
import 'crear_auxilio_screen.dart';
import 'login_screen.dart';
import 'vehicles_screen.dart';
import 'payments_screen.dart';
import '../models/payment.dart';
class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  final ApiService _apiService = ApiService();

  List<ServiceRequest> _requests = [];
  ServiceRequest? _activeRequest;
  List<ServiceOffer> _offers = [];

  String _viewState = 'idle'; // 'idle' | 'waiting_offers' | 'active_service' | 'pending_payment'

  bool _isLoading = true;
  bool _isOffersLoading = false;
  bool _isAcceptingOffer = false;

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final items = await _apiService.getMisAuxilios();
      if (mounted) {
        setState(() {
          _requests = items;
        });
        _syncViewFromRequests();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _refresh() async {
    await _loadRequests();
  }

  Future<void> _goToCrearAuxilio() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const CrearAuxilioScreen()),
    );
    if (!mounted) return;
    if (created == true) {
      await _loadRequests();
    }
  }

  Future<void> _logout() async {
    await _apiService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _syncViewFromRequests() {
    // PRIORIDAD 1: Solicitudes activas
    ServiceRequest? active;
    for (final req in _requests) {
      final s = req.estado.toLowerCase();
      if (s == 'pendiente' || s == 'asignado' || s == 'en_curso' || s == 'por_pagar') {
        active = req;
        break;
      }
    }

    if (active != null) {
      _activeRequest = active;
      _offers = [];

      final status = active.estado.toLowerCase();
      if (status == 'pendiente') {
        setState(() {
          _viewState = 'waiting_offers';
        });
        _loadOffers(active.id);
        return;
      }

      if (status == 'asignado' || status == 'en_curso') {
        setState(() {
          _viewState = 'active_service';
        });
        return;
      }

      if (status == 'por_pagar') {
        setState(() {
          _viewState = 'pending_payment';
        });
        return;
      }
    }

    // Default: idle
    setState(() {
      _activeRequest = null;
      _offers = [];
      _viewState = 'idle';
    });
  }

  Future<void> _loadOffers(String requestId) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _isOffersLoading = true;
      _offers = [];
    });
    try {
      final items = await _apiService.getOffers(requestId);
      if (mounted) {
        setState(() {
          _offers = items;
        });
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isOffersLoading = false;
        });
      }
    }
  }

  Future<void> _acceptOffer(String offerId) async {
    if (_activeRequest == null) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _isAcceptingOffer = true;
    });
    try {
      await _apiService.acceptOffer(_activeRequest!.id, offerId);
      if (mounted) {
        messenger.showSnackBar(const SnackBar(content: Text('Oferta aceptada.')));
        await _loadRequests();
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAcceptingOffer = false;
        });
      }
    }
  }

  Future<void> _showPaymentDialog(ServiceRequest req) async {
      double amount = req.costoFinal ?? req.costoEstimado ?? 0.0;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text(
              'Pagar Servicio',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF1F3A5F), fontWeight: FontWeight.bold),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Text('Monto total a pagar:', style: TextStyle(color: Colors.grey)),
                Text(
                  'Bs ${amount.toStringAsFixed(2)}',
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Color(0xFF1F3A5F)),
                ),
                const SizedBox(height: 20),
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
                      'https://uno-2026-bucket.s3.us-east-2.amazonaws.com/si2/pago_qr/qr_pago.jpg',
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return const Center(child: CircularProgressIndicator());
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Una vez realizada la transferencia, presiona confirmar.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
              ],
            ),
            actionsAlignment: MainAxisAlignment.spaceEvenly,
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Más tarde', style: TextStyle(color: Colors.grey, fontSize: 16)),
              ),
                ElevatedButton(
                onPressed: () async {
                  try {
                    // 1. Le decimos al backend que ya hicimos la transferencia
                    await _apiService.createPayment(req.id, PaymentCreate(monto: amount, metodoPago: 'QR'));
                    
                    if (!context.mounted) return;
                    
                    // 2. Cerramos el modal del QR
                    Navigator.of(context).pop(); 
                    
                    // 3. Abrimos el modal de las estrellas
                    _showRatingDialog(req.id);
                    
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error al confirmar pago: ${e.toString().replaceFirst('Exception: ', '')}'), backgroundColor: Colors.red)
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1F3A5F),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Confirmar Pago', style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      );
    }

  Future<void> _showRatingDialog(String requestId) async {
    int selected = 5;
    final commentCtl = TextEditingController();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('¡Pago Exitoso!', textAlign: TextAlign.center, style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
          content: StatefulBuilder(builder: (context, setStateDialog) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Text('¿Qué tal el servicio del mecánico?', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF1F3A5F))),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List<Widget>.generate(5, (i) {
                    final idx = i + 1;
                    return IconButton(
                      iconSize: 36,
                      onPressed: () => setStateDialog(() => selected = idx),
                      icon: Icon(idx <= selected ? Icons.star : Icons.star_border, color: const Color(0xFFFFD700)),
                    );
                  }),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: commentCtl,
                  decoration: InputDecoration(
                    hintText: 'Escribe un comentario...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: Color(0xFF1F3A5F))),
                  ),
                  maxLines: 2,
                ),
              ],
            );
          }),
          actions: <Widget>[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  try {
                    final comment = commentCtl.text.trim();
                    final success = await _apiService.createRating(requestId, selected, comment);
                    
                    if (success) {
                      if (!context.mounted) return;
                      
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('¡Gracias por tu calificación!', style: TextStyle(color: Colors.white)), backgroundColor: Colors.green)
                      );
                      
                      await _loadRequests();
                    }
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: Colors.red)
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1F3A5F),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Enviar Calificación', style: TextStyle(color: Colors.white, fontSize: 16)),
              ),
            ),
          ],
        );
      },
    );
  }

  String _mainIssue(ServiceRequest req) {
    return req.categoriaNombre?.trim().isNotEmpty == true
        ? req.categoriaNombre!
        : (req.iaTipoDanio?.trim().isNotEmpty == true
            ? req.iaTipoDanio!
            : 'Sin clasificacion');
  }

  String _formatDate(String? isoDate) {
    if (isoDate == null || isoDate.isEmpty) {
      return 'Sin fecha';
    }
    final dt = DateTime.tryParse(isoDate);
    if (dt == null) {
      return isoDate;
    }
    final d = dt.toLocal();
    final month = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    final hour = d.hour.toString().padLeft(2, '0');
    final min = d.minute.toString().padLeft(2, '0');
    return '$day/$month/${d.year} $hour:$min';
  }

  Widget _requestCard(ServiceRequest req) {
    final isCompleted = req.estado.toLowerCase().contains('complet');
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.04), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    _mainIssue(req),
                    style: const TextStyle(color: Color(0xFF1F3A5F), fontSize: 16, fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Chip(
                  label: Text(req.estado.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                  backgroundColor: isCompleted ? const Color(0xFFD1FAE5) : const Color(0xFFF3F4F6),
                  labelStyle: TextStyle(color: isCompleted ? const Color(0xFF065F46) : const Color(0xFF4B5563)),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                const SizedBox(width: 6),
                Text(_formatDate(req.createdAt ?? req.updatedAt), style: const TextStyle(fontSize: 13, color: Color(0xFF4B5563))),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.directions_car, size: 14, color: Colors.grey),
                const SizedBox(width: 6),
                Text(req.vehiculoPlaca ?? 'Vehículo no especificado', style: const TextStyle(fontSize: 13, color: Color(0xFF4B5563))),
              ],
            ),
            if (req.mechanicNombre != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.build, size: 14, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text('Mecánico: ${req.mechanicNombre}', style: const TextStyle(fontSize: 13, color: Color(0xFF4B5563))),
                ],
              ),
            ],
            if ((req.descripcionText).trim().isNotEmpty) ...<Widget>[
              const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider(height: 1)),
              Text(req.descripcionText, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
            ],
          ],
        ),
      ),
    );
  }

  Widget _offerCard(ServiceOffer offer) {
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
            // 1. Nombre del mecánico
            Text(
              offer.mechanicNombre ?? 'Mecánico disponible',
              style: const TextStyle(color: Color(0xFF1F3A5F), fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            
            // 2. Rating con icono de estrellita para que se vea Pro
            Row(
              children: [
                const Icon(Icons.star, color: Color(0xFFFFD700), size: 18),
                const SizedBox(width: 4),
                Text(
                  offer.mechanicAvgRating != null ? offer.mechanicAvgRating!.toStringAsFixed(1) : '0.0', 
                  style: const TextStyle(color: Color(0xFF4B5563), fontSize: 15, fontWeight: FontWeight.w600)
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // 3. Precio ofertado
            Text(
              'Bs ${offer.precioOfertado.toStringAsFixed(2)}', 
              style: const TextStyle(color: Color(0xFF1F3A5F), fontWeight: FontWeight.w800, fontSize: 18)
            ),
            const SizedBox(height: 14),
            
            // 4. Botón de aceptar
            SizedBox(
              width: double.infinity, // Hace que el botón ocupe todo el ancho
              child: ElevatedButton(
                onPressed: _isAcceptingOffer ? null : () => _acceptOffer(offer.id),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1F3A5F),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: _isAcceptingOffer 
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                    : const Text('Aceptar Oferta', style: TextStyle(color: Colors.white, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _activeServiceCard(ServiceRequest req) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
          Text(req.categoriaNombre ?? req.iaTipoDanio ?? 'Servicio', style: const TextStyle(color: Color(0xFF1F3A5F), fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('Estado: ${req.estado}', style: const TextStyle(color: Color(0xFF374151))),
          const SizedBox(height: 6),
          Text('Mecánico: ${req.mechanicNombre ?? 'Asignando...'}', style: const TextStyle(color: Color(0xFF374151))),
          const SizedBox(height: 6),
          Text('Costo estimado: Bs ${req.costoEstimado?.toStringAsFixed(2) ?? '0.00'}', style: const TextStyle(color: Color(0xFF374151))),
          const SizedBox(height: 8),
          if ((req.descripcionText).trim().isNotEmpty)
            Text(req.descripcionText, style: const TextStyle(color: Color(0xFF6B7280))),
        ]),
      ),
    );
  }

  Widget _idleView() {
    final hasPendingPayment = _requests.any((r) => r.estado.toLowerCase() == 'por_pagar');
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text('Solicita auxilio y gestiona tu servicio en tiempo real.', style: TextStyle(color: Color(0xFF6B7280), fontSize: 14)),
        ),
        if (hasPendingPayment)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFFDE6C2))),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: <Widget>[
              const Expanded(child: Text('Tienes un pago pendiente. Págalo para completar el servicio.', style: TextStyle(color: Color(0xFF92400E)))),
              ElevatedButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaymentsScreen())), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1F3A5F)), child: const Text('Ir a Pagos'))
            ]),
          ),
        const SizedBox(height: 20),
        const SizedBox(height: 20),
        if (_requests.isNotEmpty) ..._requests.map(_requestCard),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_errorMessage != null) {
      body = ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFFECACA))),
            child: Text(_errorMessage ?? '', style: const TextStyle(color: Color(0xFFDC2626))),
          ),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: _refresh, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1F3A5F)), child: const Text('Reintentar')),
        ],
      );
    } else {
      switch (_viewState) {
        case 'waiting_offers':
          body = ListView(padding: const EdgeInsets.all(16), children: <Widget>[
            // --- ESTA ES LA TARJETITA NUEVA ---
            if (_activeRequest != null)
              Card(
                color: Colors.blue.shade50,
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: const Icon(Icons.car_crash, color: Color(0xFF1F3A5F)),
                  title: const Text('Tu solicitud actual', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(_mainIssue(_activeRequest!)),
                  trailing: Text(
                    'Bs ${_activeRequest!.costoEstimado}', 
                    style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 16)
                  ),
                ),
              ),
            // ----------------------------------
            
            const Text('Buscando mecánicos disponibles...', style: TextStyle(color: Color(0xFF6B7280))),
            const SizedBox(height: 12),
            if (_isOffersLoading) const Center(child: CircularProgressIndicator()),
            if (!_isOffersLoading && _offers.isEmpty) const Padding(padding: EdgeInsets.only(top: 12), child: Text('Aún no llegaron ofertas.', style: TextStyle(color: Color(0xFF6B7280)))),
            ..._offers.map(_offerCard),
          ]);
          break;
        case 'pending_payment':
          body = ListView(padding: const EdgeInsets.all(16), children: <Widget>[
            if (_activeRequest != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                child: Column(children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE5E7EB))),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                      Text('Pago pendiente', style: const TextStyle(color: Color(0xFF1F3A5F), fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Text('Monto: Bs ${(_activeRequest!.costoFinal ?? _activeRequest!.costoEstimado ?? 0).toStringAsFixed(2)}', style: const TextStyle(color: Color(0xFF374151))),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: () => _showPaymentDialog(_activeRequest!), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1F3A5F)), child: const Text('Pagar ahora')),
                    ]),
                  ),
                ]),
              ),
          ]);
          break;
        default:
          body = _idleView();
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1F3A5F),
        foregroundColor: Colors.white,
        title: const Text('Inicio', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: <Widget>[
          IconButton(onPressed: _logout, tooltip: 'Cerrar sesion', icon: const Icon(Icons.logout)),
        ],
      ),
      body: RefreshIndicator(onRefresh: _refresh, child: body),
      bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10), child: ElevatedButton.icon(onPressed: _goToCrearAuxilio, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white, minimumSize: const Size.fromHeight(56), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))), icon: const Icon(Icons.warning_amber_rounded), label: const Text('SOLICITAR AUXILIO AHORA', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)))),
        BottomNavigationBar(currentIndex: 0, onTap: (index) {
          if (index == 0) {
            // stay on Auxilios
          } else if (index == 1) {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VehiclesScreen()));
          } else if (index == 2) {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaymentsScreen()));
          }
        }, items: const <BottomNavigationBarItem>[BottomNavigationBarItem(icon: Icon(Icons.support_agent), label: 'Auxilios'), BottomNavigationBarItem(icon: Icon(Icons.directions_car), label: 'Mis Vehículos'), BottomNavigationBarItem(icon: Icon(Icons.payment), label: 'Pagos')], selectedItemColor: const Color(0xFF1F3A5F), unselectedItemColor: Colors.grey, type: BottomNavigationBarType.fixed),
      ]),
    );
  }
}
