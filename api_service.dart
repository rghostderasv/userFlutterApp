// services/api_service.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  final String baseUrl = _computeBaseUrl();
  final _storage = const FlutterSecureStorage();

  static String _computeBaseUrl() {
    if (kIsWeb) {
      return 'http://localhost:3000';
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    } else {
      return 'http://localhost:3000';
    }
  }

  // Lógica para verificar si el token es válido
  Future<bool> isTokenValid() async {
    final token = await getToken();
    if (token == null) {
      return false;
    }
    try {
      // Intentamos obtener usuarios para validar el token
      await getUsers();
      return true;
    } catch (e) {
      // Si hay un error (por ejemplo, token inválido o problema de red), el token no es válido
      if (e.toString().contains('401')) {
        await logout();
      }
      return false;
    }
  }

  Future<String?> getToken() => _storage.read(key: 'token');
  Future<void> logout() => _storage.delete(key: 'token');

  // Método de login sin cambios, ya está bastante bien
  Future<Map<String, dynamic>> login(
    String userOrEmail,
    String password,
  ) async {
    final body = {
      (userOrEmail.contains('@') ? 'email' : 'usuario'): userOrEmail,
      'password': password,
    };
    final res = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final token = data['token'] as String;
      await _storage.write(key: 'token', value: token);
      return data;
    }
    throw Exception(
      _extractMessage(res, fallback: 'Error al ingresar (${res.statusCode})'),
    );
  }

  // Método getUsers
  Future<List<dynamic>> getUsers() async {
    final token = await getToken();
    final res = await http.get(
      Uri.parse('$baseUrl/api/users'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      return jsonDecode(res.body) as List<dynamic>;
    }
    // Si la respuesta no es 200, lanzamos una excepción
    if (res.statusCode == 401) {
      throw Exception('Usuario No autorizado (401)');
    }
    throw Exception(
      _extractMessage(
        res,
        fallback: 'Error al obtener usuarios (${res.statusCode})',
      ),
    );
  }

  // Método para crear usuario
  Future<Map<String, dynamic>> createUser({
    required String nombre,
    required String usuario,
    required String email,
    required String password,
  }) async {
    final token = await getToken();
    final res = await http.post(
      Uri.parse('$baseUrl/api/users'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'nombre': nombre,
        'usuario': usuario,
        'email': email,
        'password': password,
      }),
    );
    if (res.statusCode == 201 || res.statusCode == 200) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
    throw Exception(
      _extractMessage(
        res,
        fallback: 'Error al crear el usuario: (${res.statusCode})',
      ),
    );
  }

  // Método para actualizar usuario
  Future<Map<String, dynamic>> updateUser({
    required int id,
    String? nombre,
    String? email,
  }) async {
    final token = await getToken();
    final body = <String, dynamic>{};
    if (nombre != null) body['nombre'] = nombre;
    if (email != null) body['email'] = email;

    final res = await http.put(
      Uri.parse('$baseUrl/api/users/$id'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    if (res.statusCode == 200) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
    if (res.statusCode == 409) {
      throw Exception('El email ya está ingresado.');
    }
    throw Exception(
      _extractMessage(
        res,
        fallback: 'Error al actualizar el usuario: (${res.statusCode})',
      ),
    );
  }

  // Método para eliminar usuario
  Future<void> deleteUser(int id) async {
    final token = await getToken();
    final res = await http.delete(
      Uri.parse('$baseUrl/api/users/$id'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200 || res.statusCode == 204) {
      return;
    }
    throw Exception(
      _extractMessage(
        res,
        fallback: 'Error al eliminar usuario: (${res.statusCode})',
      ),
    );
  }

  // La función para extraer el mensaje de error
  String _extractMessage(http.Response res, {required String fallback}) {
    try {
      final obj = jsonDecode(res.body);
      if (obj is Map && obj['error'] is String) {
        return obj['error'] as String;
      }
    } catch (_) {}
    return fallback;
  }
}
