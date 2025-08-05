import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tawalaapp/providers/user_provider.dart';
import 'package:tawalaapp/screens/content/user/edit_profile.dart';
import 'package:tawalaapp/providers/language_provider.dart';
import 'package:tawalaapp/providers/contacts_consent_provider.dart';
import 'package:tawalaapp/config/routes.dart';
import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:tawalaapp/widgets/contacts_consent_dialog.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  Future<void> _showPrivacySettings(BuildContext context) async {
    final consentProvider = Provider.of<ContactsConsentProvider>(context, listen: false);
    
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Configuración de Privacidad'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Acceso a Contactos',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                consentProvider.hasConsent 
                  ? '✅ Permisos concedidos'
                  : '❌ Permisos no concedidos',
                style: TextStyle(
                  color: consentProvider.hasConsent ? Colors.green : Colors.red,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Esta aplicación accede a tu lista de contactos para mostrar qué contactos tuyos también usan la aplicación.',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cerrar'),
            ),
            if (consentProvider.hasConsent)
              TextButton(
                onPressed: () async {
                  Navigator.of(context).pop();
                  await ContactsConsentDialog.showRevokeDialog(context);
                },
                child: const Text('Revocar Permisos', style: TextStyle(color: Colors.red)),
              )
            else
              TextButton(
                onPressed: () async {
                  Navigator.of(context).pop();
                  await ContactsConsentDialog.show(context);
                },
                child: const Text('Conceder Permisos', style: TextStyle(color: Colors.green)),
              ),
          ],
        );
      },
    );
  }

  Future<void> _showLogoutDialog(BuildContext context) async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Cerrar Sesión'),
          content: const Text('¿Estás seguro de que quieres cerrar sesión?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                try {
                  await Provider.of<UserProvider>(context, listen: false).signOut();
                  if (context.mounted) {
                    Navigator.pushReplacementNamed(context, AppRoutes.login);
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error al cerrar sesión: $e')),
                    );
                  }
                }
              },
              child: const Text('Cerrar Sesión', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<UserProvider>(
      builder: (context, userProvider, child) {
        return Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    // Top bar
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const Spacer(),
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.settings, size: 22),
                          onSelected: (String value) {
                            if (value == 'edit_profile') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const EditProfileScreen(),
                                ),
                              );
                            } else if (value == 'privacy_settings') {
                              _showPrivacySettings(context);
                            } else if (value == 'logout') {
                              _showLogoutDialog(context);
                            }
                          },
                          itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                            const PopupMenuItem<String>(
                              value: 'edit_profile',
                              child: Row(
                                children: [
                                  Icon(Icons.edit, size: 20),
                                  SizedBox(width: 8),
                                  Text('Editar Perfil'),
                                ],
                              ),
                            ),
                            const PopupMenuItem<String>(
                              value: 'privacy_settings',
                              child: Row(
                                children: [
                                  Icon(Icons.privacy_tip, size: 20),
                                  SizedBox(width: 8),
                                  Text('Configuración de Privacidad'),
                                ],
                              ),
                            ),
                            const PopupMenuItem<String>(
                              value: 'logout',
                              child: Row(
                                children: [
                                  Icon(Icons.logout, size: 20, color: Colors.red),
                                  SizedBox(width: 8),
                                  Text('Cerrar Sesión', style: TextStyle(color: Colors.red)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Title
                    Center(
                      child: Text(
                        Provider.of<LanguageProvider>(context, listen: false).getText('profile_title'),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 26),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Avatar
                    Center(
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          shape: BoxShape.circle,
                          image: userProvider.profileImageUrl != null
                              ? DecorationImage(
                                  image: NetworkImage(userProvider.profileImageUrl!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: userProvider.profileImageUrl == null
                            ? const Center(child: Text('120 × 120', style: TextStyle(fontSize: 16, color: Colors.grey)))
                            : null,
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Full Name
                    Text(
                      Provider.of<LanguageProvider>(context, listen: false).getText('full_name'),
                      style: const TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: TextEditingController(text: userProvider.fullName),
                      readOnly: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.grey),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Phone Number
                    Text(
                      Provider.of<LanguageProvider>(context, listen: false).getText('phone_number'),
                      style: const TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: TextEditingController(text: userProvider.phone),
                      readOnly: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.grey),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Email Address
                    Text(
                      Provider.of<LanguageProvider>(context, listen: false).getText('email_address'),
                      style: const TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: TextEditingController(text: userProvider.email),
                      readOnly: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.grey),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      Provider.of<LanguageProvider>(context, listen: false).getText('suggested_for_you'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 70,
                            decoration: BoxDecoration(
                              color: Colors.greenAccent[100],
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: InkWell(
                              onTap: () {
                                final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
                                AwesomeDialog(
                                  context: context,
                                  dialogType: DialogType.info,
                                  animType: AnimType.rightSlide,
                                  title: languageProvider.getText('encrypt_modal_title'),
                                  desc: languageProvider.getText('encrypt_modal_desc'),
                                  btnOkText: languageProvider.getText('close'),
                                  btnOkOnPress: () {},
                                  btnOkColor: Colors.pinkAccent,
                                  headerAnimationLoop: false,
                                  dialogBackgroundColor: const Color(0xFFF7F7F7),
                                  titleTextStyle: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 22,
                                    color: Colors.pinkAccent,
                                  ),
                                  descTextStyle: const TextStyle(
                                    fontSize: 16,
                                    color: Colors.black87,
                                  ),
                                  padding: const EdgeInsets.all(24),
                                ).show();
                              },
                              borderRadius: BorderRadius.circular(18),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.lock, size: 24),
                                  const SizedBox(height: 4),
                                  Text(
                                    Provider.of<LanguageProvider>(context, listen: false).getText('encrypt_message'),
                                    style: const TextStyle(fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Container(
                            height: 70,
                            decoration: BoxDecoration(
                              color: Colors.greenAccent[100],
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: InkWell(
                              onTap: () {
                                final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
                                AwesomeDialog(
                                  context: context,
                                  dialogType: DialogType.noHeader,
                                  animType: AnimType.bottomSlide,
                                  title: languageProvider.getText('contact_modal_title'),
                                  body: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.email, size: 22, color: Colors.pinkAccent),
                                          const SizedBox(width: 10),
                                          Text(languageProvider.getText('contact_modal_email'), style: const TextStyle(fontSize: 16)),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          const Icon(Icons.phone, size: 22, color: Colors.pinkAccent),
                                          const SizedBox(width: 10),
                                          Text(languageProvider.getText('contact_modal_phone'), style: const TextStyle(fontSize: 16)),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          const Icon(Icons.language, size: 22, color: Colors.pinkAccent),
                                          const SizedBox(width: 10),
                                          Text(languageProvider.getText('contact_modal_web'), style: const TextStyle(fontSize: 16)),
                                        ],
                                      ),
                                      const SizedBox(height: 18),
                                      Center(
                                        child: Text(
                                          languageProvider.getText('contact_modal_footer'),
                                          style: const TextStyle(fontSize: 15, color: Colors.black54),
                                        ),
                                      ),
                                    ],
                                  ),
                                  btnOkText: languageProvider.getText('close'),
                                  btnOkOnPress: () {},
                                  btnOkColor: Colors.pinkAccent,
                                  dialogBackgroundColor: const Color(0xFFF7F7F7),
                                  titleTextStyle: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 22,
                                    color: Colors.pinkAccent,
                                  ),
                                  padding: const EdgeInsets.all(24),
                                ).show();
                              },
                              borderRadius: BorderRadius.circular(18),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.compare_arrows, size: 24),
                                  const SizedBox(height: 4),
                                  Text(
                                    Provider.of<LanguageProvider>(context, listen: false).getText('contact_us'),
                                    style: const TextStyle(fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
          bottomNavigationBar: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            selectedItemColor: Colors.pinkAccent,
            unselectedItemColor: Colors.black,
            currentIndex: 3, // Profile tab is selected
            items: [
              BottomNavigationBarItem(
                icon: const Icon(Icons.chat),
                label: context.watch<LanguageProvider>().getText('chats'),
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.circle_outlined),
                label: context.watch<LanguageProvider>().getText('status'),
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.call),
                label: context.watch<LanguageProvider>().getText('calls'),
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.person),
                label: context.watch<LanguageProvider>().getText('profile'),
              ),
            ],
            onTap: (index) {
              if (index == 3) return; // Already in profile
              if (index == 0) {
                Navigator.pushReplacementNamed(context, '/dashboard');
              } else if (index == 1) {
                Navigator.pushReplacementNamed(context, '/dashboard', arguments: {'initialIndex': 1});
              } else if (index == 2) {
                Navigator.pushReplacementNamed(context, '/dashboard', arguments: {'initialIndex': 2});
              }
            },
          ),
        );
      },
    );
  }
} 