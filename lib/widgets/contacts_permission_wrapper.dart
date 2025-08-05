import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tawalaapp/providers/contacts_consent_provider.dart';
import 'package:tawalaapp/widgets/contacts_consent_dialog.dart';
import 'package:permission_handler/permission_handler.dart';

class ContactsPermissionWrapper extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPermissionGranted;
  final VoidCallback? onPermissionDenied;
  final bool showDialogOnInit;

  const ContactsPermissionWrapper({
    Key? key,
    required this.child,
    this.onPermissionGranted,
    this.onPermissionDenied,
    this.showDialogOnInit = false,
  }) : super(key: key);

  @override
  State<ContactsPermissionWrapper> createState() => _ContactsPermissionWrapperState();
}

class _ContactsPermissionWrapperState extends State<ContactsPermissionWrapper> {
  bool _isCheckingPermission = false;

  @override
  void initState() {
    super.initState();
    if (widget.showDialogOnInit) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkAndRequestPermission();
      });
    }
  }

  Future<void> _checkAndRequestPermission() async {
    if (_isCheckingPermission) return;
    
    setState(() {
      _isCheckingPermission = true;
    });

    final consentProvider = Provider.of<ContactsConsentProvider>(context, listen: false);
    
    // Si ya tiene consentimiento, verificar si el permiso del sistema está concedido
    if (consentProvider.hasConsent) {
      final status = await Permission.contacts.status;
      if (status.isGranted) {
        widget.onPermissionGranted?.call();
      } else if (status.isDenied) {
        final result = await Permission.contacts.request();
        if (result.isGranted) {
          widget.onPermissionGranted?.call();
        } else {
          widget.onPermissionDenied?.call();
        }
      } else {
        // Permiso permanentemente denegado
        widget.onPermissionDenied?.call();
      }
    } else {
      // Mostrar diálogo de consentimiento
      final result = await ContactsConsentDialog.show(context);
      if (result == true) {
        // Usuario dio consentimiento, ahora solicitar permiso del sistema
        final status = await Permission.contacts.request();
        if (status.isGranted) {
          widget.onPermissionGranted?.call();
        } else {
          // Usuario dio consentimiento pero denegó el permiso del sistema
          consentProvider.revokeConsent();
          widget.onPermissionDenied?.call();
        }
      } else {
        // Usuario rechazó el consentimiento
        widget.onPermissionDenied?.call();
      }
    }

    setState(() {
      _isCheckingPermission = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_isCheckingPermission)
          Container(
            color: Colors.black54,
            child: const Center(
              child: CircularProgressIndicator(),
            ),
          ),
      ],
    );
  }
} 