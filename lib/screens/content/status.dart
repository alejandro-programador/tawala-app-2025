import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:tawalaapp/providers/language_provider.dart';
import 'package:tawalaapp/providers/contacts_consent_provider.dart';
import 'package:tawalaapp/utils/image_utils.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:tawalaapp/widgets/contacts_consent_dialog.dart';
import 'dart:io';
import 'package:path/path.dart' as path;
import 'package:uuid/uuid.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';

class StatusViewer extends StatefulWidget {
  final List<Map<String, dynamic>> statuses;
  final String userName;
  final String userImageUrl;

  const StatusViewer({
    Key? key,
    required this.statuses,
    required this.userName,
    required this.userImageUrl,
  }) : super(key: key);

  @override
  State<StatusViewer> createState() => _StatusViewerState();
}

class _StatusViewerState extends State<StatusViewer> {
  late PageController _pageController;
  int _currentIndex = 0;
  Timer? _timer;
  bool _isPaused = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    if (!_isPaused) {
      _timer = Timer(const Duration(seconds: 10), () {
        if (_currentIndex < widget.statuses.length - 1) {
          _pageController.nextPage(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          );
        } else {
          Navigator.pop(context);
        }
      });
    }
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
    _startTimer();
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays}d';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m';
    } else {
      return 'now';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Status content
          PageView.builder(
            controller: _pageController,
            onPageChanged: _onPageChanged,
            itemCount: widget.statuses.length,
            itemBuilder: (context, index) {
              final status = widget.statuses[index];
              return GestureDetector(
                onTapDown: (_) {
                  setState(() {
                    _isPaused = true;
                  });
                  _timer?.cancel();
                },
                onTapUp: (_) {
                  setState(() {
                    _isPaused = false;
                  });
                  _startTimer();
                },
                child: InteractiveViewer(
                  child: Image.network(
                    status['originalUrl'] ?? '',
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                              : null,
                          color: Colors.white,
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return const Center(
                        child: Icon(Icons.error_outline, size: 48, color: Colors.red),
                      );
                    },
                  ),
                ),
              );
            },
          ),
          // Header
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.7),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundImage: NetworkImage(widget.userImageUrl),
                    radius: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.userName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          _getTimeAgo((widget.statuses[_currentIndex]['createdAt'] as Timestamp).toDate()),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
          ),
          // Progress indicators
          Positioned(
            top: 80,
            left: 0,
            right: 0,
            child: Row(
              children: List.generate(
                widget.statuses.length,
                (index) => Expanded(
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: index <= _currentIndex
                          ? Colors.white
                          : Colors.white.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StatusScreen extends StatefulWidget {
  const StatusScreen({Key? key}) : super(key: key);

  @override
  State<StatusScreen> createState() => _StatusScreenState();
}

class _StatusScreenState extends State<StatusScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;
  final TextEditingController _searchController = TextEditingController();
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  List<Map<String, dynamic>> _filteredOptions = [];
  
  // Variables para filtrado de contactos
  List<Contact> _contacts = [];
  Set<String> _normalizedContactPhones = {};
  String _contactsError = '';
  bool _contactsLoading = true;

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
            _contactsError = 'Permiso de contactos denegado.';
            _contactsLoading = false;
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
            _contactsError = 'Se requiere permiso de contactos para usar esta función.';
            _contactsLoading = false;
          });
          return;
        }
      }
      
      // Si llegamos aquí, tenemos todos los permisos necesarios
      await _fetchContacts();
    } catch (e) {
      print('Error in _checkContactsPermission: $e');
      setState(() {
        _contactsError = 'Error al verificar permisos: $e';
        _contactsLoading = false;
      });
    }
  }

  Future<void> _fetchContacts() async {
    try {
      final contacts = await FlutterContacts.getContacts(withProperties: true);
      setState(() {
        _contacts = contacts;
        _normalizedContactPhones = getNormalizedContactPhones(contacts);
        _contactsLoading = false;
      });
    } catch (e) {
      setState(() {
        _contactsError = e.toString();
        _contactsLoading = false;
      });
    }
  }

  Future<List<String>> _getUsersInContacts(List<String> userIds) async {
    final List<String> usersInContacts = [];
    
    for (final userId in userIds) {
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .get();
        
        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          final userPhone = userData['phone'] ?? '';
          final normalizedUserPhone = normalizePhone(userPhone);
          if (_normalizedContactPhones.contains(normalizedUserPhone)) {
            usersInContacts.add(userId);
          }
        }
      } catch (e) {
        // Error checking user contact
      }
    }
    
    return usersInContacts;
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

  Future<void> _createStatus() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image == null) return;

      setState(() {
        _isLoading = true;
      });

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Usuario no autenticado');

      // Procesar la imagen para crear thumbnail
      final File originalFile = File(image.path);
      final File thumbnailFile = await ImageUtils.createThumbnail(originalFile);
      
      // Generar nombres únicos para los archivos
      final String fileName = '${const Uuid().v4()}${path.extension(image.path)}';
      final String thumbnailFileName = 'thumb_$fileName';

      // Subir thumbnail a Firebase Storage
      final thumbnailRef = FirebaseStorage.instance.ref().child('status').child(thumbnailFileName);
      await thumbnailRef.putFile(thumbnailFile);
      final thumbnailUrl = await thumbnailRef.getDownloadURL();

      // Subir imagen original a Firebase Storage
      final originalRef = FirebaseStorage.instance.ref().child('status').child(fileName);
      await originalRef.putFile(originalFile);
      final originalUrl = await originalRef.getDownloadURL();

      // Guardar estado en Firestore
      await FirebaseFirestore.instance.collection('status').add({
        'userId': user.uid,
        'thumbnailUrl': thumbnailUrl,
        'originalUrl': originalUrl,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(hours: 24))),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.read<LanguageProvider>().getText('status_created')),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      // Error creating status
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${context.read<LanguageProvider>().getText('error_creating_status')}: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final languageProvider = context.watch<LanguageProvider>();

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
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
              child: Text(
                languageProvider.getText('status'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
              ),
            ),
            // Status list
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('status')
                          .where('expiresAt', isGreaterThan: Timestamp.now())
                          .orderBy('expiresAt', descending: true)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                                const SizedBox(height: 16),
                                Text(
                                  '${languageProvider.getText('error_loading')}: ${snapshot.error}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.red),
                                ),
                              ],
                            ),
                          );
                        }

                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }

                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.circle_outlined, size: 48, color: Colors.grey),
                                const SizedBox(height: 16),
                                Text(
                                  languageProvider.getText('no_status'),
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        // Agrupar estados por usuario
                        final Map<String, List<Map<String, dynamic>>> groupedStatuses = {};
                        for (var doc in snapshot.data!.docs) {
                          final data = doc.data() as Map<String, dynamic>;
                          final userId = data['userId'] as String;
                          if (!groupedStatuses.containsKey(userId)) {
                            groupedStatuses[userId] = [];
                          }
                          groupedStatuses[userId]!.add(data);
                        }

                        return FutureBuilder<List<String>>(
                          future: _getUsersInContacts(groupedStatuses.keys.toList()),
                          builder: (context, usersInContactsSnapshot) {
                            if (usersInContactsSnapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }

                            final usersInContacts = usersInContactsSnapshot.data ?? [];
                            
                            // Filtrar usuarios que están en los contactos
                            final Map<String, List<Map<String, dynamic>>> filteredGroupedStatuses = {};
                            for (final entry in groupedStatuses.entries) {
                              final userId = entry.key;
                              if (usersInContacts.contains(userId)) {
                                filteredGroupedStatuses[userId] = entry.value;
                              }
                            }

                            return ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 8.0),
                              itemCount: filteredGroupedStatuses.length,
                              itemBuilder: (context, index) {
                                final userId = filteredGroupedStatuses.keys.elementAt(index);
                                final userStatuses = filteredGroupedStatuses[userId]!;
                                final latestStatus = userStatuses.first;

                                return FutureBuilder<DocumentSnapshot>(
                                  future: FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(userId)
                                      .get(),
                                  builder: (context, userSnapshot) {
                                    if (!userSnapshot.hasData) {
                                      return const SizedBox.shrink();
                                    }

                                    final userData = userSnapshot.data!.data() as Map<String, dynamic>;
                                    final createdAt = (latestStatus['createdAt'] as Timestamp).toDate();
                                    final timeAgo = _getTimeAgo(createdAt);

                                    return _statusItem(
                                      selected: userId == currentUser?.uid,
                                      name: userData['fullName'] ?? 'Sin nombre',
                                      time: timeAgo,
                                      imageUrl: latestStatus['thumbnailUrl'] ?? '',
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => StatusViewer(
                                              statuses: userStatuses,
                                              userName: userData['fullName'] ?? 'Sin nombre',
                                              userImageUrl: userData['profileImageUrl'] ?? '',
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                  // Ads Slider
                  Container(
                    height: 200,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('ads')
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(child: Text(languageProvider.getText('error_loading')));
                        }

                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }

                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                          return const SizedBox.shrink();
                        }

                        return StatefulBuilder(
                          builder: (context, setState) {
                            return _AdsCarousel(
                              ads: snapshot.data!.docs,
                              languageProvider: languageProvider,
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _createStatus,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.greenAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: _isLoading
                ? const CircularProgressIndicator(color: Colors.black)
                : Text(
                    languageProvider.getText('create_status'),
                    style: const TextStyle(fontSize: 18, color: Colors.black, fontWeight: FontWeight.bold),
                  ),
          ),
        ),
      ),
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    final languageProvider = context.read<LanguageProvider>();

    if (difference.inDays > 0) {
      return '${difference.inDays}d';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m';
    } else {
      return languageProvider.getText('now');
    }
  }

  @override
  void dispose() {
    _removeOverlay();
    _searchController.dispose();
    super.dispose();
  }
}

Widget _statusItem({
  required bool selected,
  required String name,
  required String time,
  required String imageUrl,
  required VoidCallback onTap,
}) {
  return Container(
    margin: const EdgeInsets.symmetric(vertical: 8),
    decoration: BoxDecoration(
      color: selected ? Colors.pinkAccent[200] : Colors.transparent,
      borderRadius: BorderRadius.circular(20),
    ),
    child: ListTile(
      onTap: onTap,
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Colors.grey[300],
          shape: BoxShape.circle,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Image.network(
            imageUrl,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Center(
                child: CircularProgressIndicator(
                  value: loadingProgress.expectedTotalBytes != null
                      ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                      : null,
                  strokeWidth: 2,
                ),
              );
            },
            errorBuilder: (context, error, stackTrace) {
              return const Center(
                child: Icon(
                  Icons.image,
                  color: Colors.grey,
                  size: 24,
                ),
              );
            },
          ),
        ),
      ),
      title: Text(
        name,
        style: const TextStyle(fontWeight: FontWeight.bold),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        time,
        style: const TextStyle(color: Colors.grey),
      ),
    ),
  );
}

