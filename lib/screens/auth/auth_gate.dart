import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tawalaapp/providers/user_provider.dart';
import 'package:tawalaapp/screens/auth/login.dart';
import 'package:tawalaapp/screens/content/dashboard.dart';
import 'package:tawalaapp/screens/content/user/create_profile.dart';

/// Pantalla inicial: restaura la sesión de Firebase si sigue activa.
class AuthGate extends StatefulWidget {
  const AuthGate({Key? key}) : super(key: key);

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  Widget? _targetScreen;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        _setScreen(const LoginScreen());
        return;
      }

      await user.reload();
      final refreshed = FirebaseAuth.instance.currentUser;

      if (refreshed == null || !refreshed.emailVerified) {
        await FirebaseAuth.instance.signOut();
        _setScreen(const LoginScreen());
        return;
      }

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(refreshed.uid)
          .get();

      if (!userDoc.exists) {
        await FirebaseAuth.instance.signOut();
        _setScreen(const LoginScreen());
        return;
      }

      if (!mounted) return;
      await Provider.of<UserProvider>(context, listen: false).loadUserData();

      final profileCompleted =
          userDoc.data()?['profileCompleted'] as bool? ?? false;

      _setScreen(
        profileCompleted
            ? const DashboardScreen()
            : const CreateProfileScreen(),
      );
    } catch (_) {
      _setScreen(const LoginScreen());
    }
  }

  void _setScreen(Widget screen) {
    if (!mounted) return;
    setState(() => _targetScreen = screen);
  }

  @override
  Widget build(BuildContext context) {
    if (_targetScreen == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
    return _targetScreen!;
  }
}
