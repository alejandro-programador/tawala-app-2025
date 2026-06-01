/// Portapapeles en memoria para pasar un mensaje encriptado al flujo de desencriptar.
class EncryptedMessageBuffer {
  EncryptedMessageBuffer._();

  static String? pendingEncryptedText;

  static void set(String text) {
    pendingEncryptedText = text;
  }

  static String? take() {
    final value = pendingEncryptedText;
    pendingEncryptedText = null;
    return value;
  }
}
