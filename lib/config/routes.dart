import 'package:flutter/material.dart';
import 'package:tawalaapp/screens/content/dashboard.dart';
import 'package:tawalaapp/screens/content/user/create_profile.dart';
import 'package:tawalaapp/screens/auth/login.dart';
import 'package:tawalaapp/screens/content/init_chat.dart';
import 'package:tawalaapp/screens/content/user/profile.dart';
import 'package:tawalaapp/screens/content/contact_us.dart';
import 'package:tawalaapp/screens/crypt/encrypt.dart';
import 'package:tawalaapp/screens/content/settings_screen.dart';
import 'package:tawalaapp/screens/content/help_screen.dart';

class AppRoutes {
  // Auth routes
  static const String login = '/login';
  static const String register = '/register';

  // Main routes
  static const String home = '/';
  static const String profile = '/profile';
  static const String settings = '/settings';
  static const String dashboard = '/dashboard';
  static const String createProfile = '/create-profile';
  static const String initChat = '/init-chat';
  static const String encrypt = '/encrypt';
  static const String contactUs = '/contact-us';
  static const String help = '/help';

  static void openEncrypt(BuildContext context) {
    Navigator.pushNamed(context, encrypt);
  }

  static void openContactUs(BuildContext context) {
    Navigator.pushNamed(context, contactUs);
  }

  static Route<dynamic> generateRoute(RouteSettings routeSettings) {
    final String? routeName = routeSettings.name;
    
    if (routeName == null) {
      return _buildErrorRoute();
    }

    if (routeName == login) {
      return MaterialPageRoute(builder: (_) => const LoginScreen());
    } else if (routeName == register) {
      return MaterialPageRoute(
        builder: (_) => Scaffold(
          body: Center(
            child: Text('Register Screen - To be implemented'),
          ),
        ),
      );
    } else if (routeName == home || routeName == dashboard) {
      return MaterialPageRoute(builder: (_) => const DashboardScreen());
    } else if (routeName == createProfile) {
      return MaterialPageRoute(builder: (_) => const CreateProfileScreen());
    } else if (routeName == initChat) {
      return MaterialPageRoute(builder: (_) => const InitChatScreen());
    } else if (routeName == profile) {
      return MaterialPageRoute(builder: (_) => const ProfileScreen());
    } else if (routeName == encrypt) {
      return MaterialPageRoute(builder: (_) => const EncryptScreen());
    } else if (routeName == contactUs) {
      return MaterialPageRoute(builder: (_) => const ContactUsScreen());
    } else if (routeName == AppRoutes.settings) {
      return MaterialPageRoute(builder: (_) => const SettingsScreen());
    } else if (routeName == help) {
      return MaterialPageRoute(builder: (_) => const HelpScreen());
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