import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:tawalaapp/providers/language_provider.dart';

class DecryptScreen extends StatefulWidget {
  const DecryptScreen({Key? key}) : super(key: key);

  @override
  State<DecryptScreen> createState() => _DecryptScreenState();
}

class _DecryptScreenState extends State<DecryptScreen> {
  final TextEditingController _encryptedController = TextEditingController();
  String _decryptedMessage = '';
  bool _isLoading = false;

  // Función para limpiar el texto pegado
  String _cleanPastedText(String text) {
    // Eliminar espacios en blanco al inicio y final
    text = text.trim();
    
    // Eliminar caracteres de nueva línea y tabulaciones
    text = text.replaceAll(RegExp(r'[\n\r\t]'), '');
    
    // Eliminar espacios múltiples
    text = text.replaceAll(RegExp(r'\s+'), ' ');
    
    return text;
  }

  // Manejador para pegar texto
  Future<void> _handlePaste() async {
    final ClipboardData? data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) {
      final cleanedText = _cleanPastedText(data!.text!);
      _encryptedController.text = cleanedText;
      // Mover el cursor al final del texto
      _encryptedController.selection = TextSelection.fromPosition(
        TextPosition(offset: _encryptedController.text.length),
      );
    }
  }

  Future<void> _decryptMessage() async {
    // Limpiar el texto antes de enviarlo
    final cleanedText = _cleanPastedText(_encryptedController.text);
    
    if (cleanedText.isEmpty) {
      setState(() {
        _decryptedMessage = context.read<LanguageProvider>().getText('error_enter_encrypted_message');
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _decryptedMessage = '';
    });
    
    try {
      final dio = Dio();
      final response = await dio.post(
        'https://tawala.programadoralejandro.com/',
        data: {
          'action': 'reveal',
          'encripted': cleanedText,
        },
      );
      setState(() {
        _decryptedMessage = response.data['private_message'] ?? context.read<LanguageProvider>().getText('error_no_message_returned');
      });
    } catch (e) {
      setState(() {
        _decryptedMessage = '${context.read<LanguageProvider>().getText('error')}: ${e.toString()}';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _copyToClipboard() {
    if (_decryptedMessage.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: _decryptedMessage));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.read<LanguageProvider>().getText('copied_to_clipboard'))));
    }
  }

  @override
  void dispose() {
    _encryptedController.dispose();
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
                // Encriptar mensaje
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      languageProvider.getText('encrypt_message'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_forward, size: 20),
                  ],
                ),
                const SizedBox(height: 24),
                // Icon
                const Icon(
                  Icons.lock_outline,
                  size: 90,
                  color: Colors.black,
                ),
                const SizedBox(height: 24),
                // Title
                Text(
                  languageProvider.getText('message_decryption'),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                // Subtitle
                Text(
                  languageProvider.getText('reveal_secure_messages'),
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                // Mensaje Encriptado
                TextField(
                  controller: _encryptedController,
                  minLines: 2,
                  maxLines: 3,
                  onTap: () {
                    // Mostrar opción de pegar cuando se toca el campo
                    if (_encryptedController.text.isEmpty) {
                      _handlePaste();
                    }
                  },
                  onChanged: (value) {
                    // Limpiar automáticamente mientras se escribe
                    if (value != _cleanPastedText(value)) {
                      final cleanedValue = _cleanPastedText(value);
                      if (cleanedValue != value) {
                        _encryptedController.value = TextEditingValue(
                          text: cleanedValue,
                          selection: TextSelection.fromPosition(
                            TextPosition(offset: cleanedValue.length),
                          ),
                        );
                      }
                    }
                  },
                  decoration: InputDecoration(
                    hintText: languageProvider.getText('encrypted_message'),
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
                    // Agregar botón de pegar en el campo
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.paste),
                      onPressed: _handlePaste,
                      tooltip: 'Paste from clipboard',
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Decrypted message
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _decryptedMessage.isEmpty
                            ? ''
                            : _decryptedMessage,
                        style: const TextStyle(color: Colors.grey, fontSize: 15),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy, size: 22),
                      onPressed: _decryptedMessage.isNotEmpty ? _copyToClipboard : null,
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                // Decrypt button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _decryptMessage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.pinkAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            languageProvider.getText('decrypt_message'),
                            style: const TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
} 