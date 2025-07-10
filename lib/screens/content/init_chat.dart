import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:tawalaapp/providers/language_provider.dart';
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

  @override
  void initState() {
    super.initState();
    _fetchContacts();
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

  Future<void> _fetchContacts() async {
    try {
      final status = await Permission.contacts.request();
      if (!status.isGranted) {
        setState(() {
          error = 'Permiso de contactos denegado.';
          loading = false;
        });
        return;
      }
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

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final languageProvider = context.watch<LanguageProvider>();

    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (error.isNotEmpty) return Scaffold(body: Center(child: Text('Error: $error')));
    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Debes iniciar sesión para ver los usuarios'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Contactos en la app")),
      body: StreamBuilder<QuerySnapshot>(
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
          }).toList();

          if (users.isEmpty) {
            return Center(child: Text(languageProvider.getText('no_chats')));
          }

          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final userData = users[index].data() as Map<String, dynamic>;
              final userId = users[index].id;
              return ListTile(
                selected: userId == selectedUserId,
                onTap: () {
                  setState(() {
                    selectedUserId = userId == selectedUserId ? null : userId;
                  });
                },
                leading: CircleAvatar(
                  backgroundImage: NetworkImage(
                    userData['profileImageUrl'] ?? 'https://images.unsplash.com/photo-1633332755192-727a05c4013d?q=80&w=1480&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D',
                  ),
                ),
                title: Text(userData['fullName'] ?? 'Sin nombre'),
                subtitle: Text(userData['email'] ?? 'Sin email'),
                trailing: userId == selectedUserId
                    ? ElevatedButton(
                        onPressed: () {
                          final selectedUserDoc = users.firstWhere(
                            (doc) => doc.id == selectedUserId,
                            orElse: () => users.first,
                          );
                          if (selectedUserDoc == null) return;
                          final selectedUserData = selectedUserDoc.data() as Map<String, dynamic>;
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ChatScreen(
                                otherUserId: selectedUserId!,
                                otherUserName: selectedUserData['fullName'] ?? 'Sin nombre',
                                otherUserImageUrl: selectedUserData['profileImageUrl'] ?? '',
                              ),
                            ),
                          );
                        },
                        child: Text(languageProvider.getText('start_chat')),
                      )
                    : null,
              );
            },
          );
        },
      ),
    );
  }
} 