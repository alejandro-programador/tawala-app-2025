import 'package:flutter/material.dart';

/// Ventana informativa sobre el sistema de encriptación por esteganografía.
class EncryptionInfoDialog {
  EncryptionInfoDialog._();

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.lock, color: Colors.pinkAccent, size: 28),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Encriptación de mensajes',
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Tawala incluye un sistema de encriptación y desencriptación '
                'basado en esteganografía para que uses cuando quieras.',
                style: TextStyle(color: Colors.black87, height: 1.45),
              ),
              const SizedBox(height: 16),
              _step(
                icon: Icons.chat_bubble_outline,
                title: 'Encriptar',
                body:
                    'Dentro de un chat, pulsa el icono del candado. Escribe un '
                    'mensaje público (visible para todos) y un mensaje privado '
                    '(el secreto). Al encriptar, el privado se oculta dentro del público.',
              ),
              const SizedBox(height: 12),
              _step(
                icon: Icons.send_outlined,
                title: 'Enviar al chat',
                body:
                    'Puedes enviar el mensaje público encriptado a la conversación. '
                    'En el chat verás un indicador de que el mensaje está protegido.',
              ),
              const SizedBox(height: 12),
              _step(
                icon: Icons.lock_open_outlined,
                title: 'Desencriptar',
                body:
                    'Haz doble toque en un mensaje encriptado del chat para copiarlo '
                    'y abrir la vista de desencriptar, o ve a Desencriptar desde el menú '
                    'y pega el texto para revelar el mensaje privado.',
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.greenAccent.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 20, color: Colors.black87),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Para encriptar y enviar mensajes, abre un chat y usa el candado '
                        'en la barra superior.',
                        style: TextStyle(
                          color: Colors.black87,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'Entendido',
              style: TextStyle(
                color: Colors.pinkAccent,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _step({
    required IconData icon,
    required String title,
    required String body,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: Colors.pinkAccent),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                body,
                style: const TextStyle(color: Colors.black87, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
