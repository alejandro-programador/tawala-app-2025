import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tawalaapp/services/auth_service.dart';

class UserProvider with ChangeNotifier {
  String? _userId;
  String? _email;
  String? _fullName;
  String? _phone;
  String? _profileImageUrl;
  bool _profileCompleted = false;
  bool _isLoading = false;

  String? get userId => _userId;
  String? get email => _email;
  String? get fullName => _fullName;
  String? get phone => _phone;
  String? get profileImageUrl => _profileImageUrl;
  bool get profileCompleted => _profileCompleted;
  bool get isLoading => _isLoading;

  // Cargar datos del usuario desde Firestore
  Future<void> loadUserData() async {
    _setLoading(true);
    
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _setLoading(false);
        return;
      }

      final userData = await AuthService.getUserData(user.uid);
      if (userData != null) {
        _userId = user.uid;
        _email = user.email;
        _fullName = userData['fullName'];
        _phone = userData['phone'];
        _profileImageUrl = userData['profileImageUrl'];
        _profileCompleted = userData['profileCompleted'] ?? false;
        
        // Sincronizar con datos locales
        await AuthService.syncUserData(user.uid);
      }
    } catch (e) {
      print('Error loading user data: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Cargar datos desde almacenamiento local
  Future<void> loadLocalData() async {
    _setLoading(true);
    
    try {
      final localData = await AuthService.getLocalData();
      if (localData['isLoggedIn'] == true) {
        _userId = localData['uid'];
        _email = localData['email'];
        _fullName = localData['fullName'];
        _phone = localData['phone'];
        _profileImageUrl = localData['profileImageUrl'];
        _profileCompleted = localData['profileCompleted'] ?? false;
      }
    } catch (e) {
      print('Error loading local data: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Limpiar datos del usuario
  Future<void> clearUserData() async {
    _userId = null;
    _email = null;
    _fullName = null;
    _phone = null;
    _profileImageUrl = null;
    _profileCompleted = false;
    notifyListeners();
  }

  // Actualizar perfil del usuario
  Future<void> updateUserProfile({
    required String fullName,
    required String phone,
    String? email,
    String? profileImageUrl,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Usuario no autenticado');

      final userData = {
        'fullName': fullName,
        'phone': phone,
        if (email != null) 'email': email,
        if (profileImageUrl != null) 'profileImageUrl': profileImageUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update(userData);

      // Actualizar datos locales
      _fullName = fullName;
      _phone = phone;
      if (email != null) _email = email;
      if (profileImageUrl != null) _profileImageUrl = profileImageUrl;
      
      // Sincronizar con Firestore
      await AuthService.syncUserData(user.uid);
      
      notifyListeners();
    } catch (e) {
      print('Error updating user profile: $e');
      rethrow;
    }
  }

  // Marcar perfil como completado
  Future<void> markProfileAsCompleted() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Usuario no autenticado');

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
        'profileCompleted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _profileCompleted = true;
      
      // Sincronizar con Firestore
      await AuthService.syncUserData(user.uid);
      
      notifyListeners();
    } catch (e) {
      print('Error marking profile as completed: $e');
      rethrow;
    }
  }

  // Cerrar sesión
  Future<void> signOut() async {
    try {
      await AuthService.signOut();
      await clearUserData();
    } catch (e) {
      print('Error signing out: $e');
      rethrow;
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
} 