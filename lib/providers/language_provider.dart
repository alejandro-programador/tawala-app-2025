import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider with ChangeNotifier {
  static const String _languageKey = 'selected_language';
  String _currentLanguage = 'ES';

  LanguageProvider() {
    _loadLanguage();
  }

  String get currentLanguage => _currentLanguage;

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    _currentLanguage = prefs.getString(_languageKey) ?? 'ES';
    notifyListeners();
  }

  Future<void> setLanguage(String language) async {
    if (_currentLanguage != language) {
      _currentLanguage = language;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_languageKey, language);
      notifyListeners();
    }
  }

  String getText(String key) {
    final Map<String, Map<String, String>> translations = {
      'ES': {
        'search': 'Buscar',
        'suggested_for_you': 'Sugerido para ti',
        'chats': 'Chats',
        'status': 'Estados',
        'calls': 'Llamadas',
        'profile': 'Perfil',
        'encrypt_message': 'Encriptar Mensaje',
        'contact_us': 'Contacta con nosotros',
        'all': 'Todo',
        'work': 'Trabajo',
        'family': 'Familia',
        'archived': 'Archivado',
        'create_status': 'Crear Estado',
        'search_contacts': 'Buscar contactos',
        'start_chat': 'Iniciar chat',
        'no_chats': 'No hay chats disponibles',
        'no_active_chats': 'No tienes chats activos',
        'no_status': 'No hay estados disponibles',
        'error_loading': 'Error al cargar',
        'retry': 'Reintentar',
        'status_created': 'Estado creado exitosamente',
        'error_creating_status': 'Error al crear el estado',
        'now': 'Ahora',
      },
      'EN': {
        'search': 'Search',
        'suggested_for_you': 'Suggested for you',
        'chats': 'Chats',
        'status': 'Status',
        'calls': 'Calls',
        'profile': 'Profile',
        'encrypt_message': 'Encrypt Message',
        'contact_us': 'Contact us',
        'all': 'All',
        'work': 'Work',
        'family': 'Family',
        'archived': 'Archived',
        'create_status': 'Create Status',
        'search_contacts': 'Search contacts',
        'start_chat': 'Start chat',
        'no_chats': 'No chats available',
        'no_active_chats': 'You have no active chats',
        'no_status': 'No status available',
        'error_loading': 'Error loading',
        'retry': 'Retry',
        'status_created': 'Status created successfully',
        'error_creating_status': 'Error creating status',
        'now': 'Now',
      },
    };

    return translations[_currentLanguage]?[key] ?? key;
  }
} 