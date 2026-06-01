import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:tawalaapp/providers/user_provider.dart';
import 'package:tawalaapp/screens/content/status_viewer.dart';
import 'package:tawalaapp/services/status_service.dart';
import 'package:tawalaapp/widgets/companies_ads_carousel.dart';

class StatusScreen extends StatefulWidget {
  const StatusScreen({Key? key}) : super(key: key);

  @override
  State<StatusScreen> createState() => _StatusScreenState();
}

class _StatusScreenState extends State<StatusScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _isPublishing = false;
  Set<String>? _contactIds;
  bool _contactsReady = false;
  String? _contactsError;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _contactsReady = true;
        _contactsError = 'Debes iniciar sesión';
      });
      return;
    }

    try {
      await StatusService.deleteExpiredOwnedStatuses(user.uid);
      final ids = await StatusService.loadContactUserIds(user.uid);
      if (!mounted) return;
      setState(() {
        _contactIds = ids;
        _contactsReady = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _contactsReady = true;
        _contactsError = e.toString();
      });
    }
  }

  void _showCreateOptions() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Nuevo estado',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Imagen desde galería', style: TextStyle(color: Colors.black)),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Foto con cámara', style: TextStyle(color: Colors.black)),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam_outlined),
              title: const Text('Video (máx. 10 s)', style: TextStyle(color: Colors.black)),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickVideo();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 85);
      if (picked == null) return;
      await _publish(File(picked.path), 'image');
    } catch (e) {
      _showMessage('Error al publicar imagen: $e', isError: true);
    }
  }

  Future<void> _pickVideo() async {
    try {
      final picked = await _picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(seconds: 10),
      );
      if (picked == null) return;

      await _publish(File(picked.path), 'video');
    } catch (e) {
      _showMessage('Error al publicar video: $e', isError: true);
    }
  }

  Future<void> _publish(File file, String type) async {
    setState(() => _isPublishing = true);
    try {
      await StatusService.publishMedia(file: file, type: type);
      _showMessage('Estado publicado (visible 24 h)');
    } catch (e) {
      _showMessage('Error al crear el estado: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  void _showMessage(String text, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  String _timeAgo(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inHours > 0) return 'hace ${diff.inHours} h';
    if (diff.inMinutes > 0) return 'hace ${diff.inMinutes} min';
    return 'ahora';
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
              child: Row(
                children: [
                  Consumer<UserProvider>(
                    builder: (context, userProvider, child) {
                      return CircleAvatar(
                        radius: 17,
                        backgroundImage: userProvider.profileImageUrl != null
                            ? NetworkImage(userProvider.profileImageUrl!)
                            : null,
                        child: userProvider.profileImageUrl == null
                            ? const Icon(Icons.person, size: 20)
                            : null,
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search, size: 22),
                        hintText: 'Buscar estados',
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
            const Divider(height: 1),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
              child: Text(
                'Estados',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                  color: Colors.black,
                ),
              ),
            ),
            // Padding(
            //   padding: const EdgeInsets.symmetric(horizontal: 16.0),
            //   child: Text(
            //     'Estados de personas con las que has chateado.',
            //     style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            //   ),
            // ),
            // const SizedBox(height: 8),
            Expanded(child: _buildStatusList(currentUser)),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _isPublishing ? null : _showCreateOptions,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.greenAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: _isPublishing
                ? const CircularProgressIndicator(color: Colors.black)
                : const Text(
                    'Crear estado',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusList(User? currentUser) {
    if (!_contactsReady) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_contactsError != null) {
      return Center(child: Text(_contactsError!));
    }

    if (currentUser == null || _contactIds == null) {
      return const Center(child: Text('Debes iniciar sesión'));
    }

    return StreamBuilder<List<StatusEntry>>(
      stream: StatusService.activeStatusesStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Error al cargar estados:\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final statuses = snapshot.data ?? [];

        return FutureBuilder<Map<String, Map<String, dynamic>>>(
          key: ValueKey(_contactIds!.join('|')),
          future: StatusService.loadUserProfiles(_contactIds!),
          builder: (context, profilesSnap) {
            if (profilesSnap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final groups = StatusService.buildGroups(
              statuses: statuses,
              allowedUserIds: _contactIds!,
              profiles: profilesSnap.data ?? {},
              currentUserId: currentUser.uid,
            );

            if (groups.isEmpty) {
              return ListView(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(Icons.circle_outlined,
                            size: 56, color: Colors.grey.shade400),
                        const SizedBox(height: 16),
                        const Text(
                          'No hay estados',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Nadie con quien hayas chateado ha publicado un estado '
                          'en las últimas 24 horas.\n\nPulsa "Crear estado" para compartir el tuyo.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  const CompaniesAdsCarousel(),
                ],
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: groups.length + 1,
              itemBuilder: (context, index) {
                if (index == groups.length) {
                  return const CompaniesAdsCarousel();
                }

                final group = groups[index];
                final latest = group.latest;
                final isMe = group.userId == currentUser.uid;

                return _statusItem(
                  selected: isMe,
                  name: isMe ? 'Mi estado' : group.name,
                  time: _timeAgo(latest.createdAt),
                  previewUrl: latest.mediaUrl,
                  isVideo: latest.type == 'video',
                  profileUrl: group.profileImageUrl,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StatusViewerScreen(group: group),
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
  }
}

Widget _statusItem({
  required bool selected,
  required String name,
  required String time,
  required String previewUrl,
  required bool isVideo,
  required String profileUrl,
  required VoidCallback onTap,
}) {
  const defaultAvatar =
      'https://images.unsplash.com/photo-1633332755192-727a05c4013d?q=80&w=1480&auto=format&fit=crop';

  return Container(
    margin: const EdgeInsets.symmetric(vertical: 6),
    decoration: BoxDecoration(
      color: selected ? Colors.pinkAccent.withOpacity(0.15) : Colors.transparent,
      borderRadius: BorderRadius.circular(16),
    ),
    child: ListTile(
      onTap: onTap,
      leading: Stack(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundImage: NetworkImage(
              profileUrl.isNotEmpty ? profileUrl : defaultAvatar,
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.pinkAccent, width: 2),
                borderRadius: BorderRadius.circular(6),
                image: DecorationImage(
                  image: NetworkImage(previewUrl),
                  fit: BoxFit.cover,
                ),
              ),
              child: isVideo
                  ? const Icon(Icons.play_arrow, size: 14, color: Colors.white)
                  : null,
            ),
          ),
        ],
      ),
      title: Text(
        name,
        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
      ),
      subtitle: Text(
        '${isVideo ? 'Video' : 'Foto'} · $time',
        style: TextStyle(color: Colors.grey.shade600),
      ),
      trailing: const Icon(Icons.chevron_right),
    ),
  );
}
