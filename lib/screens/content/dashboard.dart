import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tawalaapp/config/routes.dart';
import 'package:tawalaapp/screens/content/calls.dart';
import 'package:tawalaapp/screens/content/status.dart';
import 'package:tawalaapp/screens/content/user/profile.dart';
import 'chat.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final currentUser = FirebaseAuth.instance.currentUser;
  final DatabaseReference _messagesRef = FirebaseDatabase.instance.ref().child('messages');
  int _selectedTabIndex = 0;
  int _selectedBottomIndex = 0;

  String _getGroupForTab(int index) {
    switch (index) {
      case 1:
        return 'Trabajo';
      case 2:
        return 'Familia';
      case 3:
        return 'Archivado';
      default:
        return 'Todo';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (currentUser == null) {
      return const Scaffold(
        body: Center(
          child: Text('Debes iniciar sesión para ver los chats'),
        ),
      );
    }

    return Scaffold(
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.pinkAccent,
        unselectedItemColor: Colors.black,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chats'),
          BottomNavigationBarItem(icon: Icon(Icons.circle_outlined), label: 'Estados'),
          BottomNavigationBarItem(icon: Icon(Icons.call), label: 'Llamadas'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Perfil'),
        ],
        currentIndex: _selectedBottomIndex,
        onTap: (index) {
          setState(() {
            _selectedBottomIndex = index;
          });
        },
      ),
      body: IndexedStack(
        index: _selectedBottomIndex,
        children: [
          _buildChatsTab(),
          const StatusScreen(),
          const CallsScreen(),
          const ProfileScreen(showBackButton: false),
        ],
      ),
      floatingActionButton: _selectedBottomIndex == 0
          ? FloatingActionButton(
              onPressed: () {
                Navigator.pushNamed(context, '/init-chat');
              },
              backgroundColor: Colors.black,
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildChatsTab() {
    return SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
              child: Row(
                children: [
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.settings, size: 22),
                    onSelected: (String value) {
                      switch (value) {
                        case 'profile':
                          Navigator.pushNamed(context, AppRoutes.profile);
                          break;
                        case 'settings':
                          // Implementar configuración
                          break;
                        case 'help':
                          // Implementar ayuda
                          break;
                      }
                    },
                    itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                      const PopupMenuItem<String>(
                        value: 'profile',
                        child: Row(
                          children: [
                            Icon(Icons.person, size: 20),
                            SizedBox(width: 8),
                            Text('Mi Perfil'),
                          ],
                        ),
                      ),
                      const PopupMenuItem<String>(
                        value: 'settings',
                        child: Row(
                          children: [
                            Icon(Icons.settings, size: 20),
                            SizedBox(width: 8),
                            Text('Configuración'),
                          ],
                        ),
                      ),
                      const PopupMenuItem<String>(
                        value: 'help',
                        child: Row(
                          children: [
                            Icon(Icons.help_outline, size: 20),
                            SizedBox(width: 8),
                            Text('Ayuda'),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search, size: 22),
                        hintText: 'Buscar',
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
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3C0),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Text(
                        'ES',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Sugerido para ti
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: const Text(
                'Sugerido para ti',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 70,
                      decoration: BoxDecoration(
                        color: Colors.greenAccent[100],
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: InkWell(
                        onTap: () => AppRoutes.openEncrypt(context),
                        borderRadius: BorderRadius.circular(16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.lock, size: 28),
                            SizedBox(height: 4),
                            Text('Encriptar Mensaje', style: TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      height: 70,
                      decoration: BoxDecoration(
                        color: Colors.greenAccent[100],
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: InkWell(
                        onTap: () => AppRoutes.openContactUs(context),
                        borderRadius: BorderRadius.circular(16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.compare_arrows, size: 28),
                            SizedBox(height: 4),
                            Text('Contacta con nosotros', style: TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            // Chats
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'Chats',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
              ),
            ),
            // Tabs
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: DefaultTabController(
                length: 4,
                child: Column(
                  children: [
                    TabBar(
                      labelColor: Colors.black,
                      unselectedLabelColor: Colors.grey,
                      indicatorColor: Colors.black,
                      isScrollable: true,
                      onTap: (index) {
                        setState(() {
                          _selectedTabIndex = index;
                        });
                      },
                      tabs: const [
                        Tab(text: 'Todo'),
                        Tab(text: 'Trabajo'),
                        Tab(text: 'Familia'),
                        Tab(text: 'Archivado'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Chat list
            Expanded(
              child: StreamBuilder(
                stream: _messagesRef.orderByChild('lastMessage/timestamp').onValue,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    print('Error en StreamBuilder: ${snapshot.error}');
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, color: Colors.red, size: 48),
                          const SizedBox(height: 16),
                          Text(
                            'Error al cargar los chats: ${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.red),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              setState(() {}); // Forzar actualización
                            },
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data?.snapshot.value == null) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.chat_bubble_outline, size: 48, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            'No hay chats disponibles',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    );
                  }

                  try {
                    final chats = Map<String, dynamic>.from(
                      (snapshot.data!.snapshot.value as Map<dynamic, dynamic>)
                          .map((key, value) => MapEntry(key.toString(), value)),
                    );

                    // Filtrar chats donde el usuario actual es participante
                    final userChats = chats.entries.where((chat) {
                      try {
                        final chatData = chat.value as Map<dynamic, dynamic>;
                        final users = chatData['users'] as Map<dynamic, dynamic>;
                        
                        // Verificar si el usuario es participante del chat
                        if (!users.containsKey(currentUser!.uid)) {
                          return false;
                        }

                        // Si estamos en la pestaña "Todo", mostrar todos los chats
                        if (_selectedTabIndex == 0) {
                          return true;
                        }

                        // Obtener el grupo del chat para el usuario actual
                        final userGroups = chatData['userGroups'] as Map<dynamic, dynamic>?;
                        final userGroup = userGroups?[currentUser!.uid] as String?;
                        
                        // Comparar con el grupo seleccionado
                        return userGroup == _getGroupForTab(_selectedTabIndex);
                      } catch (e) {
                        print('Error al procesar chat ${chat.key}: $e');
                        return false;
                      }
                    }).toList();

                    // Ordenar por timestamp del último mensaje (descendente)
                    userChats.sort((a, b) {
                      try {
                        final aTimestamp = (a.value['lastMessage']['timestamp'] as int?) ?? 0;
                        final bTimestamp = (b.value['lastMessage']['timestamp'] as int?) ?? 0;
                        return bTimestamp.compareTo(aTimestamp);
                      } catch (e) {
                        print('Error al ordenar chats: $e');
                        return 0;
                      }
                    });

                    if (userChats.isEmpty) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.chat_bubble_outline, size: 48, color: Colors.grey),
                            SizedBox(height: 16),
                            Text(
                              'No tienes chats activos',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      itemCount: userChats.length,
                      itemBuilder: (context, index) {
                        try {
                          final chat = userChats[index];
                          final chatData = chat.value as Map<dynamic, dynamic>;
                          final lastMessage = chatData['lastMessage'] as Map<dynamic, dynamic>;
                          final otherUserId = (chatData['users'] as Map<dynamic, dynamic>)
                              .keys
                              .firstWhere((uid) => uid != currentUser!.uid);

                          return FutureBuilder<DocumentSnapshot>(
                            future: FirebaseFirestore.instance.collection('users').doc(otherUserId).get(),
                            builder: (context, userSnapshot) {
                              if (!userSnapshot.hasData) {
                                return const SizedBox.shrink();
                              }

                              final userData = userSnapshot.data!.data() as Map<String, dynamic>;
                              final unreadCount = 0;

                              return _chatItem(
                                selected: false,
                                unread: unreadCount,
                                name: userData['fullName'] ?? 'Sin nombre',
                                lastMessage: lastMessage['text'] ?? '',
                                imageUrl: userData['profileImageUrl'] ?? 'https://images.unsplash.com/photo-1633332755192-727a05c4013d?q=80&w=1480&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D',
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => ChatScreen(
                                        otherUserId: otherUserId,
                                        otherUserName: userData['fullName'] ?? 'Sin nombre',
                                        otherUserImageUrl: userData['profileImageUrl'] ?? 'https://images.unsplash.com/photo-1633332755192-727a05c4013d?q=80&w=1480&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D',
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          );
                        } catch (e) {
                          print('Error al construir chat item: $e');
                          return const SizedBox.shrink();
                        }
                      },
                    );
                  } catch (e) {
                    print('Error al procesar datos: $e');
                    return Center(
                      child: Text('Error al procesar los datos: $e'),
                    );
                  }
                },
              ),
            ),
          ],
        ),
    );
  }
}

Widget _chatItem({
  required bool selected,
  required int unread,
  required String name,
  required String lastMessage,
  required String imageUrl,
  required VoidCallback onTap,
}) {
  return Container(
    margin: const EdgeInsets.symmetric(vertical: 6),
    decoration: BoxDecoration(
      color: selected ? Colors.pinkAccent[100] : Colors.transparent,
      borderRadius: BorderRadius.circular(16),
    ),
    child: ListTile(
      onTap: onTap,
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          image: DecorationImage(
            image: NetworkImage(imageUrl),
            fit: BoxFit.cover,
          ),
        ),
      ),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(
        lastMessage,
        style: TextStyle(color: selected ? Colors.white : Colors.black),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const Text('02:11', style: TextStyle(fontSize: 13, color: Colors.grey)),
          if (unread > 0)
            Container(
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: selected ? Colors.pink[300] : Colors.pinkAccent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('$unread', style: const TextStyle(color: Colors.white, fontSize: 13)),
            ),
        ],
      ),
    ),
  );
} 