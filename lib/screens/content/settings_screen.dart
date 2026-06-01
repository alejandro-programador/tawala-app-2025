import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:tawalaapp/config/routes.dart';
import 'package:tawalaapp/screens/content/user/edit_profile.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;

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
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Expanded(
                    child: Text(
                      'Configuración',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.greenAccent[100],
                      child: const Icon(Icons.person_outline),
                    ),
                    title: const Text('Editar perfil'),
                    textColor: Colors.black,
                    subtitle: const Text('Nombre, teléfono e imagen'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const EditProfileScreen(),
                        ),
                      );
                    },
                  ),
                  SwitchListTile(
                    secondary: CircleAvatar(
                      backgroundColor: Colors.pinkAccent[100],
                      child: const Icon(Icons.notifications_outlined),
                    ),
                    title: const Text('Notificaciones', style: TextStyle(color: Colors.black)),
                    subtitle: const Text('Alertas de mensajes nuevos', style: TextStyle(color: Colors.black)),
                    value: _notificationsEnabled,
                    onChanged: (value) {
                      setState(() => _notificationsEnabled = value);
                    },
                  ),
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.greenAccent[100],
                      child: const Icon(Icons.lock_outline),
                    ),
                    title: const Text('Encriptar mensajes'),
                    textColor: Colors.black,
                    subtitle: const Text('Protege tus conversaciones'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => AppRoutes.showEncryptionInfo(context),
                  ),
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.orange[100],
                      child: const Icon(Icons.help_outline),
                    ),
                    title: const Text('Centro de ayuda'),
                    textColor: Colors.black,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pushNamed(context, AppRoutes.help),
                  ),
                  const Divider(height: 32),
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Colors.red,
                      child: Icon(Icons.logout, color: Colors.white),
                    ),
                    title: const Text(
                      'Cerrar sesión',
                      style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
                    ),
                    onTap: _signOut,
                  ),
                  const SizedBox(height: 16),
                  const Center(
                    child: Text(
                      'Tawala App v1.0.0',
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
