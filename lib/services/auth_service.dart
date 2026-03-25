import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
class AuthService {
  static const String _tokenKey = 'jwt_token';
  static const String _roleKey = 'user_role';
  static const String _userKey = 'user_data';

  // Sauvegarde le token JWT
  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  // Récupère le token JWT
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  // Supprime le token (déconnexion)
  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_roleKey);
    await prefs.remove(_userKey);
  }

  // Sauvegarde les données utilisateur
  static Future<void> saveUser(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(data));
  }

  // Récupère les données utilisateur stockées
  static Future<Map<String, dynamic>?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(_userKey);
    if (str == null) return null;
    try {
      return jsonDecode(str) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  // Headers avec JWT
  static Future<Map<String, String>> authHeaders() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // Inscription
  static Future<Map<String, dynamic>> inscrire({
    required String email,
    required String motDePasse,
    required String nom,
    required String prenom,
    required String telephone,
    String role = 'USER',
    int? hopitalId,
  }) async {
    try {
      final body = {
        'email': email,
        'motDePasse': motDePasse,
        'nom': nom,
        'prenom': prenom,
        'telephone': telephone,
        'role': role,
        if (hopitalId != null) 'hopitalId': hopitalId,
      };

      final response = await http
          .post(
            Uri.parse(ApiConfig.inscription),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        if (data['token'] != null) await saveToken(data['token']);
        final userRole = data['role'] ?? role;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_roleKey, userRole);
        // Sauvegarder les données complètes de l'utilisateur
        await saveUser({...data, 'role': userRole, 'email': email, 'nom': nom, 'prenom': prenom, 'telephone': telephone});
        return {'success': true, 'data': data};
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Erreur inscription (${response.statusCode})'
      };
    } on TimeoutException {
      return {'success': false, 'message': 'Le serveur ne répond pas (timeout). Vérifiez que le backend est démarré.'};
    } catch (e) {
      return {'success': false, 'message': 'Impossible de joindre le serveur : $e'};
    }
  }

  // Connexion
  static Future<Map<String, dynamic>> connecter({
    required String email,
    required String motDePasse,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse(ApiConfig.connexion),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email, 'motDePasse': motDePasse}),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        if (data['token'] != null) await saveToken(data['token']);
        if (data['role'] != null) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_roleKey, data['role']);
        }
        // Sauvegarder les données complètes de l'utilisateur
        await saveUser(data);
        return {'success': true, 'data': data};
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Email ou mot de passe incorrect'
      };
    } on TimeoutException {
      return {'success': false, 'message': 'Le serveur ne répond pas (timeout). Vérifiez que le backend est démarré.'};
    } catch (e) {
      return {'success': false, 'message': 'Impossible de joindre le serveur : $e'};
    }
  }

  // Récupère le rôle stocké
  static Future<String?> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_roleKey);
  }

  // Vérifie si connecté
  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }
}
