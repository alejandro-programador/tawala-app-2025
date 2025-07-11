import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'dart:io';
import 'package:tawalaapp/screens/crypt/decrypt.dart';
import 'package:tawalaapp/screens/crypt/encrypt.dart';
import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';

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
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;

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

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    }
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
    
    // Hacer scroll hacia abajo después de enviar el mensaje
    _scrollToBottom();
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

  // Función para seleccionar imagen de la galería
  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      
      if (image != null) {
        await _uploadAndSendFile(image.path, 'image');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al seleccionar imagen: $e')),
      );
    }
  }

  // Función para tomar foto con la cámara
  Future<void> _takePhotoWithCamera() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );
      
      if (image != null) {
        await _uploadAndSendFile(image.path, 'image');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al tomar foto: $e')),
      );
    }
  }

  // Función para seleccionar documento
  Future<void> _pickDocument() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt'],
      );

      if (result != null && result.files.single.path != null) {
        await _uploadAndSendFile(result.files.single.path!, 'document');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al seleccionar documento: $e')),
      );
    }
  }

  // Función para subir archivo y enviarlo al chat
  Future<void> _uploadAndSendFile(String filePath, String fileType) async {
    setState(() {
      _isUploading = true;
    });

    try {
      final fileName = path.basename(filePath);
      final uniqueFileName = '${DateTime.now().millisecondsSinceEpoch}_$fileName';
      // Seleccionar carpeta según el tipo de archivo
      String storageFolder = fileType == 'image' ? 'chat_media' : 'chat_documents';
      // Crear referencia en Firebase Storage
      final storageRef = FirebaseStorage.instance
          .ref()
          .child(storageFolder)
          .child(uniqueFileName);

      // Subir archivo
      final file = File(filePath);
      final uploadTask = storageRef.putFile(file);
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      // Crear mensaje con el archivo
      final messageRef = _chatRef.child('messages').push();
      final message = {
        'text': fileType == 'image' ? '📷 Imagen' : '📄 Documento',
        'fileUrl': downloadUrl,
        'fileName': fileName,
        'fileType': fileType,
        'senderId': currentUser!.uid,
        'timestamp': ServerValue.timestamp,
      };

      // Enviar mensaje al chat
      await _chatRef.update({
        'messages/${messageRef.key}': message,
        'lastMessage': {
          'text': fileType == 'image' ? '📷 Imagen' : '📄 Documento',
          'timestamp': message['timestamp'],
          'senderId': message['senderId'],
        },
      });

      // Hacer scroll hacia abajo
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToBottom();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${fileType == 'image' ? 'Imagen' : 'Documento'} enviado')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al enviar archivo: $e')),
      );
    } finally {
      setState(() {
        _isUploading = false;
      });
    }
  }

  void _showAttachmentOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildAttachmentOption(
                        icon: Icons.photo,
                        title: 'Galería',
                        color: Colors.blue,
                        onTap: () {
                          Navigator.pop(context);
                          _pickImageFromGallery();
                        },
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: _buildAttachmentOption(
                        icon: Icons.camera_alt,
                        title: 'Cámara',
                        color: Colors.green,
                        onTap: () {
                          Navigator.pop(context);
                          _takePhotoWithCamera();
                        },
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: _buildAttachmentOption(
                        icon: Icons.folder,
                        title: 'Documento',
                        color: Colors.orange,
                        onTap: () {
                          Navigator.pop(context);
                          _pickDocument();
                        },
                      ),
                    ),
                  ],
                ),
              ),
              // const SizedBox(height: 20),
              // Padding(
              //   padding: const EdgeInsets.symmetric(horizontal: 20),
              //   child: Row(
              //     children: [
              //       Expanded(
              //         child: _buildAttachmentOption(
              //           icon: Icons.location_on,
              //           title: 'Ubicación',
              //           color: Colors.red,
              //           onTap: () {
              //             Navigator.pop(context);
              //             // TODO: Implementar ubicación
              //             ScaffoldMessenger.of(context).showSnackBar(
              //               const SnackBar(content: Text('Función de ubicación en desarrollo')),
              //             );
              //           },
              //         ),
              //       ),
              //       const SizedBox(width: 20),
              //       Expanded(
              //         child: _buildAttachmentOption(
              //           icon: Icons.contact_phone,
              //           title: 'Contacto',
              //           color: Colors.purple,
              //           onTap: () {
              //             Navigator.pop(context);
              //             // TODO: Implementar contacto
              //             ScaffoldMessenger.of(context).showSnackBar(
              //               const SnackBar(content: Text('Función de contacto en desarrollo')),
              //             );
              //           },
              //         ),
              //       ),
              //       const SizedBox(width: 20),
              //       Expanded(
              //         child: _buildAttachmentOption(
              //           icon: Icons.mic,
              //           title: 'Audio',
              //           color: Colors.teal,
              //           onTap: () {
              //             Navigator.pop(context);
              //             // TODO: Implementar grabación de audio
              //             ScaffoldMessenger.of(context).showSnackBar(
              //               const SnackBar(content: Text('Función de audio en desarrollo')),
              //             );
              //           },
              //         ),
              //       ),
              //     ],
              //   ),
              // ),
              const SizedBox(height: 30),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAttachmentOption({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              icon,
              color: color,
              size: 30,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8EAF6), // Fondo azul grisáceo más visible
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFE8EAF6), // Azul grisáceo claro
              const Color(0xFFF3E5F5), // Púrpura muy claro
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withValues(alpha: 0.15),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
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

                    // Hacer scroll hacia abajo cuando se cargan los mensajes
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (messageList.isNotEmpty) {
                        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
                      }
                    });

                    return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: messageList.length,
                      itemBuilder: (context, index) {
                        final message = messageList[index].value as Map<dynamic, dynamic>;
                        final isMe = message['senderId'] == currentUser!.uid;
                        final messageText = message['text'].toString();
                        final isEncrypted = _isEncryptedMessage(messageText);

                        return Column(
                          children: [
                            Align(
                              alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                              child: GestureDetector(
                                onDoubleTap: isEncrypted ? () => _copyMessageToClipboard(messageText) : null,
                                onLongPress: () => _onMessageLongPress(messageList[index].key, message),
                                child: _messageBubble(
                                  text: messageText,
                                  time: _formatTimestamp(message['timestamp'] as int),
                                  isMe: isMe,
                                  isEncrypted: isEncrypted,
                                  fileUrl: message['fileUrl']?.toString(),
                                  fileType: message['fileType']?.toString(),
                                  fileName: message['fileName']?.toString(),
                                ),
                              ),
                            ),
                            // Espacio después de cada mensaje
                            const SizedBox(height: 12),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
              // Message input
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withValues(alpha: 0.15),
                      blurRadius: 6,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.pinkAccent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        icon: _isUploading 
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.attach_file, color: Colors.white),
                        onPressed: _isUploading ? null : () {
                          _showAttachmentOptions();
                        },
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
                        onChanged: (value) {
                          // Solo limpiar si parece ser texto pegado (contiene saltos de línea o tabulaciones)
                          if (!_isEncryptedMessage(value) && 
                              (value.contains('\n') || value.contains('\r') || value.contains('\t'))) {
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
                        },
                        decoration: InputDecoration(
                          hintText: 'Escribe un mensaje...',
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          // Agregar botones de encriptar y desencriptar
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.lock_outline, size: 20),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => EncryptScreen(
                                        chatId: chatId,
                                        otherUserId: widget.otherUserId,
                                        otherUserName: widget.otherUserName,
                                        otherUserImageUrl: widget.otherUserImageUrl,
                                      ),
                                    ),
                                  );
                                },
                                tooltip: 'Encrypt message',
                              ),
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
    _scrollController.dispose();
    super.dispose();
  }

  void _onMessageLongPress(String messageKey, Map message) {
    if (message['text'] == 'Mensaje eliminado') return; // No permitir eliminar dos veces

    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: ListTile(
            leading: const Icon(Icons.delete, color: Colors.red),
            title: const Text('Eliminar mensaje'),
            onTap: () async {
              Navigator.pop(context);
              await _deleteMessage(messageKey, message);
            },
          ),
        );
      },
    );
  }

  Future<void> _deleteMessage(String messageKey, Map message) async {
    // Actualiza el mensaje en Firebase
    await _chatRef.child('messages').child(messageKey).update({
      'text': 'Mensaje eliminado',
      'fileUrl': null,
      'fileType': null,
      'fileName': null,
    });
    // Si este era el último mensaje, actualiza lastMessage también
    final lastMessageSnap = await _chatRef.child('lastMessage').get();
    if (lastMessageSnap.exists && lastMessageSnap.value is Map) {
      final lastMsg = lastMessageSnap.value as Map;
      if (lastMsg['timestamp'] == message['timestamp']) {
        await _chatRef.child('lastMessage').update({
          'text': 'Mensaje eliminado',
        });
      }
    }
  }
}

