import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:tawalaapp/providers/language_provider.dart';
import 'package:tawalaapp/screens/crypt/decrypt.dart';

class EncryptScreen extends StatefulWidget {
  final String? chatId;
  final String? otherUserId;
  final String? otherUserName;
  final String? otherUserImageUrl;

  const EncryptScreen({
    Key? key, 
    this.chatId,
    this.otherUserId,
    this.otherUserName,
    this.otherUserImageUrl,
  }) : super(key: key);

  @override
  State<EncryptScreen> createState() => _EncryptScreenState();
}

class _EncryptScreenState extends State<EncryptScreen> {
  final TextEditingController _publicController = TextEditingController();
  final TextEditingController _privateController = TextEditingController();
  String _encryptedMessage = '';
  bool _isLoading = false;

  Future<void> _encryptMessage() async {
    setState(() {
      _isLoading = true;
      _encryptedMessage = '';
    });
    try {
      final dio = Dio();
      final response = await dio.post(
        'https://tawala.programadoralejandro.com/',
        data: {
          'action': 'hide',
          'public': _publicController.text,
          'private': _privateController.text,
        },
      );
      setState(() {
        _encryptedMessage = response.data['public_with_hidden'] ?? 'Error: No message returned.';
      });
    } catch (e) {
      setState(() {
        _encryptedMessage = 'Error: ${e.toString()}';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _encryptAndSendMessage() async {
    if (_publicController.text.trim().isEmpty && _privateController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.read<LanguageProvider>().getText('error_no_message'))));
      return;
    }

    if (widget.chatId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.read<LanguageProvider>().getText('error_no_chat'))));
      return;
    }

    setState(() {
      _isLoading = true;
      _encryptedMessage = '';
    });

    try {
      // Primero encriptar el mensaje
      final dio = Dio();
      final response = await dio.post(
        'https://tawala.programadoralejandro.com/',
        data: {
          'action': 'hide',
          'public': _publicController.text,
          'private': _privateController.text,
        },
      );
      
      final encryptedMessage = response.data['public_with_hidden'] ?? 'Error: No message returned.';
      
      if (encryptedMessage.startsWith('Error:')) {
        setState(() {
          _encryptedMessage = encryptedMessage;
          _isLoading = false;
        });
        return;
      }

      // Luego enviar el mensaje encriptado al chat
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.read<LanguageProvider>().getText('error_not_logged_in'))));
        return;
      }

      final messagesRef = FirebaseDatabase.instance.ref().child('messages');
      final chatRef = messagesRef.child(widget.chatId!);
      final messageRef = chatRef.child('messages').push();
      
      final message = {
        'text': encryptedMessage,
        'senderId': currentUser.uid,
        'timestamp': ServerValue.timestamp,
      };

      // Actualizar el mensaje y el último mensaje en una sola transacción
      await chatRef.update({
        'messages/${messageRef.key}': message,
        'lastMessage': {
          'text': encryptedMessage,
          'timestamp': message['timestamp'],
          'senderId': message['senderId'],
        },
      });

      // Navegar de vuelta al chat
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _encryptedMessage = 'Error: ${e.toString()}';
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.read<LanguageProvider>().getText('error_sending')}: $e')));
      }
    }
  }

  Future<void> _sendEncryptedMessage() async {
    final languageProvider = context.read<LanguageProvider>();
    
    if (_encryptedMessage.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(languageProvider.getText('error_no_message'))));
      return;
    }

    if (widget.chatId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(languageProvider.getText('error_no_chat'))));
      return;
    }

    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(languageProvider.getText('error_not_logged_in'))));
        return;
      }

      final messagesRef = FirebaseDatabase.instance.ref().child('messages');
      final chatRef = messagesRef.child(widget.chatId!);
      final messageRef = chatRef.child('messages').push();
      
      final message = {
        'text': _encryptedMessage,
        'senderId': currentUser.uid,
        'timestamp': ServerValue.timestamp,
      };

      // Actualizar el mensaje y el último mensaje en una sola transacción
      await chatRef.update({
        'messages/${messageRef.key}': message,
        'lastMessage': {
          'text': _encryptedMessage,
          'timestamp': message['timestamp'],
          'senderId': message['senderId'],
        },
      });

      // Navegar de vuelta al chat
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${languageProvider.getText('error_sending')}: $e')));
      }
    }
  }

  void _copyToClipboard() {
    if (_encryptedMessage.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: _encryptedMessage));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.read<LanguageProvider>().getText('copied_to_clipboard'))));
    }
  }

  @override
  void dispose() {
    _publicController.dispose();
    _privateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = context.watch<LanguageProvider>();
    
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 16),
                // Top bar
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                  ],
                ),
                const SizedBox(height: 8),
                // Desencriptar mensaje
                GestureDetector(
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const DecryptScreen()));
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        languageProvider.getText('decrypt_message'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_forward, size: 20),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Icon
                const Icon(
                  Icons.lock_open,
                  size: 90,
                  color: Colors.black,
                ),
                const SizedBox(height: 24),
                // Title
                Text(
                  languageProvider.getText('message_encryption'),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                // Subtitle
                Text(
                  languageProvider.getText('secure_communications'),
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                // Mensaje Publico
                TextField(
                  controller: _publicController,
                  minLines: 2,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: languageProvider.getText('public_message'),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: Colors.grey),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Mensaje Privado
                TextField(
                  controller: _privateController,
                  minLines: 2,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: languageProvider.getText('private_message'),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: Colors.grey),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Send message button (main button)
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _encryptAndSendMessage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            languageProvider.getText('send_message'),
                            style: const TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
                const SizedBox(height: 24),
                // Encrypted message preview (only show if we have a chat context)
              ],
            ),
          ),
        ),
      ),
    );
  }
} 