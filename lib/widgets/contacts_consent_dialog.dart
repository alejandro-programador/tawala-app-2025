import 'package:flutter/material.dart';
import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:provider/provider.dart';
import 'package:tawalaapp/providers/contacts_consent_provider.dart';

class ContactsConsentDialog {
  static Future<bool?> show(BuildContext context) async {
    bool? result;
    
    try {
      await AwesomeDialog(
        context: context,
        dialogType: DialogType.info,
        animType: AnimType.bottomSlide,
        title: 'Acceso a Contactos',
        desc: 'Esta aplicación recoge y transmite información de tu lista de contactos para habilitar la función de encontrar y chatear con tus contactos que también usan la aplicación.\n\n'
            '• Solo accedemos a nombres y números de teléfono básicos\n'
            '• Los datos se usan únicamente para mostrar contactos que usan la app\n'
            '• No compartimos esta información con terceros\n'
            '• Puedes revocar este permiso en cualquier momento desde Configuración\n\n'
            '¿Deseas permitir el acceso a tus contactos?',
        btnCancelText: 'Rechazar',
        btnOkText: 'Permitir',
        btnCancelOnPress: () {
          // El usuario rechaza el consentimiento
          try {
            Provider.of<ContactsConsentProvider>(context, listen: false).revokeConsent();
          } catch (e) {
            // Manejar error
          }
          result = false;
        },
        btnOkOnPress: () {
          // El usuario da consentimiento
          try {
            Provider.of<ContactsConsentProvider>(context, listen: false).giveConsent();
          } catch (e) {
            // Manejar error
          }
          result = true;
        },
      ).show();
    } catch (e) {
      // Si hay error con AwesomeDialog, usar diálogo nativo
      result = await _showNativeDialog(context);
    }
    
    return result;
  }

  static Future<bool?> _showNativeDialog(BuildContext context) async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Acceso a Contactos'),
          content: const Text(
            'Esta aplicación necesita acceso a tus contactos para mostrar qué contactos tuyos también usan la aplicación.\n\n'
            '¿Deseas permitir el acceso?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                try {
                  Provider.of<ContactsConsentProvider>(context, listen: false).revokeConsent();
                } catch (e) {
                  // Manejar error
                }
                Navigator.of(context).pop(false);
              },
              child: const Text('Rechazar'),
            ),
            TextButton(
              onPressed: () {
                try {
                  Provider.of<ContactsConsentProvider>(context, listen: false).giveConsent();
                } catch (e) {
                  // Manejar error
                }
                Navigator.of(context).pop(true);
              },
              child: const Text('Permitir'),
            ),
          ],
        );
      },
    );
  }

  static Future<bool?> showRevokeDialog(BuildContext context) async {
    bool? result;
    
    await AwesomeDialog(
      context: context,
      dialogType: DialogType.warning,
      animType: AnimType.bottomSlide,
      title: 'Revocar Acceso a Contactos',
      desc: 'Si revocas el acceso a contactos, no podrás ver qué contactos tuyos usan la aplicación.\n\n'
          '¿Estás seguro de que deseas revocar este permiso?',
      btnCancelText: 'Cancelar',
      btnOkText: 'Revocar',
      btnCancelOnPress: () {
        // El usuario cancela la revocación
        result = false;
      },
      btnOkOnPress: () {
        // El usuario confirma revocar el consentimiento
        Provider.of<ContactsConsentProvider>(context, listen: false).revokeConsent();
        result = true;
      },
    ).show();
    
    return result;
  }
} 