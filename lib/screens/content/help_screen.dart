import 'package:flutter/material.dart';
import 'package:tawalaapp/config/routes.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({Key? key}) : super(key: key);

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
                      'Ayuda',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.0),
              child: Text(
                'Encuentra respuestas rápidas o contacta a nuestro equipo.',
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  _HelpTile(
                    icon: Icons.chat_bubble_outline,
                    title: '¿Cómo inicio un chat?',
                    body:
                        'Pulsa el botón + en la pantalla principal, elige un contacto y toca "Iniciar chat".',
                  ),
                  _HelpTile(
                    icon: Icons.lock_outline,
                    title: '¿Cómo encripto un mensaje?',
                    body:
                        'Desde "Sugerido para ti" o Configuración, entra en "Encriptar mensaje" y sigue los pasos.',
                  ),
                  _HelpTile(
                    icon: Icons.attach_file,
                    title: '¿Puedo enviar archivos?',
                    body:
                        'Sí. Dentro de un chat, usa el icono de adjuntar para enviar imágenes o documentos.',
                  ),
                  _HelpTile(
                    icon: Icons.circle_outlined,
                    title: '¿Qué son los estados?',
                    body:
                        'Son publicaciones temporales (24 h) que tus contactos pueden ver en la pestaña Estados.',
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.greenAccent[100],
                      child: const Icon(Icons.compare_arrows),
                    ),
                    title: const Text('Contactar soporte'),
                    textColor: Colors.black,
                    subtitle: const Text('Correo, teléfono y sitio web'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => AppRoutes.openContactUs(context),
                  ),
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.pinkAccent[100],
                      child: const Icon(Icons.lock),
                    ),
                    title: const Text('Cómo funciona la encriptación'),
                    textColor: Colors.black,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => AppRoutes.showEncryptionInfo(context),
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

class _HelpTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _HelpTile({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        leading: Icon(icon, color: Colors.black87),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(body, style: const TextStyle(color: Colors.grey, height: 1.4)),
            ),
          ),
        ],
      ),
    );
  }
}
