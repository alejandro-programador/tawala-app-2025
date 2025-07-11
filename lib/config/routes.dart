import 'package:flutter/material.dart';
import 'package:tawalaapp/screens/auth/register.dart';
import 'package:tawalaapp/screens/content/dashboard.dart';
import 'package:tawalaapp/screens/content/user/create_profile.dart';
import 'package:tawalaapp/screens/auth/login.dart';
import 'package:tawalaapp/screens/content/init_chat.dart';
import 'package:tawalaapp/screens/content/user/profile.dart';
import 'package:tawalaapp/screens/auth/verify_code.dart';
import 'package:tawalaapp/screens/crypt/decrypt.dart';
import 'package:tawalaapp/screens/crypt/encrypt.dart';
import 'package:tawalaapp/screens/splash_screen.dart';
import 'package:tawalaapp/screens/auth/forgot_password.dart';

class AppRoutes {
  // Splash route
  static const String splash = '/splash';
  
  // Auth routes
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';

  // Main routes
  static const String home = '/';
  static const String profile = '/profile';
  static const String settings = '/settings';
  static const String dashboard = '/dashboard';
  static const String createProfile = '/create-profile';
  static const String initChat = '/init-chat';
  static const String verifyCode = '/verify-code';
  static const String encrypt = '/encrypt';
  static const String decrypt = '/decrypt';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    final String? routeName = settings.name;
    
    if (routeName == null) {
      return _buildErrorRoute();
    }

    if (routeName == splash) {
      return MaterialPageRoute(builder: (_) => const SplashScreen());
    } else if (routeName == login) {
      return MaterialPageRoute(builder: (_) => const LoginScreen());
    } else if (routeName == register) {
      return MaterialPageRoute(builder: (_) => const RegisterScreen());
    } else if (routeName == home || routeName == dashboard) {
      return MaterialPageRoute(builder: (_) => const DashboardScreen());
    } else if (routeName == createProfile) {
      return MaterialPageRoute(builder: (_) => const CreateProfileScreen());
    } else if (routeName == initChat) {
      return MaterialPageRoute(builder: (_) => const InitChatScreen());
    } else if (routeName == profile) {
      return MaterialPageRoute(builder: (_) => const ProfileScreen());
    } else if (routeName == settings) {
      return MaterialPageRoute(
        builder: (_) => Scaffold(
          body: Center(
            child: Text('Settings Screen - To be implemented'),
          ),
        ),
      );
    } else if (routeName == verifyCode) {
      return MaterialPageRoute(builder: (_) => const VerifyCodeScreen());
    } else if (routeName == encrypt) {
      return MaterialPageRoute(builder: (_) => const EncryptScreen());
    } else if (routeName == decrypt) {
      return MaterialPageRoute(builder: (_) => const DecryptScreen());
    } else if (routeName == forgotPassword) {
      return MaterialPageRoute(builder: (_) => const ForgotPasswordScreen());
    }

    return _buildErrorRoute();
  }

  static MaterialPageRoute _buildErrorRoute() {
    return MaterialPageRoute(
      builder: (_) => const Scaffold(
        body: Center(
          child: Text('Página no encontrada'),
        ),
      ),
    );
  }
} 