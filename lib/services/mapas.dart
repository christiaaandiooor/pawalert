// "Cómo llegar": abre la ruta al lugar del reporte en Google Maps o
// Apple Maps usando url_launcher.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/paw_store.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';

bool get _isApple =>
    defaultTargetPlatform == TargetPlatform.iOS ||
    defaultTargetPlatform == TargetPlatform.macOS;

// Destino: coordenadas GPS si las hay, si no, el texto del lugar.
String _destination(Pet pet) =>
    pet.hasCoords ? '${pet.lat},${pet.lng}' : pet.place;

Uri googleMapsUrl(Pet pet) => Uri.https('www.google.com', '/maps/dir/', {
  'api': '1',
  'destination': _destination(pet),
  'travelmode': 'walking',
});

Uri appleMapsUrl(Pet pet) => Uri.https('maps.apple.com', '/', {
  'daddr': _destination(pet),
  'dirflg': 'w', // a pie
});

// App de Google Maps en iPhone (si está instalada).
Uri _googleMapsIosApp(Pet pet) => Uri(
  scheme: 'comgooglemaps',
  queryParameters: {'daddr': _destination(pet), 'directionsmode': 'walking'},
);

Future<void> openInGoogleMaps(BuildContext context, Pet pet) async {
  // En iPhone se prefiere la app de Google Maps; en Android el enlace
  // https abre la app automáticamente.
  if (_isApple && await canLaunchUrl(_googleMapsIosApp(pet))) {
    await launchUrl(_googleMapsIosApp(pet));
    return;
  }
  if (context.mounted) await _launch(context, googleMapsUrl(pet));
}

Future<void> openInAppleMaps(BuildContext context, Pet pet) =>
    _launch(context, appleMapsUrl(pet));

Future<void> _launch(BuildContext context, Uri url) async {
  final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    showPawSnack(context, 'No se pudo abrir la app de mapas');
  }
}

// Hoja para elegir con qué app de mapas ir. Apple Maps solo aparece en
// iPhone/iPad/Mac, donde viene instalada.
Future<void> showDirectionsSheet(BuildContext context, Pet pet) {
  return showModalBottomSheet<void>(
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
            const SectionLabel('Cómo llegar'),
            Text(
              pet.hasCoords
                  ? '${pet.place} · ubicación exacta'
                  : '${pet.place} · búsqueda por dirección',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: Icon(Icons.map_outlined, color: AppColors.dark),
              title: const Text(
                'Abrir en Google Maps',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                openInGoogleMaps(context, pet);
              },
            ),
            if (_isApple)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                leading: Icon(Icons.navigation_outlined, color: AppColors.dark),
                title: const Text(
                  'Abrir en Apple Maps',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  openInAppleMaps(context, pet);
                },
              ),
          ],
        ),
      ),
    ),
  );
}
