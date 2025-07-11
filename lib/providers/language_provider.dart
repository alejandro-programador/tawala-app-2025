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
        'encrypt_message': 'Encriptar',
        'contact_us': 'Contáctanos',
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
        'decrypt_message': 'Desencriptar mensaje',
        'message_encryption': 'Encriptación de Mensajes',
        'secure_communications': 'Asegura tus comunicaciones',
        'public_message': 'Mensaje Público',
        'private_message': 'Mensaje Privado',
        'encrypted_message_placeholder': 'El mensaje encriptado aparecerá aquí...',
        'send_message': 'Enviar Mensaje',
        'copied_to_clipboard': 'Copiado al portapapeles',
        'error_no_message': 'Error: No hay mensaje para enviar',
        'error_no_chat': 'Error: No hay chat disponible',
        'error_not_logged_in': 'Error: No has iniciado sesión',
        'error_sending': 'Error al enviar',
        'message_decryption': 'Desencriptación de Mensajes',
        'reveal_secure_messages': 'Revela mensajes seguros',
        'encrypted_message': 'Mensaje Encriptado',
        'decrypted_message_placeholder': 'El mensaje desencriptado aparecerá aquí...',
        'error_enter_encrypted_message': 'Error: Por favor ingresa un mensaje encriptado',
        'error_no_message_returned': 'Error: No se devolvió ningún mensaje',
        'error': 'Error',
        'encrypt_modal_title': 'Encriptar',
        'encrypt_modal_desc': 'En el chat, usa 🔒 para encriptar y 🔓 para desencriptar mensajes. Para desencriptar, haz doble clic en el mensaje encriptado, cópialo y pégalo en la vista de desencriptado.',
        'contact_modal_title': 'Contáctanos',
        'contact_modal_email': 'contact@tawalaapp.com',
        'contact_modal_phone': '+1 234 567 890',
        'contact_modal_web': 'www.tawalaapp.com',
        'contact_modal_footer': '¡Estamos aquí para ayudarte! 😊',
        'profile_title': 'Perfil',
        'full_name': 'Nombre completo',
        'phone_number': 'Número de teléfono',
        'email_address': 'Correo electrónico',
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
        'decrypt_message': 'Decrypt message',
        'message_encryption': 'Message Encryption',
        'secure_communications': 'Secure your communications',
        'public_message': 'Public Message',
        'private_message': 'Private Message',
        'encrypted_message_placeholder': 'Encrypted message will appear here...',
        'send_message': 'Send Message',
        'copied_to_clipboard': 'Copied to clipboard',
        'error_no_message': 'Error: No message to send',
        'error_no_chat': 'Error: No chat available',
        'error_not_logged_in': 'Error: Not logged in',
        'error_sending': 'Error sending',
        'message_decryption': 'Message Decryption',
        'reveal_secure_messages': 'Reveal secure messages',
        'encrypted_message': 'Encrypted Message',
        'decrypted_message_placeholder': 'Decrypted message will appear here...',
        'error_enter_encrypted_message': 'Error: Please enter an encrypted message',
        'error_no_message_returned': 'Error: No message returned',
        'error': 'Error',
        'encrypt_modal_title': 'Encrypt Message',
        'encrypt_modal_desc': 'In chat, use 🔒 to encrypt and 🔓 to decrypt messages. To decrypt, double-click the encrypted message, copy it, and paste it into the decrypt view.',
        'contact_modal_title': 'Contact us',
        'contact_modal_email': 'contact@tawalaapp.com',
        'contact_modal_phone': '+1 234 567 890',
        'contact_modal_web': 'www.tawalaapp.com',
        'contact_modal_footer': 'We are here to help you! 😊',
        'profile_title': 'Profile',
        'full_name': 'Full Name',
        'phone_number': 'Phone Number',
        'email_address': 'Email Address',
      },
    };

    return translations[_currentLanguage]?[key] ?? key;
  }
} 