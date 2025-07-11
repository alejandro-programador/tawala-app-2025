import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:tawalaapp/config/routes.dart';
import 'package:tawalaapp/providers/language_provider.dart';
import 'package:tawalaapp/providers/user_provider.dart';
import 'package:tawalaapp/screens/content/calls_page.dart';
import 'package:tawalaapp/screens/crypt/encrypt.dart';
import 'chat.dart';
import 'status.dart';
import 'package:awesome_dialog/awesome_dialog.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final currentUser = FirebaseAuth.instance.currentUser;
  final DatabaseReference _messagesRef = FirebaseDatabase.instance.ref().child('messages');
  int _selectedTabIndex = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args != null && args.containsKey('initialIndex')) {
      setState(() {
        _selectedTabIndex = args['initialIndex'] as int;
      });
    }
  }

  String _getGroupForTab(int index) {
    final languageProvider = context.read<LanguageProvider>();
    switch (index) {
      case 1:
        return languageProvider.getText('work');
      case 2:
        return languageProvider.getText('family');
      case 3:
        return languageProvider.getText('archived');
      default:
        return languageProvider.getText('all');
    }
  }

  void _onTabSelected(int index) {
    if (index == 3) { // Profile tab
      Navigator.pushNamed(context, '/profile');
      return;
    }
    setState(() {
      _selectedTabIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = context.watch<LanguageProvider>();
    
    if (currentUser == null) {
      return const Scaffold(
        body: Center(
          child: Text('Debes iniciar sesión para ver los chats'),
        ),
      );
    }

    final List<Widget> pages = [
      _ChatsPage(
        messagesRef: _messagesRef,
        currentUser: currentUser!,
        selectedTabIndex: _selectedTabIndex,
        onTabChange: (i) => setState(() => _selectedTabIndex = i),
        getGroupForTab: _getGroupForTab,
      ),
      const StatusScreen(),
      const CallsPage(),
      const SizedBox.shrink(), // Placeholder for profile tab since we're navigating instead
    ];

    return Scaffold(
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.pinkAccent,
        unselectedItemColor: Colors.black,
        items: [
          BottomNavigationBarItem(icon: const Icon(Icons.chat), label: languageProvider.getText('chats')),
          BottomNavigationBarItem(icon: const Icon(Icons.circle_outlined), label: languageProvider.getText('status')),
          BottomNavigationBarItem(icon: const Icon(Icons.call), label: languageProvider.getText('calls')),
          BottomNavigationBarItem(icon: const Icon(Icons.person), label: languageProvider.getText('profile')),
        ],
        currentIndex: _selectedTabIndex,
        onTap: _onTabSelected,
      ),
      body: pages[_selectedTabIndex],
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.pushNamed(context, '/init-chat');
        },
        backgroundColor: Colors.black,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}

class _ChatsPage extends StatefulWidget {
  final DatabaseReference messagesRef;
  final User currentUser;
  final int selectedTabIndex;
  final Function(int) onTabChange;
  final String Function(int) getGroupForTab;

  const _ChatsPage({
    Key? key,
    required this.messagesRef,
    required this.currentUser,
    required this.selectedTabIndex,
    required this.onTabChange,
    required this.getGroupForTab,
  }) : super(key: key);

  @override
  State<_ChatsPage> createState() => _ChatsPageState();
}

class _ChatsPageState extends State<_ChatsPage> {
  @override
  Widget build(BuildContext context) {
    final languageProvider = context.watch<LanguageProvider>();
    
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TopBar(),
          const SizedBox(height: 18),
          // Sugerido para ti
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              languageProvider.getText('suggested_for_you'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      AwesomeDialog(
                        context: context,
                        dialogType: DialogType.info,
                        animType: AnimType.rightSlide,
                        title: languageProvider.getText('encrypt_modal_title'),
                        desc: languageProvider.getText('encrypt_modal_desc'),
                        btnOkText: languageProvider.getText('close'),
                        btnOkOnPress: () {},
                        btnOkColor: Colors.pinkAccent,
                        headerAnimationLoop: false,
                        dialogBackgroundColor: const Color(0xFFF7F7F7),
                        titleTextStyle: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 22,
                          color: Colors.pinkAccent,
                        ),
                        descTextStyle: const TextStyle(
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                        padding: const EdgeInsets.all(24),
                      ).show();
                    },
                    icon: const Icon(Icons.lock, color: Colors.black),
                    label: Text(
                      languageProvider.getText('encrypt_message'),
                      style: const TextStyle(color: Colors.black),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFA3F7B5),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      AwesomeDialog(
                        context: context,
                        dialogType: DialogType.noHeader,
                        animType: AnimType.bottomSlide,
                        title: languageProvider.getText('contact_modal_title'),
                        body: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.email, size: 22, color: Colors.pinkAccent),
                                const SizedBox(width: 10),
                                Text(languageProvider.getText('contact_modal_email'), style: const TextStyle(fontSize: 16)),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                const Icon(Icons.phone, size: 22, color: Colors.pinkAccent),
                                const SizedBox(width: 10),
                                Text(languageProvider.getText('contact_modal_phone'), style: const TextStyle(fontSize: 16)),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                const Icon(Icons.language, size: 22, color: Colors.pinkAccent),
                                const SizedBox(width: 10),
                                Text(languageProvider.getText('contact_modal_web'), style: const TextStyle(fontSize: 16)),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Center(
                              child: Text(
                                languageProvider.getText('contact_modal_footer'),
                                style: const TextStyle(fontSize: 15, color: Colors.black54),
                              ),
                            ),
                          ],
                        ),
                        btnOkText: languageProvider.getText('close'),
                        btnOkOnPress: () {},
                        btnOkColor: Colors.pinkAccent,
                        dialogBackgroundColor: const Color(0xFFF7F7F7),
                        titleTextStyle: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 22,
                          color: Colors.pinkAccent,
                        ),
                        padding: const EdgeInsets.all(24),
                      ).show();
                    },
                    icon: const Icon(Icons.contact_support, color: Colors.black),
                    label: Text(
                      languageProvider.getText('contact_us'),
                      style: const TextStyle(color: Colors.black),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFA3F7B5),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Chats
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              languageProvider.getText('chats'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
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
                      widget.onTabChange(index);
                    },
                    tabs: [
                      Tab(text: languageProvider.getText('all')),
                      Tab(text: languageProvider.getText('work')),
                      Tab(text: languageProvider.getText('family')),
                      Tab(text: languageProvider.getText('archived')),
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
              stream: widget.messagesRef.onValue,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error: ${snapshot.error}'),
                  );
                }

                if (!snapshot.hasData || snapshot.data?.snapshot.value == null) {
                  return const Center(
                    child: CircularProgressIndicator(),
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
                      if (!users.containsKey(widget.currentUser.uid)) {
                        return false;
                      }

                      // Si estamos en la pestaña "Todo", mostrar todos los chats
                      if (widget.selectedTabIndex == 0) {
                        return true;
                      }

                      // Obtener el grupo del chat para el usuario actual
                      final userGroups = chatData['userGroups'] as Map<dynamic, dynamic>?;
                      final userGroup = userGroups?[widget.currentUser.uid] as String?;
                      
                      // Comparar con el grupo seleccionado
                      return userGroup == widget.getGroupForTab(widget.selectedTabIndex);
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
                            .firstWhere((uid) => uid != widget.currentUser.uid);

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

class _ProfilePage extends StatelessWidget {
  const _ProfilePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text('Página de Perfil'),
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

class TopBar extends StatefulWidget {
  const TopBar({Key? key}) : super(key: key);

  @override
  State<TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<TopBar> {
  final TextEditingController _searchController = TextEditingController();
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  List<Map<String, dynamic>> _filteredOptions = [];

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

  Future<void> _handleLogout() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (context.mounted) {
        // Limpiar cualquier estado persistente si es necesario
        await Provider.of<UserProvider>(context, listen: false).clearUserData();
        
        // Navegar a la pantalla de login y limpiar el stack de navegación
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
            content: Text(context.read<LanguageProvider>().getText('error_logout')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _updateSearchResults(String value) {
    if (value.isEmpty) {
      _removeOverlay();
      return;
    }

    setState(() {
      _filteredOptions = _searchOptions
          .where((option) =>
              option['title'].toString().toLowerCase().contains(value.toLowerCase()))
          .toList();
    });

    if (_filteredOptions.isNotEmpty) {
      _showOverlay();
    } else {
      _removeOverlay();
    }
  }

  void _showOverlay() {
    _removeOverlay();

    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final size = renderBox.size;

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        width: size.width - 100,
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: Offset(0, size.height + 5),
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: _filteredOptions.length,
                itemBuilder: (context, index) {
                  final option = _filteredOptions[index];
                  return ListTile(
                    leading: Icon(option['icon'] as IconData),
                    title: Text(option['title'] as String),
                    onTap: () {
                      _removeOverlay();
                      Navigator.pushNamed(context, option['route'] as String);
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  void dispose() {
    _removeOverlay();
    _searchController.dispose();
    super.dispose();
  }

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
                  await _handleLogout();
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
            child: CompositedTransformTarget(
              link: _layerLink,
              child: TextField(
                controller: _searchController,
                onChanged: _updateSearchResults,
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