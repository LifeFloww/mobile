import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  String? _role;
  User? _user;
  bool _isLoading = false;
  String? _error;

  String? get role => _role;
  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;

  bool get isLoggedIn => _role != null;
  bool get isDonneur => _role == 'USER';
  bool get isAdmin => _role == 'ADMIN';
  bool get isSuperAdmin => _role == 'SUPER_ADMIN';

  /// Restaure la session depuis SharedPreferences au démarrage
  Future<void> loadSession() async {
    final loggedIn = await AuthService.isLoggedIn();
    if (loggedIn) {
      _role = await AuthService.getRole();
      if (_role == 'ADMIN' || _role == 'SUPER_ADMIN') {
        await AuthService.clearToken();
        _role = null;
        return;
      }
      try {
        final userData = await AuthService.getUser();
        if (userData != null) {
          _user = User.fromJson(userData);
        }
      } catch (_) {
        // Données corrompues → on ignore, l'utilisateur reste connecté
        // mais sans les infos du profil
      }
      notifyListeners();
    }
  }

  Future<bool> connecter(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await AuthService.connecter(
      email: email,
      motDePasse: password,
    );

    _isLoading = false;
    if (result['success']) {
      final data = result['data'] as Map<String, dynamic>;
      final role = data['role'];
      if (role == 'ADMIN' || role == 'SUPER_ADMIN') {
        await AuthService.clearToken();
        _error = 'Accès réservé à l\'application web.';
        notifyListeners();
        return false;
      }
      _role = role;
      _user = User.fromJson(data);
      notifyListeners();
      return true;
    }
    _error = result['message'];
    notifyListeners();
    return false;
  }

  Future<bool> inscrire({
    required String email,
    required String password,
    required String nom,
    required String prenom,
    required String telephone,
    String role = 'USER',
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await AuthService.inscrire(
      email: email,
      motDePasse: password,
      nom: nom,
      prenom: prenom,
      telephone: telephone,
      role: role,
    );

    _isLoading = false;
    if (result['success']) {
      final data = result['data'] as Map<String, dynamic>;
      _role = data['role'] ?? role;
      // Construire le User avec les données disponibles
      _user = User.fromJson({
        ...data,
        'email': email,
        'nom': nom,
        'prenom': prenom,
        'telephone': telephone,
        'role': _role,
      });
      notifyListeners();
      return true;
    }
    _error = result['message'];
    notifyListeners();
    return false;
  }

  Future<void> deconnecter() async {
    await AuthService.clearToken();
    _role = null;
    _user = null;
    _error = null;
    notifyListeners();
  }

  Future<void> refreshUserFromProfil(Map<String, dynamic> profil) async {
    final updatedUser = User.fromJson({
      'id': profil['utilisateurId'] ?? _user?.id,
      'email': profil['email'] ?? _user?.email,
      'nom': profil['nom'] ?? _user?.nom,
      'prenom': profil['prenom'] ?? _user?.prenom,
      'telephone': profil['telephone'] ?? _user?.telephone,
      'role': _role ?? _user?.role ?? 'USER',
    });

    _user = updatedUser;

    final storedUser = await AuthService.getUser() ?? <String, dynamic>{};
    await AuthService.saveUser({
      ...storedUser,
      'id': updatedUser.id,
      'email': updatedUser.email,
      'nom': updatedUser.nom,
      'prenom': updatedUser.prenom,
      'telephone': updatedUser.telephone,
      'role': updatedUser.role,
    });

    notifyListeners();
  }
}
