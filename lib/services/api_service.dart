import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/service_request.dart';
import '../models/vehicle.dart';
import '../models/service_offer.dart';
import '../models/payment.dart';

class ApiService {
  static const String baseUrl = 'http://54.92.143.23';
  static const String _accessTokenKey = 'access_token';

  Future<void> login(String email, String password) async {
    final uri = Uri.parse('$baseUrl/auth/login');

    final response = await http.post(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: <String, String>{
        'username': email,
        'password': password,
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Correo o contrasena invalidos');
    }

    final Map<String, dynamic> data =
        jsonDecode(response.body) as Map<String, dynamic>;
    final token = data['access_token'] as String?;

    if (token == null || token.isEmpty) {
      throw Exception('No se recibio access_token');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessTokenKey, token);
  }

  Future<void> register({
    required String nombre,
    required String email,
    required String password,
    String? telefono,
  }) async {
    final uri = Uri.parse('$baseUrl/auth/register');

    final response = await http.post(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
      },
      body: jsonEncode(<String, dynamic>{
        'nombre': nombre,
        'email': email,
        'password': password,
        if (telefono != null && telefono.trim().isNotEmpty) 'telefono': telefono.trim(),
        'role_nombre': 'driver',
      }),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      final dynamic responseBody = response.body.isEmpty
          ? null
          : jsonDecode(response.body);
      if (responseBody is Map<String, dynamic> &&
          responseBody['detail'] is String) {
        throw Exception(responseBody['detail'] as String);
      }
      throw Exception('No se pudo crear la cuenta');
    }
  }

