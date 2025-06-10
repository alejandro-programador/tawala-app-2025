import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

class DecryptScreen extends StatefulWidget {
  const DecryptScreen({Key? key}) : super(key: key);

  @override
  State<DecryptScreen> createState() => _DecryptScreenState();
}

class _DecryptScreenState extends State<DecryptScreen> {
  final TextEditingController _encryptedController = TextEditingController();
  String _decryptedMessage = '';
  bool _isLoading = false;

  Future<void> _decryptMessage() async {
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
          'encripted': _encryptedController.text,
        },
      );
      setState(() {
        _decryptedMessage = response.data['private_message'] ?? 'Error: No message returned.';
      });
    } catch (e) {
      setState(() {
        _decryptedMessage = 'Error: ${e.toString()}';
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
        const SnackBar(content: Text('Copied to clipboard!')),
      );
    }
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
                  children: const [
                    Text(
                      'Encriptar mensaje',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward, size: 20),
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
                const Text(
                  'Message Decryption',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                // Subtitle
                const Text(
                  'Reveal secure messages',
                  style: TextStyle(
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
                  decoration: InputDecoration(
                    hintText: 'Mensaje Encriptado',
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
                // Decrypted message
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _decryptedMessage.isEmpty
                            ? 'Decrypted message will appear here...'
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
                        : const Text(
                            'Decrypt Message',
                            style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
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