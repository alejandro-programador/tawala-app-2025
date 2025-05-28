import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class ChatScreen extends StatefulWidget {
  final String otherUserId;
  final String otherUserName;
  final String otherUserImageUrl;

  const ChatScreen({
    Key? key,
    required this.otherUserId,
    required this.otherUserName,
    required this.otherUserImageUrl,
  }) : super(key: key);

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

  void _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final messageRef = _chatRef.child('messages').push();
    final message = {
      'text': _messageController.text.trim(),
      'senderId': currentUser!.uid,
      'timestamp': ServerValue.timestamp,
    };

    // Actualizar el mensaje y el último mensaje en una sola transacción
    await _chatRef.update({
      'messages/${messageRef.key}': message,
      'lastMessage': {
        'text': message['text'],
        'timestamp': message['timestamp'],
        'senderId': message['senderId'],
      },
    });

    _messageController.clear();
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

                      return Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: _messageBubble(
                          text: message['text'].toString(),
                          time: _formatTimestamp(message['timestamp'] as int),
                          isMe: isMe,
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
                      decoration: const InputDecoration(
                        hintText: 'Type a message...',
                        border: InputBorder.none,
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

Widget _messageBubble({required String text, required String time, required bool isMe}) {
  return Container(
    constraints: const BoxConstraints(maxWidth: 260),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: isMe ? Colors.greenAccent : Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        if (!isMe)
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          text,
          style: const TextStyle(
            color: Colors.black,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          time,
          style: const TextStyle(
            color: Colors.grey,
            fontSize: 13,
          ),
        ),
      ],
    ),
  );
} 