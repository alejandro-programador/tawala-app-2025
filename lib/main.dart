import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:tawalaapp/config/routes.dart';
import 'package:tawalaapp/providers/user_provider.dart';
import 'package:tawalaapp/providers/language_provider.dart';
import 'package:tawalaapp/providers/contacts_consent_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  Future<void> _initializeFirebase() async {
    await Firebase.initializeApp();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _initializeFirebase(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          return MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => UserProvider()),
              ChangeNotifierProvider(create: (_) => LanguageProvider()),
              ChangeNotifierProvider(create: (_) => ContactsConsentProvider()),
            ],
            child: MaterialApp(
              title: 'TawalaApp',
              debugShowCheckedModeBanner: false,
              theme: ThemeData(
                primarySwatch: Colors.pink,
                scaffoldBackgroundColor: Colors.grey[100],
                visualDensity: VisualDensity.adaptivePlatformDensity,
              ),
              initialRoute: AppRoutes.splash,
              onGenerateRoute: AppRoutes.generateRoute,
            ),
          );
        }

        // Mientras Firebase se inicializa
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            backgroundColor: Colors.grey[100],
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/planet.png',
                    width: 100,
                    height: 100,
                  ),
                  const SizedBox(height: 24),
                  const CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.pinkAccent),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
