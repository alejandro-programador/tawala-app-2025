import 'dart:io';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

class ImageUtils {
  static Future<File> createThumbnail(File imageFile, {int maxWidth = 300, int maxHeight = 300}) async {
    try {
      // Leer la imagen original
      final bytes = await imageFile.readAsBytes();
      print('Tamaño original de la imagen: ${bytes.length} bytes');
      
      // Intentar decodificar la imagen
      final image = img.decodeImage(bytes);
      
      if (image == null) {
        print('Error: No se pudo decodificar la imagen. Formato de archivo: ${path.extension(imageFile.path)}');
        // Si no se puede decodificar, devolver la imagen original
        return imageFile;
      }

      print('Dimensiones originales: ${image.width}x${image.height}');

      // Calcular las nuevas dimensiones manteniendo la proporción
      int width = image.width;
      int height = image.height;
      
      if (width > maxWidth || height > maxHeight) {
        if (width / height > maxWidth / maxHeight) {
          height = (height * maxWidth / width).round();
          width = maxWidth;
        } else {
          width = (width * maxHeight / height).round();
          height = maxHeight;
        }
      }

      print('Nuevas dimensiones: ${width}x${height}');

      // Redimensionar la imagen
      final thumbnail = img.copyResize(
        image,
        width: width,
        height: height,
        interpolation: img.Interpolation.linear,
      );

      // Comprimir la imagen
      final compressedBytes = img.encodeJpg(thumbnail, quality: 85);
      print('Tamaño después de la compresión: ${compressedBytes.length} bytes');

      // Guardar la imagen comprimida en un archivo temporal
      final tempDir = await getTemporaryDirectory();
      final tempPath = path.join(tempDir.path, 'thumbnail_${path.basename(imageFile.path)}');
      final thumbnailFile = File(tempPath);
      await thumbnailFile.writeAsBytes(compressedBytes);

      return thumbnailFile;
    } catch (e) {
      print('Error en createThumbnail: $e');
      // En caso de error, devolver la imagen original
      return imageFile;
    }
  }
} 