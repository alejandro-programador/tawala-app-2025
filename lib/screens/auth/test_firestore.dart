import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TestFirestoreScreen extends StatefulWidget {
  const TestFirestoreScreen({Key? key}) : super(key: key);

  @override
  State<TestFirestoreScreen> createState() => _TestFirestoreScreenState();
}

class _TestFirestoreScreenState extends State<TestFirestoreScreen> {
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;

  Future<void> _testFirestore() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      print('Iniciando prueba de colección "users"...');

      final String userId =
          'test_user_${DateTime.now().millisecondsSinceEpoch}';

      final Map<String, dynamic> userData = {
        'createdAt': FieldValue.serverTimestamp(),
        'email': 'sistemas.de.alejandro@gmail.com',
        'emailVerified': true,
        'fullName': 'alejo perez',
        'phone': '+5877777',
        'profileCompleted': true,
        'profileImageUrl':
            'https://images.unsplash.com/photo-1633332755192-727a05c4013d?q=80&w=1480&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D',
        'updatedAt': FieldValue.serverTimestamp(),
      };

      print('Guardando datos de usuario de prueba con ID: $userId');

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .set(userData);

      print('Datos guardados correctamente en la colección "users".');

      setState(() {
        _successMessage = '¡Usuario de prueba guardado correctamente!';
      });
    } catch (e) {
      print('Error al guardar en Firestore: $e');
      setState(() {
        _errorMessage = 'Error: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Test Firestore')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            if (_successMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  _successMessage!,
                  style: const TextStyle(color: Colors.green),
                ),
              ),
            ElevatedButton(
              onPressed: _isLoading ? null : _testFirestore,
              child: _isLoading
                  ? const CircularProgressIndicator()
                  : const Text('Probar Firestore'),
            ),
          ],
        ),
      ),
    );
  }
}
