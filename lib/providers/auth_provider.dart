
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  User? _user;

  User? get user => _user;

  Future<User?> login(String email, String password) async {
    _user = await _authService.login(email, password);
    notifyListeners();
    return _user;
  }

  

  
  Future<bool> register(
    String nombre,
    String email,
    String telefono,
    String grupo,
    String password,
    String folio, 
  ) async {
    final success = await _authService.register(
      nombre,
      email,
      telefono,
      grupo,
      password,
      folio, 
    );
    notifyListeners();
    return success;
  }

  Future<void> logout() async {
    await _authService.logout();
    _user = null;
    notifyListeners();
  }
}
