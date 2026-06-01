import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:tawalaapp/config/routes.dart';
import 'package:tawalaapp/services/chat_service.dart';
import 'package:tawalaapp/services/encrypted_message_buffer.dart';
import 'package:tawalaapp/services/steganography_service.dart';

class EncryptScreen extends StatefulWidget {
  final String? chatId;
  final String? otherUserId;

  const EncryptScreen({
    Key? key,
    this.chatId,
    this.otherUserId,
  }) : super(key: key);

  @override
  State<EncryptScreen> createState() => _EncryptScreenState();
}

class _EncryptScreenState extends State<EncryptScreen> {
  final _publicController = TextEditingController();
  final _privateController = TextEditingController();
  bool _isLoading = false;
  String? _encryptedResult;

  bool get _canSendToChat =>
      widget.chatId != null &&
      widget.otherUserId != null &&
      _encryptedResult != null &&
      _encryptedResult!.isNotEmpty;

  Future<void> _encrypt() async {
    final public = _publicController.text;
    final private = _privateController.text;

    if (public.trim().isEmpty || private.trim().isEmpty) {
      _showSnack('Completa el mensaje público y el mensaje privado');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final encrypted = SteganographyService.hide(
        publicMessage: public,
        privateMessage: private,
      );
      setState(() {
        _encryptedResult = encrypted;
        _publicController.text = encrypted;
      });
      _showSnack('Mensaje encriptado con esteganografía');
    } catch (e) {
      _showSnack('Error al encriptar: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _sendToChat() async {
    final encrypted = _encryptedResult;
    final user = FirebaseAuth.instance.currentUser;
    if (encrypted == null || user == null || widget.chatId == null) return;

    setState(() => _isLoading = true);
    try {
      final chatRef = ChatService.chatRef(widget.chatId!);
      final messageRef = chatRef.child('messages').push();
      final message = {
        'type': 'stego',
        'text': encrypted,
        'isEncrypted': true,
        'senderId': user.uid,
        'timestamp': ServerValue.timestamp,
      };
      final preview = '🔒 Mensaje encriptado';

      await chatRef.child('messages').child(messageRef.key!).set(message);
      await ChatService.updateLastMessage(
        chatId: widget.chatId!,
        currentUserId: user.uid,
        otherUserId: widget.otherUserId!,
        lastMessage: {
          'text': preview,
          'timestamp': message['timestamp'],
          'senderId': user.uid,
        },
      );

      if (!mounted) return;
      _showSnack('Mensaje encriptado enviado al chat');
      Navigator.of(context).pop();
    } catch (e) {
      _showSnack('No se pudo enviar: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _copyEncrypted() {
    final text = _encryptedResult ?? _publicController.text;
    if (text.isEmpty) return;
    Clipboard.setData(ClipboardData(text: text));
    _showSnack('Mensaje encriptado copiado');
  }

  void _openDecrypt() {
    final text = _encryptedResult ?? _publicController.text;
    if (text.isNotEmpty) {
      EncryptedMessageBuffer.set(text);
    }
    Navigator.pushNamed(context, AppRoutes.decrypt);
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : null,
      ),
    );
  }

  @override
  void dispose() {
    _publicController.dispose();
    _privateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                  ],
                ),
                InkWell(
                  onTap: _openDecrypt,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Desencriptar mensaje',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.pinkAccent,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward, size: 20, color: Colors.pinkAccent),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Icon(Icons.lock_open, size: 90, color: Colors.black),
                const SizedBox(height: 24),
                const Text(
                  'Encriptación de mensajes',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'El mensaje privado se oculta dentro del mensaje público mediante esteganografía.',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _publicController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: _inputDecoration(
                    'Mensaje público (visible para todos)',
                    hint: 'Ej: ¿Quedamos mañana?',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _privateController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: _inputDecoration(
                    'Mensaje privado (se ocultará)',
                    hint: 'El secreto que solo verá quien desencripte',
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _encrypt,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.pinkAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(color: Colors.white),
                          )
                        : const Text(
                            'Encriptar mensaje',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                if (_canSendToChat) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 56,
                    child: OutlinedButton.icon(
                      onPressed: _isLoading ? null : _sendToChat,
                      icon: const Icon(Icons.send),
                      label: const Text('Enviar al chat'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.black,
                        side: const BorderSide(color: Colors.black26),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (_encryptedResult != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.greenAccent.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.lock, size: 20),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'El mensaje público ahora contiene el texto encriptado. Compártelo o envíalo al chat.',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _encryptedResult ?? 'El mensaje encriptado aparecerá en el campo público...',
                        style: TextStyle(
                          color: _encryptedResult != null ? Colors.black : Colors.grey,
                          fontSize: 15,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy, size: 22),
                      onPressed: _copyEncrypted,
                      tooltip: 'Copiar mensaje encriptado',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
    );
  }
}
