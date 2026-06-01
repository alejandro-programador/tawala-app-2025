import 'dart:convert';

/// Esteganografía en texto (caracteres de ancho cero), compatible con el backend Laravel.
class SteganographyService {
  static const String _bom = '\uFEFF';
  static const String _wordJoiner = '\u2060';
  static const String _zwsp = '\u200B';
  static const String _zwnj = '\u200C';

  /// Mensaje público visible con el mensaje privado oculto dentro.
  static String hide({
    required String publicMessage,
    required String privateMessage,
  }) {
    if (publicMessage.trim().isEmpty) {
      throw ArgumentError('El mensaje público no puede estar vacío');
    }
    if (privateMessage.trim().isEmpty) {
      throw ArgumentError('El mensaje privado no puede estar vacío');
    }

    final privateBinary = _str2bin(privateMessage);
    final hiddenPrivate = _bin2hidden(privateBinary);
    final wrapped = '$_bom$hiddenPrivate$_bom';
    return publicMessage + wrapped;
  }

  /// Extrae el mensaje privado oculto en un texto encriptado.
  static String reveal(String encodedMessage) {
    if (encodedMessage.trim().isEmpty) {
      throw ArgumentError('El mensaje encriptado no puede estar vacío');
    }

    final unwrapped = _unwrap(encodedMessage);
    final hiddenPart = unwrapped ?? encodedMessage;
    final binary = _hidden2bin(hiddenPart);
    final revealed = _bin2str(binary);

    if (revealed.trim().isEmpty) {
      throw FormatException('No se encontró un mensaje privado oculto');
    }
    return revealed;
  }

  static bool looksEncrypted(String text) {
    return text.contains(_bom) ||
        text.contains(_zwsp) ||
        text.contains(_zwnj) ||
        text.contains(_wordJoiner);
  }

  /// Parte visible del mensaje público (antes de los marcadores ocultos).
  static String visiblePublicText(String encoded) {
    final idx = encoded.indexOf(_bom);
    if (idx > 0) {
      return encoded.substring(0, idx).trim();
    }
    if (looksEncrypted(encoded)) {
      return 'Mensaje encriptado';
    }
    return encoded;
  }

  static String _str2bin(String text) {
    final bytes = utf8.encode(text);
    return bytes.map((b) => b.toRadixString(2)).join(' ');
  }

  static String _bin2str(String bin) {
    final parts = bin.split(' ').where((p) => p.isNotEmpty).toList();
    final bytes = parts.map((p) => int.parse(p, radix: 2)).toList();
    return utf8.decode(bytes);
  }

  static String _bin2hidden(String binary) {
    return binary
        .replaceAll(' ', _wordJoiner)
        .replaceAll('0', _zwsp)
        .replaceAll('1', _zwnj);
  }

  static String _hidden2bin(String hidden) {
    return hidden
        .replaceAll(_wordJoiner, ' ')
        .replaceAll(_zwsp, '0')
        .replaceAll(_zwnj, '1');
  }

  static String? _unwrap(String text) {
    if (!text.contains(_bom)) return null;
    final parts = text.split(_bom);
    if (parts.length < 2) return null;
    for (final part in parts) {
      if (part.contains(_zwsp) || part.contains(_zwnj)) {
        return part;
      }
    }
    return parts.length >= 2 ? parts[1] : null;
  }
}
