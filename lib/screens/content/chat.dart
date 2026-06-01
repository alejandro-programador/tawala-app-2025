import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:tawalaapp/config/routes.dart';
import 'package:tawalaapp/services/chat_service.dart';
import 'package:tawalaapp/services/encrypted_message_buffer.dart';
import 'package:tawalaapp/services/steganography_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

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
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _imagePicker = ImagePicker();
  final currentUser = FirebaseAuth.instance.currentUser;
  late String chatId;
  late DatabaseReference _chatRef;
  bool _isUploadingAttachment = false;
  int _previousMessageCount = 0;

  @override
  void initState() {
    super.initState();
    chatId = ChatService.chatIdFor(currentUser!.uid, widget.otherUserId);
    _chatRef = ChatService.chatRef(chatId);
    _initializeChat();
  }

  Future<void> _initializeChat() async {
    try {
      await ChatService.ensureChat(
        currentUserId: currentUser!.uid,
        otherUserId: widget.otherUserId,
      );
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar('No se pudo preparar el chat: $e');
      }
    }
  }

  void _scrollToBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final maxScroll = _scrollController.position.maxScrollExtent;
      if (animate) {
        _scrollController.animateTo(
          maxScroll,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      } else {
        _scrollController.jumpTo(maxScroll);
      }
    });
  }

  void _scheduleScrollIfNeeded(int messageCount) {
    if (messageCount == 0 || messageCount == _previousMessageCount) return;

    final isFirstLoad = _previousMessageCount == 0;
    _previousMessageCount = messageCount;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToBottom(animate: !isFirstLoad);

      // Segundo frame por si el ListView aún está midiendo alturas (imágenes, etc.)
      if (isFirstLoad) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToBottom(animate: false);
        });
      }
    });
  }

  void _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    _messageController.clear();
    await _sendMessageData({
      'type': 'text',
      'text': text,
      'senderId': currentUser!.uid,
      'timestamp': ServerValue.timestamp,
    });
  }

  String _lastMessagePreview(Map<String, dynamic> message) {
    final type = message['type'] as String? ?? 'text';
    if (type == 'stego' || message['isEncrypted'] == true) {
      return '🔒 Mensaje encriptado';
    }
    if (type == 'image') return '📷 Imagen';
    if (type == 'document') {
      return '📎 ${message['fileName'] ?? 'Documento'}';
    }
    return message['text']?.toString() ?? '';
  }

  void _openEncryptScreen() {
    AppRoutes.openEncrypt(
      context,
      chatId: chatId,
      otherUserId: widget.otherUserId,
    );
  }

  void _onStegoMessageDoubleTap(String encryptedText) {
    Clipboard.setData(ClipboardData(text: encryptedText));
    EncryptedMessageBuffer.set(encryptedText);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Mensaje copiado. Abriendo desencriptar…'),
        duration: Duration(seconds: 2),
      ),
    );
    AppRoutes.openDecrypt(context, initialEncryptedMessage: encryptedText);
  }

  Future<void> _sendMessageData(Map<String, dynamic> message) async {
    final messageRef = _chatRef.child('messages').push();
    final lastMessage = {
      'text': _lastMessagePreview(message),
      'timestamp': message['timestamp'],
      'senderId': message['senderId'],
    };

    await _chatRef.child('messages').child(messageRef.key!).set(message);
    await ChatService.updateLastMessage(
      chatId: chatId,
      currentUserId: currentUser!.uid,
      otherUserId: widget.otherUserId,
      lastMessage: lastMessage,
    );
    _scrollToBottom();
  }

  void _showAttachmentOptions() {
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
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Adjuntar',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.greenAccent[100],
                child: const Icon(Icons.image_outlined),
              ),
              title: const Text('Imagen'),
              textColor: Colors.black,
              subtitle: const Text('Galería o cámara'),
              onTap: () {
                Navigator.pop(sheetContext);
                _showImageSourceOptions();
              },
            ),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.pinkAccent[100],
                child: const Icon(Icons.description_outlined),
              ),
              title: const Text('Documento'),
              textColor: Colors.black,
              subtitle: const Text('Documentos de oficina y más'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickDocument();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showImageSourceOptions() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Galería', style: TextStyle(color: Colors.black)),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Cámara', style: TextStyle(color: Colors.black)),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (picked == null) return;

      final fileName = '${const Uuid().v4()}${p.extension(picked.path)}';
      await _uploadAndSendAttachment(
        file: File(picked.path),
        type: 'image',
        fileName: fileName,
        previewText: '📷 Imagen',
      );
    } catch (e) {
      _showErrorSnackBar('No se pudo adjuntar la imagen: $e');
    }
  }

  Future<void> _pickDocument() async {
    try {
      final result = await FilePicker.platform.pickFiles(withData: false);
      if (result == null || result.files.isEmpty) return;

      final platformFile = result.files.first;
      final filePath = platformFile.path;
      if (filePath == null) {
        _showErrorSnackBar('No se pudo leer el archivo seleccionado');
        return;
      }

      final fileName = platformFile.name;
      await _uploadAndSendAttachment(
        file: File(filePath),
        type: 'document',
        fileName: fileName,
        previewText: '📎 $fileName',
      );
    } catch (e) {
      _showErrorSnackBar('No se pudo adjuntar el documento: $e');
    }
  }

  Future<void> _uploadAndSendAttachment({
    required File file,
    required String type,
    required String fileName,
    required String previewText,
  }) async {
    setState(() => _isUploadingAttachment = true);

    try {
      final messageRef = _chatRef.child('messages').push();
      final folder = type == 'image' ? 'chat_media' : 'chat_documents';
      final safeFileName =
          '${messageRef.key}_${fileName.replaceAll('/', '_')}';
      final storagePath = '$folder/$safeFileName';
      final storageRef = FirebaseStorage.instance.ref().child(storagePath);

      await storageRef.putFile(file);
      final downloadUrl = await storageRef.getDownloadURL();

      await _sendMessageData({
        'type': type,
        'text': previewText,
        'fileUrl': downloadUrl,
        'fileName': fileName,
        'senderId': currentUser!.uid,
        'timestamp': ServerValue.timestamp,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Archivo enviado'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      _showErrorSnackBar('Error al subir el archivo: $e');
    } finally {
      if (mounted) {
        setState(() => _isUploadingAttachment = false);
      }
    }
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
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
                        const Text('En línea', style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.lock_outline),
                    tooltip: 'Encriptar mensaje',
                    onPressed: _openEncryptScreen,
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

                      await ChatService.setUserGroup(
                        chatId: chatId,
                        userId: currentUser!.uid,
                        group: selectedGroup,
                      );
                      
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
                    return Center(child: Text('Error al cargar mensajes: ${snapshot.error}'));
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

                  _scheduleScrollIfNeeded(messageList.length);

                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: messageList.length,
                    itemBuilder: (context, index) {
                      final message = messageList[index].value as Map<dynamic, dynamic>;
                      final isMe = message['senderId'] == currentUser!.uid;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Align(
                          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                          child: _buildMessageBubble(
                            message: message,
                            time: _formatTimestamp(message['timestamp'] as int),
                            isMe: isMe,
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
                      icon: _isUploadingAttachment
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.attach_file, color: Colors.white),
                      onPressed: _isUploadingAttachment ? null : _showAttachmentOptions,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: const InputDecoration(
                        hintText: 'Escribe un mensaje...',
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

  bool _isStegoMessage(Map<dynamic, dynamic> message) {
    final type = message['type'] as String? ?? 'text';
    return type == 'stego' || message['isEncrypted'] == true;
  }

  Widget _buildMessageBubble({
    required Map<dynamic, dynamic> message,
    required String time,
    required bool isMe,
  }) {
    final type = message['type'] as String? ?? 'text';
    final text = message['text']?.toString() ?? '';
    final fileUrl = message['fileUrl'] as String?;
    final fileName = message['fileName'] as String?;
    final isStego = _isStegoMessage(message);

    Widget content;
    switch (type) {
      case 'image':
        content = ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: fileUrl != null
              ? Image.network(
                  fileUrl,
                  width: 220,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const SizedBox(
                      width: 220,
                      height: 160,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  },
                  errorBuilder: (_, __, ___) => Text(
                    text,
                    style: const TextStyle(color: Colors.black, fontSize: 15),
                  ),
                )
              : Text(text, style: const TextStyle(color: Colors.black, fontSize: 15)),
        );
        break;
      case 'document':
        content = InkWell(
          onTap: fileUrl != null
              ? () async {
                  final uri = Uri.parse(fileUrl);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                }
              : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.insert_drive_file_outlined, size: 28),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  fileName ?? text,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 15,
                    decoration: TextDecoration.underline,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
        break;
      case 'stego':
      default:
        if (isStego) {
          final visible = SteganographyService.visiblePublicText(text);
          content = GestureDetector(
            onDoubleTap: () => _onStegoMessageDoubleTap(text),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.lock,
                      size: 14,
                      color: isMe ? Colors.black87 : Colors.pinkAccent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Encriptado',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isMe ? Colors.black87 : Colors.pinkAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  visible,
                  style: const TextStyle(color: Colors.black, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  'Doble toque para desencriptar',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade700,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          );
        } else {
          content = Text(
            text,
            style: const TextStyle(color: Colors.black, fontSize: 15),
          );
        }
    }

    return Container(
      constraints: const BoxConstraints(maxWidth: 260),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isStego
            ? (isMe ? Colors.greenAccent.shade100 : Colors.pinkAccent.withOpacity(0.12))
            : (isMe ? Colors.greenAccent : Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: isStego
            ? Border.all(
                color: isMe ? Colors.black26 : Colors.pinkAccent.withOpacity(0.4),
              )
            : null,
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
          content,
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

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}