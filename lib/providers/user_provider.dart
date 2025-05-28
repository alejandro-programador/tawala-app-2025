import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserProvider with ChangeNotifier {
  String? _fullName;
  String? _phone;
  String? _email;
  String? _profileImageUrl;
  bool _profileCompleted = false;

  String? get fullName => _fullName;
  String? get phone => _phone;
  String? get email => _email;
  String? get profileImageUrl => _profileImageUrl;
  bool get profileCompleted => _profileCompleted;

  Future<void> loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        _fullName = data['fullName'];
        _phone = data['phone'];
        _email = data['email'];
        _profileImageUrl = data['profileImageUrl'];
        _profileCompleted = data['profileCompleted'] ?? false;
        notifyListeners();
      }
    }
  }

  Future<void> updateUserProfile({
    required String fullName,
    required String phone,
    String? email,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Usuario no autenticado');

      final userData = {
        'fullName': fullName,
        'phone': phone,
        if (email != null) 'email': email,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update(userData);

      _fullName = fullName;
      _phone = phone;
      if (email != null) _email = email;
      notifyListeners();
    } catch (e) {
      print('Error updating user profile: $e');
      rethrow;
    }
  }
} 