  Future<List<ServiceRequest>> getMisAuxilios() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_accessTokenKey);

    if (token == null || token.isEmpty) {
      throw Exception('Sesion expirada. Inicia sesion nuevamente');
    }

    final uri = Uri.parse('$baseUrl/service-requests/me');
    final response = await http.get(
      uri,
      headers: <String, String>{
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('No se pudieron cargar tus solicitudes');
    }

    final dynamic payload = jsonDecode(response.body);
    final List<dynamic> data = payload is List<dynamic>
        ? payload
        : ((payload is Map<String, dynamic> &&
                payload['data'] is List<dynamic>)
            ? payload['data'] as List<dynamic>
            : <dynamic>[]);

    return data
        .whereType<Map<String, dynamic>>()
        .map(ServiceRequest.fromJson)
        .toList();
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accessTokenKey);
  }

  Future<void> crearPedidoAuxilio({
    required double latitud,
    required double longitud,
    required String descripcionText,
    File? imageFile,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_accessTokenKey); // Asegúrate que tu llave se llame así

    if (token == null || token.isEmpty) {
      throw Exception('Sesion expirada. Inicia sesion nuevamente');
    }

    final request =
        http.MultipartRequest('POST', Uri.parse('$baseUrl/service-requests/'));
    request.headers['Authorization'] = 'Bearer $token';
    request.fields['latitud'] = latitud.toString();
    request.fields['longitud'] = longitud.toString();

    // 1. El parche de la Base de Datos
    if (descripcionText.trim().isNotEmpty) {
      request.fields['descripcion_text'] = descripcionText.trim();
    } else if (imageFile != null) {
      request.fields['descripcion_text'] = 'Auxilio solicitado mediante IA';
    }

    // 2. ¡LA PIEZA PERDIDA! Empaquetar la foto de verdad
    if (imageFile != null) {
      request.files.add(
        await http.MultipartFile.fromPath('file', imageFile.path),
      );
    }

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode != 200 && response.statusCode != 201) {
      final body = response.body;
      if (body.isNotEmpty) {
        final dynamic data = jsonDecode(body);
        if (data is Map<String, dynamic> && data['detail'] is String) {
          throw Exception(data['detail'] as String);
        }
      }
      throw Exception('No se pudo crear la solicitud de auxilio');
    }
  }

  Future<List<Vehicle>> getVehiculos() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_accessTokenKey);

    if (token == null || token.isEmpty) {
      throw Exception('Sesion expirada. Inicia sesion nuevamente');
    }

    final uri = Uri.parse('$baseUrl/vehicles/');
    final response = await http.get(
      uri,
      headers: <String, String>{
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('No se pudieron cargar tus vehiculos');
    }

    final dynamic payload = jsonDecode(response.body);
    final List<dynamic> data = payload is List<dynamic>
        ? payload
        : ((payload is Map<String, dynamic> && payload['data'] is List<dynamic>)
            ? payload['data'] as List<dynamic>
            : <dynamic>[]);

    return data
        .whereType<Map<String, dynamic>>()
        .map(Vehicle.fromJson)
        .toList();
  }

  Future<Vehicle> addVehiculo({
    required String placa,
    required String marca,
    required String modelo,
    int? anio,
    String? color,
    bool isPrincipal = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_accessTokenKey);

    if (token == null || token.isEmpty) {
      throw Exception('Sesion expirada. Inicia sesion nuevamente');
    }

    final uri = Uri.parse('$baseUrl/vehicles/');
    final body = jsonEncode(<String, dynamic>{
      'placa': placa,
      'marca': marca,
      'modelo': modelo,
      'is_principal': isPrincipal,
      ...(anio != null ? {'anio': anio} : {}),
      ...(color != null ? {'color': color} : {}),
    });

    final response = await http.post(
      uri,
      headers: <String, String>{
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: body,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      final dynamic responseBody = response.body.isEmpty
          ? null
          : jsonDecode(response.body);
      if (responseBody is Map<String, dynamic> && responseBody['detail'] is String) {
        throw Exception(responseBody['detail'] as String);
      }
      throw Exception('No se pudo crear el vehiculo');
    }

    final Map<String, dynamic> data = jsonDecode(response.body) as Map<String, dynamic>;
    return Vehicle.fromJson(data);
  }

  Future<Vehicle> updateVehiculo(String id, Map<String, dynamic> changes) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_accessTokenKey);

    if (token == null || token.isEmpty) {
      throw Exception('Sesion expirada. Inicia sesion nuevamente');
    }

    final uri = Uri.parse('$baseUrl/vehicles/$id');
    final response = await http.patch(
      uri,
      headers: <String, String>{
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(changes),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      final dynamic responseBody = response.body.isEmpty
          ? null
          : jsonDecode(response.body);
      if (responseBody is Map<String, dynamic> && responseBody['detail'] is String) {
        throw Exception(responseBody['detail'] as String);
      }
      throw Exception('No se pudo actualizar el vehiculo');
    }

    final Map<String, dynamic> data = jsonDecode(response.body) as Map<String, dynamic>;
    return Vehicle.fromJson(data);
  }

  Future<List<ServiceOffer>> getOffers(String requestId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_accessTokenKey);

    if (token == null || token.isEmpty) {
      throw Exception('Sesion expirada. Inicia sesion nuevamente');
    }

    final uri = Uri.parse('$baseUrl/service-requests/$requestId/offers');
    final response = await http.get(
      uri,
      headers: <String, String>{
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('No se pudieron cargar las ofertas');
    }

    final dynamic payload = jsonDecode(response.body);
    final List<dynamic> data = payload is List<dynamic>
        ? payload
        : ((payload is Map<String, dynamic> && payload['data'] is List<dynamic>)
            ? payload['data'] as List<dynamic>
            : <dynamic>[]);

    return data
        .whereType<Map<String, dynamic>>()
        .map(ServiceOffer.fromJson)
        .toList();
  }

  Future<void> acceptOffer(String requestId, String offerId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_accessTokenKey);

    if (token == null || token.isEmpty) {
      throw Exception('Sesion expirada. Inicia sesion nuevamente');
    }

    final uri = Uri.parse('$baseUrl/service-requests/$requestId/offers/$offerId/accept');
    final response = await http.post(
      uri,
      headers: <String, String>{
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({}),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      final dynamic responseBody = response.body.isEmpty ? null : jsonDecode(response.body);
      if (responseBody is Map<String, dynamic> && responseBody['detail'] is String) {
        throw Exception(responseBody['detail'] as String);
      }
      throw Exception('No se pudo aceptar la oferta');
    }
  }

  Future<PaymentResponse> createPayment(String requestId, PaymentCreate data) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_accessTokenKey);

    if (token == null || token.isEmpty) {
      throw Exception('Sesion expirada. Inicia sesion nuevamente');
    }

    final uri = Uri.parse('$baseUrl/service-requests/$requestId/payments');
    final response = await http.post(
      uri,
      headers: <String, String>{
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(data.toJson()),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      final dynamic responseBody = response.body.isEmpty ? null : jsonDecode(response.body);
      if (responseBody is Map<String, dynamic> && responseBody['detail'] is String) {
        throw Exception(responseBody['detail'] as String);
      }
      throw Exception('No se pudo crear el pago');
    }

    final Map<String, dynamic> payload = jsonDecode(response.body) as Map<String, dynamic>;
    return PaymentResponse.fromJson(payload);
  }

  Future<bool> createRating(String requestId, int puntuacion, String comment) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_accessTokenKey);

    if (token == null) throw Exception('No hay token');

    final url = Uri.parse('$baseUrl/service-requests/$requestId/ratings');
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'puntuacion': puntuacion,
        'comment': comment,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return true;
    } else {
      throw Exception('Fallo al crear rating: ${response.body}');
    }
  }
}
