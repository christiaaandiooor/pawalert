// Ubicación GPS actual del teléfono (geolocator), para guardar dónde se
// perdió o se vio una mascota y luego poder llegar con Google/Apple Maps.
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../widgets/common.dart';

// Devuelve la posición actual o null. Con [context] avisa al usuario por
// qué falló; sin él (al abrir la app) no muestra nada ni pide permiso.
Future<Position?> currentPosition(BuildContext? context) async {
  void tell(String msg) {
    if (context != null && context.mounted) showPawSnack(context, msg);
  }

  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      tell('Activa la ubicación (GPS) del teléfono');
      return null;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && context != null) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      tell('Necesitamos permiso de ubicación para marcar el punto');
      return null;
    }
    if (permission == LocationPermission.deniedForever) {
      tell('Permiso de ubicación bloqueado. Actívalo en Ajustes');
      return null;
    }
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
  } catch (_) {
    tell('No se pudo obtener tu ubicación');
    return null;
  }
}
