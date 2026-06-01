import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tawalaapp/config/routes.dart';
import 'package:tawalaapp/services/encrypted_message_buffer.dart';
import 'package:tawalaapp/services/steganography_service.dart';

class DecryptScreen extends StatefulWidget {
  final String? initialEncryptedMessage;

  const DecryptScreen({
    Key? key,
    this.initialEncryptedMessage,
  }) : super(key: key);

  @override
  State<DecryptScreen> createState() => _DecryptScreenState();
}

class _DecryptScreenState extends State<DecryptScreen> {
  final _encryptedController = TextEditingController();
  bool _isLoading = false;
  String? _revealedMessage;

  @override
  void initState() {
    super.initState();
    final fromBuffer = EncryptedMessageBuffer.take();
    final initial = widget.initialEncryptedMessage ?? fromBuffer;
    if (initial != null && initial.isNotEmpty) {
      _encryptedController.text = initial;
    }
  }

  Future<void> _decrypt() async {
    final encoded = _encryptedController.text;
    if (encoded.trim().isEmpty) {
      _showSnack('Pega el mensaje encriptado (mensaje público)', isError: true);
      return;
    }

    setState(() {
      _isLoading = true;
      _revealedMessage = null;
    });

    try {
      final private = SteganographyService.reveal(encoded);
      setState(() => _revealedMessage = private);
      _showSnack('Mensaje privado revelado');
    } catch (e) {
      _showSnack('No se pudo desencriptar: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) {
      _encryptedController.text = data!.text!;
      _showSnack('Texto pegado');
    }
  }

  void _copyRevealed() {
    if (_revealedMessage == null) return;
    Clipboard.setData(ClipboardData(text: _revealedMessage!));
    _showSnack('Mensaje privado copiado');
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
    _encryptedController.dispose();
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
                  onTap: () => AppRoutes.showEncryptionInfo(context),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Encriptar mensaje',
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
                const Icon(Icons.lock_outline, size: 90, color: Colors.black),
                const SizedBox(height: 24),
                const Text(
                  'Desencriptación de mensajes',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pega el mensaje público encriptado que recibiste en el chat.',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _encryptedController,
                  minLines: 3,
                  maxLines: 6,
                  decoration: InputDecoration(
                    labelText: 'Mensaje encriptado (público)',
                    hintText: 'Pega aquí el texto del chat encriptado',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 18,
                      horizontal: 16,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.paste),
                      onPressed: _pasteFromClipboard,
                      tooltip: 'Pegar',
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _decrypt,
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
                            'Desencriptar mensaje',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 24),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Mensaje privado (desencriptado)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          _revealedMessage ?? 'El mensaje privado aparecerá aquí...',
                          style: TextStyle(
                            color: _revealedMessage != null
                                ? Colors.black
                                : Colors.grey,
                            fontSize: 16,
                            height: 1.4,
                          ),
                        ),
                      ),
                      if (_revealedMessage != null)
                        IconButton(
                          icon: const Icon(Icons.copy, size: 22),
                          onPressed: _copyRevealed,
                          tooltip: 'Copiar',
                        ),
                    ],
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
