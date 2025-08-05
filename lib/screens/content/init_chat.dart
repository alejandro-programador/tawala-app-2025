import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:tawalaapp/providers/language_provider.dart';
import 'package:tawalaapp/providers/contacts_consent_provider.dart';
import 'package:tawalaapp/widgets/contacts_consent_dialog.dart';
import 'chat.dart';

class InitChatScreen extends StatefulWidget {
  const InitChatScreen({Key? key}) : super(key: key);

  @override
  State<InitChatScreen> createState() => _InitChatScreenState();
}

class _InitChatScreenState extends State<InitChatScreen> {
  List<Contact> _contacts = [];
  Set<String> _normalizedContactPhones = {};
  String error = '';
  bool loading = true;
  String? selectedUserId;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    _checkContactsPermission();
  }

  String normalizePhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 9) {
      return digits.substring(digits.length - 9);
    } else if (digits.length >= 8) {
      return digits.substring(digits.length - 8);
    }
    return digits;
  }

  Set<String> getNormalizedContactPhones(List<Contact> contacts) {
    final Set<String> normalizedPhones = {};
    for (final contact in contacts) {
      for (final phone in contact.phones) {
        normalizedPhones.add(normalizePhone(phone.number));
      }
    }
    return normalizedPhones;
  }

  Future<void> _checkContactsPermission() async {
    try {
      // Verificar permiso del sistema primero
      final status = await Permission.contacts.status;
      if (!status.isGranted) {
        final requestResult = await Permission.contacts.request();
        if (!requestResult.isGranted) {
          setState(() {
            error = 'Permiso de contactos denegado.';
            loading = false;
          });
          return;
        }
      }

      // Si tenemos permiso del sistema, verificar consentimiento de la app
      final consentProvider = Provider.of<ContactsConsentProvider>(context, listen: false);
      
      // Asegurar que el provider esté cargado
      await consentProvider.ensureLoaded();
      
      if (!consentProvider.hasConsent) {
        // Mostrar diálogo de consentimiento
        final result = await ContactsConsentDialog.show(context);
        if (result != true) {
          setState(() {
            error = 'Se requiere permiso de contactos para usar esta función.';
            loading = false;
          });
          return;
        }
      }
      
      // Si llegamos aquí, tenemos todos los permisos necesarios
      await _fetchContacts();
    } catch (e) {
      print('Error in _checkContactsPermission: $e');
      setState(() {
        error = 'Error al verificar permisos: $e';
        loading = false;
      });
    }
  }

  Future<void> _fetchContacts() async {
    try {
      final contacts = await FlutterContacts.getContacts(withProperties: true);
      setState(() {
        _contacts = contacts;
        _normalizedContactPhones = getNormalizedContactPhones(contacts);
        loading = false;
      });
    } catch (e) {
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  void _startChatWithSelectedUser() async {
    if (selectedUserId == null) return;
    
    try {
      // Obtener los datos del usuario seleccionado desde Firestore
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(selectedUserId)
          .get();
      
      if (!userDoc.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Usuario no encontrado')),
        );
        return;
      }
      
      final userData = userDoc.data() as Map<String, dynamic>;
      
      // Navegar a la pantalla de chat
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(
            otherUserId: selectedUserId!,
            otherUserName: userData['fullName'] ?? 'Sin nombre',
            otherUserImageUrl: userData['profileImageUrl'] ?? '',
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al iniciar chat: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final languageProvider = context.watch<LanguageProvider>();
    final consentProvider = context.watch<ContactsConsentProvider>();

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Debes iniciar sesión para ver los usuarios'),
        ),
      );
    }

    if (loading || consentProvider.isLoading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Cargando contactos...'),
            ],
          ),
        ),
      );
    }

    if (error.isNotEmpty) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text('Error: $error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    loading = true;
                    error = '';
                  });
                  _checkContactsPermission();
                },
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: TextField(
                      onChanged: (value) {
                        setState(() {
                          searchQuery = value;
                        });
                      },
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search, size: 22),
                        hintText: languageProvider.getText('search_contacts'),
                        contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 0),
                        filled: true,
                        fillColor: Colors.grey[100],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  PopupMenuButton<String>(
                    offset: const Offset(0, 40),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3C0),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          languageProvider.currentLanguage,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                    ),
                    onSelected: (String language) {
                      languageProvider.setLanguage(language);
                    },
                    itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                      PopupMenuItem<String>(
                        value: 'ES',
                        child: Row(
                          children: [
                            Text('ES', style: TextStyle(
                              fontWeight: languageProvider.currentLanguage == 'ES' ? FontWeight.bold : FontWeight.normal,
                            )),
                            if (languageProvider.currentLanguage == 'ES')
                              const Padding(
                                padding: EdgeInsets.only(left: 8.0),
                                child: Icon(Icons.check, size: 16),
                              ),
                          ],
                        ),
                      ),
                      PopupMenuItem<String>(
                        value: 'EN',
                        child: Row(
                          children: [
                            Text('EN', style: TextStyle(
                              fontWeight: languageProvider.currentLanguage == 'EN' ? FontWeight.bold : FontWeight.normal,
                            )),
                            if (languageProvider.currentLanguage == 'EN')
                              const Padding(
                                padding: EdgeInsets.only(left: 8.0),
                                child: Icon(Icons.check, size: 16),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                languageProvider.getText('start_chat'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
              ),
            ),
            const SizedBox(height: 12),
            // Contact list
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('users').snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Error al cargar usuarios: ${snapshot.error}'));
                  }
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final users = (snapshot.data?.docs ?? []).where((doc) {
                    final userData = doc.data() as Map<String, dynamic>;
                    final userPhone = userData['phone'] ?? '';
                    final normalizedUserPhone = normalizePhone(userPhone);
                    return _normalizedContactPhones.contains(normalizedUserPhone);
                  }).where((doc) {
                    if (searchQuery.isEmpty) return true;
                    final userData = doc.data() as Map<String, dynamic>;
                    final name = (userData['fullName'] ?? '').toString().toLowerCase();
                    final email = (userData['email'] ?? '').toString().toLowerCase();
                    final query = searchQuery.toLowerCase();
                    return name.contains(query) || email.contains(query);
                  }).toList();
                  if (users.isEmpty) {
                    return Center(child: Text(languageProvider.getText('no_chats')));
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    itemCount: users.length,
                    itemBuilder: (context, index) {
                      final userData = users[index].data() as Map<String, dynamic>;
                      final userId = users[index].id;
                      final isSelected = userId == selectedUserId;
                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.pinkAccent : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          selected: false,
                          selectedTileColor: Colors.transparent,
                          onTap: () {
                            setState(() {
                              selectedUserId = isSelected ? null : userId;
                            });
                          },
                          leading: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              image: DecorationImage(
                                image: NetworkImage(
                                  userData['profileImageUrl'] ?? 'https://images.unsplash.com/photo-1633332755192-727a05c4013d?q=80&w=1480&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D'
                                ),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          title: Text(
                            userData['fullName'] ?? 'Sin nombre',
                            style: TextStyle(
                              color: isSelected ? Colors.white : Colors.black,
                            ),
                          ),
                          subtitle: Text(
                            userData['email'] ?? 'Sin email',
                            style: TextStyle(
                              color: isSelected ? Colors.white70 : Colors.grey,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            // Botón de iniciar chat - fuera del StreamBuilder
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: selectedUserId != null ? () {
                    _startChatWithSelectedUser();
                  } : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: selectedUserId != null ? Colors.greenAccent : Colors.grey,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    languageProvider.getText('start_chat'),
                    style: const TextStyle(fontSize: 18, color: Colors.black, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
} 