import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Stream para escuchar cambios en el estado de autenticación
  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Obtener usuario actual
  static User? get currentUser => _auth.currentUser;

  // Verificar si el usuario está autenticado
  static bool get isAuthenticated => _auth.currentUser != null;

  // Verificar si el email está verificado
  static bool get isEmailVerified => _auth.currentUser?.emailVerified ?? false;

  // Iniciar sesión
  static Future<UserCredential> signInWithEmailAndPassword(
    String email, 
    String password
  ) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  // Registrar usuario
  static Future<UserCredential> createUserWithEmailAndPassword(
    String email, 
    String password
  ) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  // Cerrar sesión
  static Future<void> signOut() async {
    await _auth.signOut();
    // Limpiar datos locales
    await _clearLocalData();
  }

  // Verificar si el usuario existe en Firestore
  static Future<bool> userExistsInFirestore(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    return doc.exists;
  }

  // Obtener datos del usuario desde Firestore
  static Future<Map<String, dynamic>?> getUserData(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    return doc.exists ? doc.data() : null;
  }

  // Verificar si el perfil está completo
  static Future<bool> isProfileCompleted(String uid) async {
    final userData = await getUserData(uid);
    return userData?['profileCompleted'] ?? false;
  }

  // Guardar datos de sesión localmente
  static Future<void> _saveLocalData(Map<String, dynamic> userData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_id', userData['uid'] ?? '');
    await prefs.setString('user_email', userData['email'] ?? '');
    await prefs.setString('user_fullName', userData['fullName'] ?? '');
    await prefs.setString('user_phone', userData['phone'] ?? '');
    await prefs.setString('user_profileImageUrl', userData['profileImageUrl'] ?? '');
    await prefs.setBool('user_profileCompleted', userData['profileCompleted'] ?? false);
    await prefs.setBool('is_logged_in', true);
  }

  // Limpiar datos locales
  static Future<void> _clearLocalData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    await prefs.remove('user_email');
    await prefs.remove('user_fullName');
    await prefs.remove('user_phone');
    await prefs.remove('user_profileImageUrl');
    await prefs.remove('user_profileCompleted');
    await prefs.setBool('is_logged_in', false);
  }

  // Obtener datos locales
  static Future<Map<String, dynamic>> getLocalData() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'uid': prefs.getString('user_id'),
      'email': prefs.getString('user_email'),
      'fullName': prefs.getString('user_fullName'),
      'phone': prefs.getString('user_phone'),
      'profileImageUrl': prefs.getString('user_profileImageUrl'),
      'profileCompleted': prefs.getBool('user_profileCompleted') ?? false,
      'isLoggedIn': prefs.getBool('is_logged_in') ?? false,
    };
  }

  // Verificar si hay sesión guardada localmente
  static Future<bool> hasLocalSession() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('is_logged_in') ?? false;
  }

  // Sincronizar datos del usuario con Firestore y guardar localmente
  static Future<void> syncUserData(String uid) async {
    final userData = await getUserData(uid);
    if (userData != null) {
      await _saveLocalData(userData);
    }
  }

  // Enviar email de recuperación de contraseña
  static Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }
} 