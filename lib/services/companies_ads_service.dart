import 'package:firebase_storage/firebase_storage.dart';

/// Imágenes publicitarias en Storage: carpeta `companies/`.
class CompaniesAdsService {
  CompaniesAdsService._();

  static const _imageExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.gif',
    '.webp',
    '.bmp',
  };

  static bool _isImageFile(String name) {
    final lower = name.toLowerCase();
    return _imageExtensions.any(lower.endsWith);
  }

  static Future<List<String>> loadBannerImageUrls() async {
    try {
      final urls = <String>[];
      await _collectFromRef(FirebaseStorage.instance.ref('companies'), urls);
      return urls;
    } catch (_) {
      return [];
    }
  }

  static Future<void> _collectFromRef(
    Reference ref,
    List<String> urls,
  ) async {
    final result = await ref.listAll();

    for (final item in result.items) {
      if (!_isImageFile(item.name)) continue;
      try {
        urls.add(await item.getDownloadURL());
      } catch (_) {}
    }

    for (final prefix in result.prefixes) {
      await _collectFromRef(prefix, urls);
    }
  }
}
