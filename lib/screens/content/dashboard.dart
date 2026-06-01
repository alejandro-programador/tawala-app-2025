import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tawalaapp/config/routes.dart';
import 'package:tawalaapp/screens/content/calls.dart';
import 'package:tawalaapp/screens/content/status.dart';
import 'package:tawalaapp/screens/content/user/profile.dart';
import 'package:tawalaapp/services/chat_service.dart';
import 'chat.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final currentUser = FirebaseAuth.instance.currentUser;
  final TextEditingController _searchController = TextEditingController();
  int _selectedTabIndex = 0;
  int _selectedBottomIndex = 0;
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesChatSearch({
    required String contactName,
    required String lastMessageText,
  }) {
    if (_searchQuery.isEmpty) return true;
    final name = contactName.toLowerCase();
    final preview = lastMessageText.toLowerCase();
    return name.contains(_searchQuery) || preview.contains(_searchQuery);
  }

  Future<Map<String, Map<String, dynamic>>> _loadContactProfiles(
    List<String> userIds,
  ) async {
    final uniqueIds = userIds.toSet().where((id) => id.isNotEmpty).toList();
    final profiles = <String, Map<String, dynamic>>{};

    await Future.wait(
      uniqueIds.map((id) async {
        final doc =
            await FirebaseFirestore.instance.collection('users').doc(id).get();
        if (doc.exists && doc.data() != null) {
          profiles[id] = doc.data()!;
        }
      }),
    );

    return profiles;
  }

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

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cerrar sesión', style: TextStyle(color: Colors.black)),
        content: const Text('¿Seguro que deseas salir de tu cuenta?', style: TextStyle(color: Colors.black)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Salir'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false);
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
                          Navigator.pushNamed(context, AppRoutes.settings);
                          break;
                        case 'help':
                          Navigator.pushNamed(context, AppRoutes.help);
                          break;
                        case 'logout':
                          _signOut();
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
                      const PopupMenuItem<String>(
                        value: 'logout',
                        child: Row(
                          children: [
                            Icon(Icons.logout, size: 20),
                            SizedBox(width: 8),
                            Text('Cerrar sesión'),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value.trim().toLowerCase();
                        });
                      },
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search, size: 22),
                        hintText: 'Buscar chats',
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 20),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 0, horizontal: 0),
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
                        onTap: () => AppRoutes.showEncryptionInfo(context),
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
                stream: ChatService.userChatsRef(currentUser!.uid)
                    .orderByChild('lastMessage/timestamp')
                    .onValue,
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

                    final userChats = chats.entries.where((chat) {
                      final chatData = chat.value as Map<dynamic, dynamic>;
                      if (_selectedTabIndex == 0) {
                        return true;
                      }
                      final group = chatData['group'] as String?;
                      return group == _getGroupForTab(_selectedTabIndex);
                    }).toList();

                    userChats.sort((a, b) {
                      final aData = a.value as Map<dynamic, dynamic>;
                      final bData = b.value as Map<dynamic, dynamic>;
                      final aTs = (aData['lastMessage'] as Map?)?['timestamp'];
                      final bTs = (bData['lastMessage'] as Map?)?['timestamp'];
                      final aTimestamp = aTs is int ? aTs : 0;
                      final bTimestamp = bTs is int ? bTs : 0;
                      return bTimestamp.compareTo(aTimestamp);
                    });

                    if (userChats.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.chat_bubble_outline,
                                size: 48, color: Colors.grey),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isEmpty
                                  ? 'No tienes chats activos'
                                  : 'No hay chats en esta categoría',
                              style: const TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      );
                    }

                    final otherUserIds = userChats
                        .map((chat) =>
                            (chat.value as Map<dynamic, dynamic>)['otherUserId']
                                as String?)
                        .whereType<String>()
                        .toList();

                    final profileCacheKey = (List<String>.from(otherUserIds)
                          ..sort())
                        .join('|');

                    return FutureBuilder<Map<String, Map<String, dynamic>>>(
                      key: ValueKey(profileCacheKey),
                      future: _loadContactProfiles(otherUserIds),
                      builder: (context, profilesSnapshot) {
                        if (profilesSnapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }

                        final profiles = profilesSnapshot.data ?? {};

                        final filteredChats = userChats.where((chat) {
                          final chatData = chat.value as Map<dynamic, dynamic>;
                          final otherUserId =
                              chatData['otherUserId'] as String?;
                          if (otherUserId == null) return false;

                          final lastMessage = chatData['lastMessage']
                                  as Map<dynamic, dynamic>? ??
                              {};
                          final lastMessageText =
                              lastMessage['text']?.toString() ?? '';
                          final userData = profiles[otherUserId];
                          final contactName =
                              userData?['fullName']?.toString() ?? 'Sin nombre';

                          return _matchesChatSearch(
                            contactName: contactName,
                            lastMessageText: lastMessageText,
                          );
                        }).toList();

                        if (filteredChats.isEmpty) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.search_off,
                                    size: 48, color: Colors.grey),
                                const SizedBox(height: 16),
                                Text(
                                  _searchQuery.isEmpty
                                      ? 'No tienes chats activos'
                                      : 'No hay chats que coincidan con "$_searchQuery"',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          );
                        }

                        return ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          itemCount: filteredChats.length,
                          itemBuilder: (context, index) {
                            try {
                              final chat = filteredChats[index];
                              final chatData =
                                  chat.value as Map<dynamic, dynamic>;
                              final lastMessage = chatData['lastMessage']
                                      as Map<dynamic, dynamic>? ??
                                  {};
                              final otherUserId =
                                  chatData['otherUserId'] as String?;
                              if (otherUserId == null) {
                                return const SizedBox.shrink();
                              }

                              final userData = profiles[otherUserId];
                              if (userData == null) {
                                return const SizedBox.shrink();
                              }

                              const defaultAvatar =
                                  'https://images.unsplash.com/photo-1633332755192-727a05c4013d?q=80&w=1480&auto=format&fit=crop';

                              final lastMessageText =
                                  lastMessage['text']?.toString() ?? '';
                              final lastMessageTime = _formatChatTime(
                                lastMessage['timestamp'],
                              );

                              return _chatItem(
                                selected: false,
                                unread: 0,
                                name: userData['fullName'] ?? 'Sin nombre',
                                lastMessage: lastMessageText,
                                time: lastMessageTime,
                                imageUrl: userData['profileImageUrl']
                                        ?.toString() ??
                                    defaultAvatar,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => ChatScreen(
                                        otherUserId: otherUserId,
                                        otherUserName:
                                            userData['fullName'] ?? 'Sin nombre',
                                        otherUserImageUrl:
                                            userData['profileImageUrl']
                                                    ?.toString() ??
                                                defaultAvatar,
                                      ),
                                    ),
                                  );
                                },
                              );
                            } catch (e) {
                              print('Error al construir chat item: $e');
                              return const SizedBox.shrink();
                            }
                          },
                        );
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

String _formatChatTime(dynamic timestamp) {
  if (timestamp is int) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
  return '';
}

Widget _chatItem({
  required bool selected,
  required int unread,
  required String name,
  required String lastMessage,
  required String time,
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
      title: Text(
        name,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: Colors.black,
          fontSize: 16,
        ),
      ),
      subtitle: Text(
        lastMessage.isNotEmpty ? lastMessage : 'Sin mensajes',
        style: TextStyle(
          color: Colors.grey.shade500,
          fontSize: 14,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            time,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.black,
              fontWeight: FontWeight.w500,
            ),
          ),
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