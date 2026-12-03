// Convertir coordenadas en una dirección escrita y al revés, con el
// geocodificador del propio teléfono (paquete geocoding, gratis y sin
// API key). Funciona en Android e iOS.
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:geocoding/geocoding.dart';

bool get _supported =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

final _geocoder = _supported
    ? Geocoding(locale: const Locale('es', 'MX'))
    : null;

// "Av. Insurgentes Sur 123, Roma Norte, Ciudad de México"
Future<String?> addressFromCoords(double lat, double lng) async {
  try {
    final places = await _geocoder?.placemarkFromCoordinates(lat, lng);
    if (places == null || places.isEmpty) return null;
    final p = places.first;
    final street = [
      p.thoroughfare,
      p.subThoroughfare,
    ].where((s) => s != null && s.trim().isNotEmpty).join(' ');
    final parts = <String>[
      if (street.isNotEmpty) street else ?p.name,
      ?p.subLocality,
      ?p.locality,
    ].where((s) => s.trim().isNotEmpty).toSet().toList();
    return parts.isEmpty ? null : parts.join(', ');
  } catch (e) {
    debugPrint('Sin dirección para $lat,$lng: $e');
    return null;
  }
}

// Busca la dirección escrita y devuelve sus coordenadas.
Future<({double lat, double lng})?> coordsFromAddress(String address) async {
  if (address.trim().isEmpty) return null;
  try {
    final found = await _geocoder?.locationFromAddress(address);
    if (found == null || found.isEmpty) return null;
    return (lat: found.first.latitude, lng: found.first.longitude);
  } catch (e) {
    debugPrint('No se encontró "$address": $e');
    return null;
  }
}