Widget _messageBubble({required String text, required String time, required bool isMe, bool isEncrypted = false, String? fileUrl, String? fileType, String? fileName}) {
  if (text == 'Mensaje eliminado') {
    return Container(
      constraints: const BoxConstraints(maxWidth: 260),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.block, color: Colors.grey, size: 16),
          const SizedBox(width: 8),
          const Text(
            'Mensaje eliminado',
            style: TextStyle(
              color: Colors.grey,
              fontStyle: FontStyle.italic,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
  return Container(
    constraints: const BoxConstraints(maxWidth: 260),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: isEncrypted 
          ? const Color(0xFFE8F5E8)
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
          ? Border.all(color: const Color(0xFF4CAF50), width: 1)
          : null,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Mostrar imagen si es un archivo de imagen
        if (fileUrl != null && fileType == 'image')
          GestureDetector(
            onTap: () async {
              try {
                final dir = await getTemporaryDirectory();
                final savePath = '${dir.path}/$fileName';
                final file = File(savePath);
                if (!await file.exists()) {
                  final response = await Dio().download(fileUrl, savePath);
                  if (response.statusCode != 200) {
                    throw Exception('Error al descargar la imagen');
                  }
                }
                await OpenFile.open(savePath);
              } catch (e) {
                debugPrint('Error al abrir imagen: $e');
              }
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  fileUrl,
                  width: 200,
                  height: 150,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      width: 200,
                      height: 150,
                      color: Colors.grey[300],
                      child: const Center(
                        child: CircularProgressIndicator(),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 200,
                      height: 150,
                      color: Colors.grey[300],
                      child: const Center(
                        child: Icon(Icons.error, color: Colors.grey),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        // Mostrar video si es un archivo de video
        if (fileUrl != null && fileType == 'video')
          GestureDetector(
            onTap: () async {
              try {
                final dir = await getTemporaryDirectory();
                final savePath = '${dir.path}/$fileName';
                final file = File(savePath);
                if (!await file.exists()) {
                  final response = await Dio().download(fileUrl, savePath);
                  if (response.statusCode != 200) {
                    throw Exception('Error al descargar el video');
                  }
                }
                await OpenFile.open(savePath);
              } catch (e) {
                debugPrint('Error al abrir video: $e');
              }
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              width: 200,
              height: 150,
              color: Colors.black12,
              child: const Center(
                child: Icon(Icons.play_circle_fill, color: Colors.blue, size: 48),
              ),
            ),
          ),
        // Mostrar icono de documento si es un documento
        if (fileUrl != null && fileType == 'document')
          GestureDetector(
            onTap: () async {
              try {
                final dir = await getTemporaryDirectory();
                final savePath = '${dir.path}/$fileName';
                final file = File(savePath);
                if (!await file.exists()) {
                  final response = await Dio().download(fileUrl, savePath);
                  if (response.statusCode != 200) {
                    throw Exception('Error al descargar el archivo');
                  }
                }
                await OpenFile.open(savePath);
              } catch (e) {
                debugPrint('Error al abrir documento: $e');
              }
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.description, color: Colors.blue, size: 24),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      fileName ?? 'Documento',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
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
                  color: isEncrypted ? const Color(0xFF2E7D32) : Colors.black,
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
                color: isEncrypted ? const Color(0xFF4CAF50) : Colors.grey,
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