class _AdsCarousel extends StatefulWidget {
  final List<QueryDocumentSnapshot> ads;
  final LanguageProvider languageProvider;

  const _AdsCarousel({
    Key? key,
    required this.ads,
    required this.languageProvider,
  }) : super(key: key);

  @override
  State<_AdsCarousel> createState() => _AdsCarouselState();
}

class _AdsCarouselState extends State<_AdsCarousel> {
  late PageController _pageController;
  int _currentPage = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_currentPage < widget.ads.length - 1) {
        _currentPage++;
      } else {
        _currentPage = 0;
      }
      _pageController.animateToPage(
        _currentPage,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        PageView.builder(
          controller: _pageController,
          onPageChanged: (index) {
            setState(() {
              _currentPage = index;
            });
          },
          itemCount: widget.ads.length,
          itemBuilder: (context, index) {
            final ad = widget.ads[index];
            final data = ad.data() as Map<String, dynamic>;
            
            return GestureDetector(
              onTap: () async {
                String urlString = data['website'] ?? '';
                if (urlString.isNotEmpty && !urlString.startsWith('http')) {
                  urlString = 'https://$urlString';
                }
                final url = Uri.parse(urlString);
                if (await canLaunchUrl(url)) {
                  await launchUrl(url, mode: LaunchMode.externalApplication);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No se pudo abrir el enlace')),
                  );
                }
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                height: 250,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  image: DecorationImage(
                    image: NetworkImage(data['imageUrl']),
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.7),
                      ],
                    ),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['name'] ?? '',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      // if (data['description'] != null)
                      //   Text(
                      //     data['description'],
                      //     style: const TextStyle(
                      //       color: Colors.white70,
                      //       fontSize: 12,
                      //     ),
                      //     maxLines: 2,
                      //     overflow: TextOverflow.ellipsis,
                      //   ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        Positioned(
          bottom: 8,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              widget.ads.length,
              (index) => Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _currentPage == index
                      ? Colors.white
                      : Colors.white.withOpacity(0.5),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
} 