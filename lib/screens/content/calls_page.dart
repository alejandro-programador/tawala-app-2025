import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tawalaapp/providers/language_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CallsPage extends StatelessWidget {
  const CallsPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final languageProvider = context.watch<LanguageProvider>();
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TopBar(),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: Colors.orange[100],
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    languageProvider.currentLanguage == 'ES'
                        ? 'Esta función está en desarrollo. Pronto podrás hacer y recibir llamadas desde la app.'
                        : 'This feature is under development. Soon you will be able to make and receive calls from the app.',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              languageProvider.currentLanguage == 'ES' ? 'Llamadas recientes' : 'Recent Calls',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              itemCount: 5,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                return ListTile(
                  leading: CircleAvatar(
                    backgroundImage: NetworkImage('https://randomuser.me/api/portraits/men/${index + 10}.jpg'),
                  ),
                  title: Text('Contacto ${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Row(
                    children: [
                      Icon(
                        index % 2 == 0 ? Icons.call_received : Icons.call_made,
                        color: index % 2 == 0 ? Colors.red : Colors.green,
                        size: 18,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        languageProvider.currentLanguage == 'ES' ? 'Hoy, 12:3${index} PM' : 'Today, 12:3${index} PM',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.call, color: Colors.pinkAccent),
                    onPressed: () {},
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class TopBar extends StatelessWidget {
  const TopBar({Key? key}) : super(key: key);

  final List<Map<String, dynamic>> _searchOptions = const [
    {
      'title': 'Encriptar',
      'icon': Icons.lock,
      'route': '/encrypt',
    },
    {
      'title': 'Desencriptar',
      'icon': Icons.lock_open,
      'route': '/decrypt',
    },
    {
      'title': 'Ver Perfil',
      'icon': Icons.person,
      'route': '/profile',
    },
    {
      'title': 'Editar Perfil',
      'icon': Icons.edit,
      'route': '/edit-profile',
    },
    {
      'title': 'Estados',
      'icon': Icons.circle_outlined,
      'route': '/status',
    },
    {
      'title': 'Llamadas',
      'icon': Icons.call,
      'route': '/calls',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final languageProvider = context.watch<LanguageProvider>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
      child: Row(
        children: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.settings),
            onSelected: (String value) async {
              switch (value) {
                case 'profile':
                  Navigator.pushNamed(context, '/profile');
                  break;
                case 'help':
                  // Lógica para ayuda
                  break;
                case 'logout':
                  try {
                    await FirebaseAuth.instance.signOut();
                    if (context.mounted) {
                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        '/login',
                        (route) => false,
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(languageProvider.getText('error_logout')),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                  break;
              }
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              const PopupMenuItem<String>(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person),
                    SizedBox(width: 8),
                    Text('Ver Perfil'),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'help',
                child: Row(
                  children: [
                    Icon(Icons.help),
                    SizedBox(width: 8),
                    Text('Ayuda'),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout),
                    SizedBox(width: 8),
                    Text('Cerrar Sesión'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              onChanged: (value) {
                if (value.isNotEmpty) {
                  final filteredOptions = _searchOptions
                      .where((option) =>
                          option['title'].toString().toLowerCase().contains(value.toLowerCase()))
                      .toList();

                  if (filteredOptions.isNotEmpty) {
                    showDialog(
                      context: context,
                      builder: (BuildContext context) {
                        return AlertDialog(
                          title: Text(languageProvider.getText('search_results')),
                          content: SizedBox(
                            width: double.maxFinite,
                            child: ListView.builder(
                              shrinkWrap: true,
                              itemCount: filteredOptions.length,
                              itemBuilder: (context, index) {
                                final option = filteredOptions[index];
                                return ListTile(
                                  leading: Icon(option['icon'] as IconData),
                                  title: Text(option['title'] as String),
                                  onTap: () {
                                    Navigator.pop(context);
                                    Navigator.pushNamed(context, option['route'] as String);
                                  },
                                );
                              },
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(languageProvider.getText('close')),
                            ),
                          ],
                        );
                      },
                    );
                  }
                }
              },
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search, size: 22),
                hintText: languageProvider.getText('search'),
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 0),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            onPressed: () {
              showDialog(
                context: context,
                builder: (BuildContext context) {
                  return AlertDialog(
                    title: Text('Select Language'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          title: Text('ES'),
                          trailing: languageProvider.currentLanguage == 'ES'
                              ? Icon(Icons.check)
                              : null,
                          onTap: () {
                            languageProvider.setLanguage('ES');
                            Navigator.pop(context);
                          },
                        ),
                        ListTile(
                          title: Text('EN'),
                          trailing: languageProvider.currentLanguage == 'EN'
                              ? Icon(Icons.check)
                              : null,
                          onTap: () {
                            languageProvider.setLanguage('EN');
                            Navigator.pop(context);
                          },
                        ),
                      ],
                    ),
                  );
                },
              );
            },
            icon: Container(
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
          ),
        ],
      ),
    );
  }
} 