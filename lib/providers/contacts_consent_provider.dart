import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ContactsConsentProvider extends ChangeNotifier {
  static const String _consentKey = 'contacts_consent_given';
  bool _hasConsent = false;
  bool _hasShownDialog = false;
  bool _isLoading = true;

  bool get hasConsent => _hasConsent;
  bool get hasShownDialog => _hasShownDialog;
  bool get isLoading => _isLoading;

  ContactsConsentProvider() {
    _loadConsentStatus();
  }

  Future<void> _loadConsentStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _hasConsent = prefs.getBool(_consentKey) ?? false;
    } catch (e) {
      print('Error loading consent status: $e');
      _hasConsent = false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> giveConsent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_consentKey, true);
      _hasConsent = true;
      notifyListeners();
      print('Consent given successfully');
    } catch (e) {
      print('Error giving consent: $e');
    }
  }

  Future<void> revokeConsent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_consentKey, false);
      _hasConsent = false;
      notifyListeners();
      print('Consent revoked successfully');
    } catch (e) {
      print('Error revoking consent: $e');
    }
  }

  void setDialogShown() {
    _hasShownDialog = true;
    notifyListeners();
  }

  // Método para forzar la carga si es necesario
  Future<void> ensureLoaded() async {
    if (_isLoading) {
      await _loadConsentStatus();
    }
  }
} 