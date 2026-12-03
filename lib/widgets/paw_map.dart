// Mapa real con OpenStreetMap (flutter_map): gratis y sin API key.
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../data/paw_store.dart';
import '../theme/app_colors.dart';

// Centro de la CDMX, por si no hay nada mejor que mostrar.
const fallbackCenter = LatLng(19.4326, -99.1332);

class PawMap extends StatelessWidget {
  // Las pruebas automáticas lo apagan (no hay internet para los mosaicos).
  static bool showTiles = true;

  final List<Pet> pets;
  final String? selectedId;
  final ValueChanged<Pet>? onSelectPet;
  final MapController? controller;
  final LatLng? center;
  final double zoom;
  final bool interactive;
  // Para elegir un punto tocando el mapa (formularios).
  final LatLng? pickedPoint;
  final ValueChanged<LatLng>? onTapPoint;
  final bool compactPins;

  const PawMap({
    super.key,
    this.pets = const [],
    this.selectedId,
    this.onSelectPet,
    this.controller,
    this.center,
    this.zoom = 14,
    this.interactive = true,
    this.pickedPoint,
    this.onTapPoint,
    this.compactPins = false,
  });

  @override
  Widget build(BuildContext context) {
    final store = PawStore.instance;
    final me = store.myLat != null ? LatLng(store.myLat!, store.myLng!) : null;
    final withCoords = pets.where((p) => p.hasCoords).toList();
    final start =
        center ??
        pickedPoint ??
        me ??
        (withCoords.isEmpty
            ? fallbackCenter
            : LatLng(withCoords.first.lat!, withCoords.first.lng!));
    final dark = Theme.of(context).brightness == Brightness.dark;

    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: start,
        initialZoom: zoom,
        minZoom: 3,
        maxZoom: 19,
        backgroundColor: AppColors.surface,
        interactionOptions: InteractionOptions(
          flags: interactive
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
        onTap: onTapPoint == null ? null : (_, point) => onTapPoint!(point),
      ),
      children: [
        if (showTiles)
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.pawalert',
            // En modo oscuro el mapa también se oscurece.
            tileBuilder: dark ? darkModeTileBuilder : null,
          ),
        MarkerLayer(
          markers: [
            if (me != null)
              Marker(point: me, width: 34, height: 34, child: const _MyDot()),
            for (final pet in withCoords)
              Marker(
                point: LatLng(pet.lat!, pet.lng!),
                width: compactPins ? 30 : 96,
                height: compactPins ? 30 : 58,
                alignment: Alignment.topCenter,
                child: compactPins
                    ? Icon(Icons.location_on, color: pet.status.fg, size: 30)
                    : MapPin(
                        pet: pet,
                        selected: pet.id == selectedId,
                        onTap: onSelectPet == null
                            ? null
                            : () => onSelectPet!(pet),
                      ),
              ),
            if (pickedPoint != null)
              Marker(
                point: pickedPoint!,
                width: 40,
                height: 40,
                alignment: Alignment.topCenter,
                child: Icon(
                  Icons.location_on,
                  color: AppColors.lostFg,
                  size: 40,
                ),
              ),
          ],
        ),
        if (showTiles)
          SimpleAttributionLayer.singleLink(
            text: '© OpenStreetMap',
            alignment: Alignment.bottomLeft,
          ),
      ],
    );
  }
}

class _MyDot extends StatelessWidget {
  const _MyDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.foundFg.withValues(alpha: 0.25),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: AppColors.foundFg,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
          ),
        ),
      ),
    );
  }
}

// Pin con el nombre de la mascota.
class MapPin extends StatelessWidget {
  final Pet pet;
  final bool selected;
  final VoidCallback? onTap;

  const MapPin({
    super.key,
    required this.pet,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = pet.status.fg;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: selected ? 1.15 : 1,
        duration: const Duration(milliseconds: 150),
        alignment: Alignment.bottomCenter,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(10),
                border: selected
                    ? Border.all(color: Colors.white, width: 2)
                    : null,
              ),
              child: Text(
                pet.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.background,
                ),
              ),
            ),
            Icon(Icons.location_on, color: color, size: 30),
          ],
        ),
      ),
    );
  }
}
