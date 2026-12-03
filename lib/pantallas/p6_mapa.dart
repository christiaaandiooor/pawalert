// PawAlert - Pantalla 6: Mapa de reportes (mapa real de OpenStreetMap)
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../data/paw_store.dart';
import '../services/mapas.dart';
import '../services/ubicacion.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/paw_map.dart';
import 'p5_detalle_reporte.dart';

class PantallaMapa extends StatefulWidget {
  final String? selectedId;

  const PantallaMapa({super.key, this.selectedId});

  @override
  State<PantallaMapa> createState() => _PantallaMapaState();
}

class _PantallaMapaState extends State<PantallaMapa> {
  final _search = TextEditingController();
  final _map = MapController();
  int _filter = 0;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.selectedId;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Pet> get _visible {
    final store = PawStore.instance;
    final query = _search.text.trim().toLowerCase();
    return store.pets.where((p) {
      final d = store.distanceTo(p);
      final passFilter = switch (_filter) {
        1 => p.status == PetStatus.lost,
        2 => p.status == PetStatus.seen,
        3 => p.status != PetStatus.found && (d == null || d <= 1),
        _ => p.status != PetStatus.found,
      };
      final passSearch =
          query.isEmpty ||
          p.name.toLowerCase().contains(query) ||
          p.place.toLowerCase().contains(query);
      return passFilter && passSearch;
    }).toList();
  }

  void _select(Pet pet) {
    setState(() => _selectedId = pet.id);
    if (pet.hasCoords) _moveTo(LatLng(pet.lat!, pet.lng!));
  }

  void _moveTo(LatLng point) {
    try {
      _map.move(point, _map.camera.zoom < 15 ? 15 : _map.camera.zoom);
    } catch (_) {
      // El mapa aún no está listo.
    }
  }

  Future<void> _goToMe() async {
    final store = PawStore.instance;
    if (store.myLat == null) {
      final pos = await currentPosition(context);
      if (pos == null || !mounted) return;
      await runGuarded(
        context,
        () => store.setMyLocation(pos.latitude, pos.longitude),
      );
    }
    if (store.myLat != null) _moveTo(LatLng(store.myLat!, store.myLng!));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PawStore.instance,
      builder: (context, _) {
        final pets = _visible;
        final selected =
            pets.where((p) => p.id == _selectedId).firstOrNull ??
            pets.firstOrNull;
        final noCoords = pets.where((p) => !p.hasCoords).length;
        final distance = selected == null
            ? null
            : PawStore.instance.distanceTo(selected);
        return Scaffold(
          appBar: const PawAppBar(title: 'Mapa de reportes'),
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Column(
                    children: [
                      PawTextField(
                        controller: _search,
                        hint: 'Buscar nombre o colonia',
                        icon: Icons.search_rounded,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: ChoiceChips(
                          options: const [
                            'Todos',
                            'Perdidos',
                            'Avistados',
                            '1 km',
                          ],
                          selected: _filter,
                          onChanged: (i) => setState(() => _filter = i),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: AppColors.surfaceBorder,
                        width: 1.5,
                      ),
                    ),
                    child: Stack(
                      children: [
                        PawMap(
                          controller: _map,
                          pets: pets,
                          selectedId: selected?.id,
                          onSelectPet: _select,
                          center: selected != null && selected.hasCoords
                              ? LatLng(selected.lat!, selected.lng!)
                              : null,
                        ),
                        if (pets.isEmpty)
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.background.withValues(
                                  alpha: 0.92,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'No hay reportes con ese filtro',
                                style: TextStyle(color: AppColors.textMuted),
                              ),
                            ),
                          ),
                        if (noCoords > 0)
                          Positioned(
                            left: 10,
                            top: 10,
                            right: 60,
                            child: Text(
                              '$noCoords sin punto exacto (solo en la lista)',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                                backgroundColor: AppColors.background
                                    .withValues(alpha: 0.8),
                              ),
                            ),
                          ),
                        Positioned(
                          right: 12,
                          bottom: 12,
                          child: FloatingActionButton.small(
                            heroTag: 'myLocation',
                            tooltip: 'Mi ubicación',
                            onPressed: _goToMe,
                            backgroundColor: AppColors.background,
                            foregroundColor: AppColors.dark,
                            child: const Icon(Icons.my_location_rounded),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Tarjeta del pin seleccionado
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: selected == null
                      ? const SizedBox(height: 82)
                      : Row(
                          children: [
                            Expanded(
                              child: PetCard(
                                pet: selected,
                                detail: [
                                  if (distance != null)
                                    'A ${formatDistance(distance)}',
                                  timeAgo(selected.lastSeen),
                                ].join(' · '),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => PantallaDetalleReporte(
                                      petId: selected.id,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            IconButton.filled(
                              tooltip: 'Cómo llegar',
                              iconSize: 26,
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(56, 56),
                              ),
                              onPressed: () =>
                                  showDirectionsSheet(context, selected),
                              icon: const Icon(Icons.directions_rounded),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
