// services/auth_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<User?> login(String email, String password) async {
    try {
      final UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential.user;
    } catch (e) {
      print('Error en login: $e');
      return null;
    }
  }

  Future<bool> register(String nombre, String email, String telefono, String grupo, String password, String folio) async {
    try {
      final UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user == null) throw Exception('Usuario nulo');
      final uid = user.uid;

      await _firestore.collection('usuarios').doc(uid).set({
        'nombre': nombre,
        'telefono': telefono,
        'correo': email,
        'grupo': grupo,
        'tipoUsuario': 'usuario',
        'folio': folio,  
      });

      return true;
    } catch (e) {
      print('Error en el registro: $e');
      return false;
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
  }
}
