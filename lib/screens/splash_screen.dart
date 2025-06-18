import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:tawalaapp/services/auth_service.dart';
import 'package:tawalaapp/config/routes.dart';
import 'package:tawalaapp/providers/user_provider.dart';
import 'package:provider/provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuthState();
  }

  Future<void> _checkAuthState() async {
    // Esperar un poco para mostrar la pantalla de splash
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    try {
      // Verificar si hay un usuario autenticado en Firebase
      final user = FirebaseAuth.instance.currentUser;
      
      if (user != null && user.emailVerified) {
        // Verificar si el usuario existe en Firestore
        final userExists = await AuthService.userExistsInFirestore(user.uid);
        
        if (userExists) {
          // Sincronizar datos del usuario
          await AuthService.syncUserData(user.uid);
          
          // Cargar datos en el provider
          await Provider.of<UserProvider>(context, listen: false).loadUserData();
          
          // Verificar si el perfil está completo
          final profileCompleted = await AuthService.isProfileCompleted(user.uid);
          
          if (mounted) {
            // Redirigir según el estado del perfil
            Navigator.pushReplacementNamed(
              context, 
              profileCompleted ? AppRoutes.dashboard : AppRoutes.createProfile
            );
          }
        } else {
          // Usuario no existe en Firestore, ir al login
          if (mounted) {
            Navigator.pushReplacementNamed(context, AppRoutes.login);
          }
        }
      } else {
        // No hay usuario autenticado o email no verificado, ir al login
        if (mounted) {
          Navigator.pushReplacementNamed(context, AppRoutes.login);
        }
      }
    } catch (e) {
      print('Error en splash screen: $e');
      // En caso de error, ir al login
      if (mounted) {
        Navigator.pushReplacementNamed(context, AppRoutes.login);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo
            Image.asset(
              'assets/images/planet.png',
              width: 120,
              height: 120,
            ),
            const SizedBox(height: 24),
            // App name
            const Text(
              'TawalaApp',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.pinkAccent,
              ),
            ),
            const SizedBox(height: 8),
            // Subtitle
            const Text(
              'Conectando...',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 32),
            // Loading indicator
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.pinkAccent),
            ),
          ],
        ),
      ),
    );
  }
} 