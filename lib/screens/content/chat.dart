import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/services.dart';
import 'package:tawalaapp/screens/crypt/decrypt.dart';

class ChatScreen extends StatefulWidget {
  final String otherUserId;
  final String otherUserName;
  final String otherUserImageUrl;

  const ChatScreen({
    super.key,
    required this.otherUserId,
    required this.otherUserName,
    required this.otherUserImageUrl,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final DatabaseReference _messagesRef = FirebaseDatabase.instance.ref().child('messages');
  final currentUser = FirebaseAuth.instance.currentUser;
  late String chatId;
  late DatabaseReference _chatRef;

  @override
  void initState() {
    super.initState();
    // Crear un ID único para el chat entre los dos usuarios
    chatId = _getChatId(currentUser!.uid, widget.otherUserId);
    _chatRef = _messagesRef.child(chatId);
    _initializeChat();
  }

  String _getChatId(String uid1, String uid2) {
    // Asegurarse de que el chatId siempre tenga el mismo formato
    final sortedIds = [uid1, uid2]..sort();
    return '${sortedIds[0]}-${sortedIds[1]}';
  }

  Future<void> _initializeChat() async {
    // Verificar si el chat ya existe
    final chatSnapshot = await _chatRef.get();
    if (!chatSnapshot.exists) {
      // Si no existe, crear la estructura inicial del chat
      await _chatRef.set({
        'users': {
          currentUser!.uid: true,
          widget.otherUserId: true,
        },
        'lastMessage': {
          'text': '',
          'timestamp': ServerValue.timestamp,
          'senderId': currentUser!.uid,
        },
        'createdAt': ServerValue.timestamp,
      });
    }
  }

  // Función para limpiar el texto pegado
  String _cleanPastedText(String text) {
    // Si el texto parece ser un mensaje encriptado, no lo limpies
    if (_isEncryptedMessage(text)) {
      return text; // Mantener exactamente como está
    }
    
    // Solo limpiar texto normal
    // Eliminar espacios en blanco al inicio y final
    text = text.trim();
    
    // Eliminar caracteres de nueva línea y tabulaciones
    text = text.replaceAll(RegExp(r'[\n\r\t]'), ' ');
    
    // Eliminar espacios múltiples consecutivos, pero mantener espacios simples
    text = text.replaceAll(RegExp(r'\s{2,}'), ' ');
    
    return text;
  }

  void _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    // Preservar mensajes encriptados exactamente como están
    final messageText = _messageController.text.trim();
    final finalText = _isEncryptedMessage(messageText) ? messageText : _cleanPastedText(messageText);

    final messageRef = _chatRef.child('messages').push();
    final message = {
      'text': finalText,
      'senderId': currentUser!.uid,
      'timestamp': ServerValue.timestamp,
    };

    // Actualizar el mensaje y el último mensaje en una sola transacción
    await _chatRef.update({
      'messages/${messageRef.key}': message,
      'lastMessage': {
        'text': finalText,
        'timestamp': message['timestamp'],
        'senderId': message['senderId'],
      },
    });

    _messageController.clear();
  }

  // Función para detectar si un mensaje está encriptado
  bool _isEncryptedMessage(String message) {
    // Detectar mensajes encriptados por patrones comunes
    // Los mensajes encriptados suelen tener caracteres especiales o patrones específicos
    return message.contains('🔒') ||
           message.contains('lock') ||
           message.contains('encrypted') ||
           message.contains('encriptado') ||
           message.contains('Error:') || // Mensajes de error de la API
           message.contains('public_with_hidden') || // Respuesta de la API
           message.contains('tawala.programadoralejandro.com') || // URL de la API
           message.contains('action') || // Parámetros de la API
           message.contains('hide') || // Acción de encriptación
           message.contains('reveal') || // Acción de desencriptación
           message.length > 100 || // Mensajes muy largos suelen estar encriptados
           // Detectar mensajes que contienen caracteres especiales típicos de encriptación
           message.contains('[') && message.contains(']') ||
           message.contains('{') && message.contains('}') ||
           message.contains('"') && message.contains('"') ||
           // Detectar mensajes que parecen JSON o respuestas de API
           (message.startsWith('{') && message.endsWith('}')) ||
           (message.startsWith('[') && message.endsWith(']')) ||
           // Detectar mensajes con muchos caracteres especiales
           message.split('').where((char) => !RegExp(r'[a-zA-Z0-9\s]').hasMatch(char)).length > 10;
  }

  // Función para copiar mensaje al portapapeles
  void _copyMessageToClipboard(String message) {
    Clipboard.setData(ClipboardData(text: message));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Mensaje copiado al portapapeles'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      image: DecorationImage(
                        image: NetworkImage(widget.otherUserImageUrl),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.otherUserName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const Text('Online', style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert),
                    onSelected: (String value) async {
                      String? selectedGroup;
                      if (value == 'trabajo') {
                        selectedGroup = 'Trabajo';
                      } else if (value == 'familia') {
                        selectedGroup = 'Familia';
                      } else if (value == 'archivado') {
                        selectedGroup = 'Archivado';
                      } else if (value == 'ninguno') {
                        selectedGroup = null;
                      }

                      // Actualizar el grupo del chat para el usuario actual
                      await _chatRef.child('userGroups').child(currentUser!.uid).set(selectedGroup);
                      
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(selectedGroup != null 
                              ? 'Chat movido a $selectedGroup' 
                              : 'Chat movido a Todos'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                      const PopupMenuItem<String>(
                        value: 'trabajo',
                        child: Row(
                          children: [
                            Icon(Icons.work, color: Colors.blue),
                            SizedBox(width: 8),
                            Text('Trabajo'),
                          ],
                        ),
                      ),
                      const PopupMenuItem<String>(
                        value: 'familia',
                        child: Row(
                          children: [
                            Icon(Icons.family_restroom, color: Colors.green),
                            SizedBox(width: 8),
                            Text('Familia'),
                          ],
                        ),
                      ),
                      const PopupMenuItem<String>(
                        value: 'archivado',
                        child: Row(
                          children: [
                            Icon(Icons.archive, color: Colors.orange),
                            SizedBox(width: 8),
                            Text('Archivado'),
                          ],
                        ),
                      ),
                      const PopupMenuItem<String>(
                        value: 'ninguno',
                        child: Row(
                          children: [
                            Icon(Icons.folder_open, color: Colors.grey),
                            SizedBox(width: 8),
                            Text('Sin grupo'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Chat messages
            Expanded(
              child: StreamBuilder(
                stream: _chatRef.child('messages').orderByChild('timestamp').onValue,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  if (!snapshot.hasData || snapshot.data?.snapshot.value == null) {
                    return const Center(child: Text('No hay mensajes'));
                  }

                  final messages = Map<String, dynamic>.from(
                    (snapshot.data!.snapshot.value as Map<dynamic, dynamic>)
                        .map((key, value) => MapEntry(key.toString(), value)),
                  );

                  final messageList = messages.entries.toList()
                    ..sort((a, b) => (a.value['timestamp'] as int).compareTo(b.value['timestamp'] as int));

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: messageList.length,
                    itemBuilder: (context, index) {
                      final message = messageList[index].value as Map<dynamic, dynamic>;
                      final isMe = message['senderId'] == currentUser!.uid;
                      final messageText = message['text'].toString();
                      final isEncrypted = _isEncryptedMessage(messageText);

                      return Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: GestureDetector(
                          onDoubleTap: isEncrypted ? () => _copyMessageToClipboard(messageText) : null,
                          child: _messageBubble(
                            text: messageText,
                            time: _formatTimestamp(message['timestamp'] as int),
                            isMe: isMe,
                            isEncrypted: isEncrypted,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            // Message input
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.pinkAccent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.attach_file, color: Colors.white),
                      onPressed: () {},
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      maxLines: 5,
                      minLines: 1,
                      textInputAction: TextInputAction.newline,
                      keyboardType: TextInputType.multiline,
                      enableInteractiveSelection: false,
                      onChanged: (value) {
                        // Solo limpiar si no es un mensaje encriptado
                        if (!_isEncryptedMessage(value)) {
                          if (value != _cleanPastedText(value)) {
                            final cleanedValue = _cleanPastedText(value);
                            if (cleanedValue != value) {
                              _messageController.value = TextEditingValue(
                                text: cleanedValue,
                                selection: TextSelection.fromPosition(
                                  TextPosition(offset: cleanedValue.length),
                                ),
                              );
                            }
                          }
                        }
                      },
                      decoration: InputDecoration(
                        hintText: 'Escribe un mensaje...',
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        // Agregar botones de pegar y desencriptar
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.lock_open, size: 20),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const DecryptScreen(),
                                  ),
                                );
                              },
                              tooltip: 'Decrypt message',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.greenAccent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.black),
                      onPressed: _sendMessage,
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

  String _formatTimestamp(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }
}

Widget _messageBubble({required String text, required String time, required bool isMe, bool isEncrypted = false}) {
  return Container(
    constraints: const BoxConstraints(maxWidth: 260),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: isEncrypted 
          ? const Color(0xFFE8F5E8) // Verde muy claro para mensajes encriptados
          : (isMe ? Colors.greenAccent : Colors.white),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        if (!isMe)
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
      ],
      border: isEncrypted 
          ? Border.all(color: const Color(0xFF4CAF50), width: 1) // Borde verde para mensajes encriptados
          : null,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isEncrypted) 
              const Icon(
                Icons.lock,
                size: 14,
                color: Color(0xFF4CAF50),
              ),
            if (isEncrypted) 
              const SizedBox(width: 4),
            Flexible(
              child: Text(
                text,
                style: TextStyle(
                  color: isEncrypted ? const Color(0xFF2E7D32) : Colors.black, // Verde oscuro para texto encriptado
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              time,
              style: TextStyle(
                color: isEncrypted ? const Color(0xFF4CAF50) : Colors.grey, // Verde para tiempo en mensajes encriptados
                fontSize: 13,
              ),
            ),
            if (isEncrypted) ...[
              const SizedBox(width: 4),
              const Text(
                'Doble tap para copiar',
                style: TextStyle(
                  color: Color(0xFF4CAF50),
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
        ),
      ],
    ),
  );
} 