// Tomar una foto con la cámara o elegirla de la galería (Android) /
// fototeca (iOS) usando image_picker.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_colors.dart';
import '../widgets/common.dart';

// Resultado de la hoja de fotos. `bytes == null` significa "quitar foto".
// Si el usuario cancela, pickPhoto devuelve null (no un PhotoChoice).
class PhotoChoice {
  final Uint8List? bytes;
  const PhotoChoice(this.bytes);
}

final _picker = ImagePicker();

bool get _isApple =>
    defaultTargetPlatform == TargetPlatform.iOS ||
    defaultTargetPlatform == TargetPlatform.macOS;

// Nombre que usa cada sistema para su carrete de fotos.
String get galleryName => _isApple ? 'fototeca' : 'galería';

// Muestra la hoja "Tomar foto / Elegir de la galería / Quitar foto".
Future<PhotoChoice?> pickPhoto(
  BuildContext context, {
  String title = 'Foto de la mascota',
  bool canRemove = false,
  bool frontCamera = false,
}) async {
  final canUseCamera = _picker.supportsImageSource(ImageSource.camera);
  final source = await showModalBottomSheet<Object>(
    context: context,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionLabel(title),
            if (canUseCamera)
              _SheetOption(
                icon: Icons.photo_camera_outlined,
                label: 'Tomar foto',
                onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
              ),
            _SheetOption(
              icon: Icons.photo_library_outlined,
              label: 'Elegir de la $galleryName',
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
            if (canRemove)
              _SheetOption(
                icon: Icons.delete_outline,
                label: 'Quitar foto',
                color: AppColors.lostFg,
                onTap: () => Navigator.pop(sheetContext, 'remove'),
              ),
          ],
        ),
      ),
    ),
  );
  if (source == null) return null;
  if (source == 'remove') return const PhotoChoice(null);

  try {
    final file = await _picker.pickImage(
      source: source as ImageSource,
      // Fotos más ligeras: suficientes para la app y no llenan la memoria.
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 80,
      preferredCameraDevice: frontCamera
          ? CameraDevice.front
          : CameraDevice.rear,
    );
    if (file == null) return null;
    return PhotoChoice(await file.readAsBytes());
  } on PlatformException catch (e) {
    if (context.mounted) {
      final denied = e.code.contains('access_denied');
      showPawSnack(
        context,
        denied
            ? 'Sin permiso. Actívalo en Ajustes para usar la '
                  '${source == ImageSource.camera ? 'cámara' : galleryName}.'
            : 'No se pudo abrir la ${source == ImageSource.camera ? 'cámara' : galleryName}.',
      );
    }
    return null;
  }
}

class _SheetOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _SheetOption({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: Icon(icon, color: color ?? AppColors.dark),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: color ?? AppColors.dark,
        ),
      ),
      onTap: onTap,
    );
  }
}
