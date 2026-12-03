// Elegir un lugar de 3 formas, y todas se sincronizan entre sí:
//  1. Escribir la dirección y buscarla  -> se pone el pin en el mapa.
//  2. Usar la ubicación GPS actual       -> se escribe la dirección.
//  3. Tocar el mapa                      -> se escribe la dirección.
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../services/direcciones.dart';
import '../services/ubicacion.dart';
import '../theme/app_colors.dart';
import 'common.dart';
import 'paw_map.dart';

class PlacePicker extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final String? errorText;
  final LatLng? point;
  final ValueChanged<LatLng?> onPointChanged;
  final ValueChanged<String>? onTextChanged;

  const PlacePicker({
    super.key,
    required this.controller,
    required this.hint,
    required this.point,
    required this.onPointChanged,
    this.errorText,
    this.onTextChanged,
  });

  @override
  State<PlacePicker> createState() => _PlacePickerState();
}

class _PlacePickerState extends State<PlacePicker> {
  final _map = MapController();
  bool _locating = false;
  bool _searching = false;
  String? _status;

  // Mueve el pin, centra el mapa y escribe la dirección encontrada.
  Future<void> _setPoint(LatLng p, {bool fillAddress = true}) async {
    widget.onPointChanged(p);
    try {
      _map.move(p, 16);
    } catch (_) {
      // El mapa aún no se dibuja; usará el punto como centro inicial.
    }
    if (!fillAddress) return;
    setState(() => _status = 'Buscando la dirección…');
    final address = await addressFromCoords(p.latitude, p.longitude);
    if (!mounted) return;
    setState(() {
      if (address != null) {
        widget.controller.text = address;
        widget.onTextChanged?.call(address);
        _status = 'Dirección encontrada ✓ (puedes corregirla)';
      } else {
        _status = 'Punto marcado ✓ escribe la dirección o referencia';
      }
    });
  }

  Future<void> _useGps() async {
    setState(() => _locating = true);
    final pos = await currentPosition(context);
    if (!mounted) return;
    setState(() => _locating = false);
    if (pos != null) await _setPoint(LatLng(pos.latitude, pos.longitude));
  }

  Future<void> _search() async {
    FocusScope.of(context).unfocus();
    final text = widget.controller.text.trim();
    if (text.isEmpty) {
      showPawSnack(context, 'Escribe una dirección para buscarla');
      return;
    }
    setState(() => _searching = true);
    final found = await coordsFromAddress(text);
    if (!mounted) return;
    setState(() => _searching = false);
    if (found == null) {
      setState(
        () => _status =
            'No encontramos esa dirección; toca el mapa para marcarla',
      );
      return;
    }
    await _setPoint(LatLng(found.lat, found.lng), fillAddress: false);
    setState(() => _status = 'Dirección encontrada en el mapa ✓');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PawTextField(
          controller: widget.controller,
          hint: widget.hint,
          icon: Icons.place_outlined,
          errorText: widget.errorText,
          textInputAction: TextInputAction.search,
          onChanged: widget.onTextChanged,
          onSubmitted: (_) => _search(),
          suffix: _searching
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : IconButton(
                  tooltip: 'Buscar en el mapa',
                  icon: const Icon(Icons.travel_explore_rounded),
                  color: AppColors.primary,
                  onPressed: _search,
                ),
        ),
        const SizedBox(height: 10),
        LocationButton(
          locating: _locating,
          hasLocation: widget.point != null,
          onPressed: _useGps,
        ),
        const SizedBox(height: 10),
        Container(
          height: 190,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: widget.point == null
                  ? AppColors.surfaceBorder
                  : AppColors.primary,
              width: 1.5,
            ),
          ),
          child: Stack(
            children: [
              PawMap(
                controller: _map,
                zoom: widget.point == null ? 13 : 16,
                pickedPoint: widget.point,
                onTapPoint: (p) => _setPoint(p),
              ),
              if (widget.point == null)
                Positioned(
                  left: 12,
                  right: 12,
                  top: 10,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'toca el mapa para marcar el punto',
                        style: TextStyle(fontSize: 12, color: AppColors.text),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (_status != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              _status!,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.seenFg,
              ),
            ),
          ),
      ],
    );
  }
}
