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
    required String email,
    String? profileImageUrl,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'fullName': fullName,
        'phone': phone,
        'email': email,
        if (profileImageUrl != null) 'profileImageUrl': profileImageUrl,
        'profileCompleted': true,
      });

      _fullName = fullName;
      _phone = phone;
      _email = email;
      if (profileImageUrl != null) _profileImageUrl = profileImageUrl;
      _profileCompleted = true;
      notifyListeners();
    }
  }
} 