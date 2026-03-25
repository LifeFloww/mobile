import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class ApiService {
  // Timeout global de 10 secondes pour éviter les écrans noirs/blocages
  static const _timeout = Duration(seconds: 10);

  static Future<Map<String, dynamic>> get(String url) async {
    try {
      final headers = await AuthService.authHeaders();
      final response = await http.get(Uri.parse(url), headers: headers)
          .timeout(_timeout);
      return _handle(response);
    } on TimeoutException {
      return {'success': false, 'message': 'Le serveur met trop de temps à répondre'};
    } on SocketException {
      return {'success': false, 'message': 'Impossible de joindre le serveur (Vérifiez l\'IP)'};
    } catch (e) {
      return {'success': false, 'message': 'Erreur réseau : $e'};
    }
  }

  static Future<Map<String, dynamic>> post(String url, Map<String, dynamic> body) async {
    try {
      final headers = await AuthService.authHeaders();
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(body),
      ).timeout(_timeout);
      return _handle(response);
    } on TimeoutException {
      return {'success': false, 'message': 'Délai d\'attente dépassé'};
    } catch (e) {
      return {'success': false, 'message': 'Erreur : $e'};
    }
  }

  static Future<Map<String, dynamic>> put(String url, [Map<String, dynamic>? body]) async {
    try {
      final headers = await AuthService.authHeaders();
      final response = await http.put(
        Uri.parse(url),
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      ).timeout(_timeout);
      return _handle(response);
    } catch (e) {
      return {'success': false, 'message': 'Erreur : $e'};
    }
  }

  static Map<String, dynamic> _handle(http.Response response) {
    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = response.body;
    }

    final ok = response.statusCode >= 200 && response.statusCode < 300;
    return {
      'success': ok,
      'status': response.statusCode,
      'data': ok ? data : null,
      'message': ok ? null : (data is Map ? data['message'] : data.toString()),
    };
  }
}
