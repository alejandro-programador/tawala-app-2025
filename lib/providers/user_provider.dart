import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserProvider with ChangeNotifier {
  String? _userId;
  String? _email;
  String? _fullName;
  String? _phone;
  String? _profileImageUrl;
  bool _profileCompleted = false;

  String? get userId => _userId;
  String? get email => _email;
  String? get fullName => _fullName;
  String? get phone => _phone;
  String? get profileImageUrl => _profileImageUrl;
  bool get profileCompleted => _profileCompleted;

  Future<void> loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (userDoc.exists) {
      final data = userDoc.data() as Map<String, dynamic>;
      _userId = user.uid;
      _email = user.email;
      _fullName = data['fullName'];
      _phone = data['phone'];
      _profileImageUrl = data['profileImageUrl'];
      _profileCompleted = data['profileCompleted'] ?? false;
      notifyListeners();
    }
  }

  Future<void> clearUserData() async {
    _userId = null;
    _email = null;
    _fullName = null;
    _phone = null;
    _profileImageUrl = null;
    _profileCompleted = false;
    notifyListeners();
  }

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

      _fullName = fullName;
      _phone = phone;
      if (email != null) _email = email;
      if (profileImageUrl != null) _profileImageUrl = profileImageUrl;
      notifyListeners();
    } catch (e) {
      print('Error updating user profile: $e');
      rethrow;
    }
  }
} 