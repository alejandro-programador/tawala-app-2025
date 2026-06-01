import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class ContactUsScreen extends StatelessWidget {
  const ContactUsScreen({Key? key}) : super(key: key);

  static const String supportEmail = 'soporte@tawalaapp.com';
  static const String supportPhone = '+521234567890';
  static const String supportWebsite = 'https://tawalaapp.com';

  Future<void> _launchUri(BuildContext context, Uri uri) async {
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir el enlace')),
      );
    }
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
                      'Contacta con nosotros',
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
                '¿Necesitas ayuda? Escríbenos por cualquiera de estos medios.',
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.greenAccent[100],
                child: const Icon(Icons.email_outlined),
              ),
              title: const Text('Correo electrónico', style: TextStyle(color: Colors.black)),
              subtitle: const Text(supportEmail),
              onTap: () => _launchUri(
                context,
                Uri.parse(
                  'mailto:$supportEmail?subject=${Uri.encodeComponent('Soporte Tawala App')}',
                ),
              ),
            ),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.greenAccent[100],
                child: const Icon(Icons.phone_outlined),
              ),
              title: const Text('Teléfono', style: TextStyle(color: Colors.black)),
              subtitle: const Text(supportPhone),
              onTap: () => _launchUri(context, Uri(scheme: 'tel', path: supportPhone)),
            ),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.greenAccent[100],
                child: const Icon(Icons.language_outlined),
              ),
              title: const Text('Sitio web', style: TextStyle(color: Colors.black)),
              subtitle: const Text(supportWebsite),
              onTap: () => _launchUri(context, Uri.parse(supportWebsite)),
            ),
          ],
        ),
      ),
    );
  }
}
