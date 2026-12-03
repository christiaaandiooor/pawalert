// PawAlert - Pantalla 4: Vi una mascota
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../data/paw_store.dart';
import '../services/fotos.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/place_picker.dart';
import 'p5_detalle_reporte.dart';

class PantallaViUnaMascota extends StatefulWidget {
  const PantallaViUnaMascota({super.key});

  @override
  State<PantallaViUnaMascota> createState() => _PantallaViUnaMascotaState();
}

class _PantallaViUnaMascotaState extends State<PantallaViUnaMascota> {
  static const _species = ['perro', 'gato', 'otro'];
  static const _speciesNames = ['Perro', 'Gato', 'Animal'];
  static const _conditions = ['Lo estoy viendo', 'Ya se fue', 'Lo resguardé'];

  final _description = TextEditingController();
  final _place = TextEditingController();
  Uint8List? _photo;
  LatLng? _point;
  int _speciesIndex = 0;
  int _status = 0;
  bool _tried = false;
  bool _sending = false;

  @override
  void dispose() {
    _description.dispose();
    _place.dispose();
    super.dispose();
  }

  // Mascotas perdidas (de otros) que podrían coincidir, las más cercanas
  // primero.
  List<Pet> get _matches {
    final store = PawStore.instance;
    final list = store.pets
        .where((p) => p.status == PetStatus.lost && !p.isMine)
        .toList();
    list.sort(
      (a, b) =>
          (store.distanceTo(a) ?? 999).compareTo(store.distanceTo(b) ?? 999),
    );
    return list;
  }

  Future<void> _send() async {
    setState(() => _tried = true);
    if (_place.text.trim().isEmpty) {
      showPawSnack(context, 'Indica dónde lo viste');
      return;
    }
    final description = _description.text.trim();
    final species = _speciesNames[_speciesIndex];
    setState(() => _sending = true);
    final pet = await runGuarded(
      context,
      () => PawStore.instance.report(
        PetDraft(
          name: '$species sin nombre',
          description: description.isEmpty ? species : description,
          details:
              '${description.isEmpty ? 'Sin descripción' : description}. '
              'Estado: ${_conditions[_status]}.',
          species: _species[_speciesIndex],
          place: _place.text.trim(),
          phone: 'Contactar por el chat de la app',
          status: PetStatus.seen,
          lastSeen: DateTime.now(),
          lat: _point?.latitude,
          lng: _point?.longitude,
          photo: _photo,
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (pet == null) return;
    showPawSnack(context, 'Avistamiento enviado. ¡Gracias!');
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => PantallaDetalleReporte(petId: pet.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final matches = _matches;
    return Scaffold(
      appBar: const PawAppBar(title: 'Vi una mascota'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Aviso superior
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.seenBg,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Icon(Icons.visibility_outlined, color: AppColors.seenFg),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Gracias por ayudar. Si se parece a alguna de las mascotas perdidas de abajo, tócala para avisar a su dueño.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: AppColors.dark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionLabel('¿Es alguna de estas?'),
              if (matches.isEmpty)
                Text(
                  'No hay mascotas perdidas reportadas ahora.',
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                )
              else
                SizedBox(
                  height: 104,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: matches.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, i) {
                      final pet = matches[i];
                      return _MatchChip(
                        pet: pet,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                PantallaDetalleReporte(petId: pet.id),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 20),
              const SectionLabel('Toma una foto'),
              UploadBox(
                icon: Icons.photo_camera_outlined,
                title: 'abrir cámara',
                subtitle: 'o elige de la $galleryName',
                photo: _photo,
                onTap: () async {
                  final choice = await pickPhoto(
                    context,
                    title: 'Foto del avistamiento',
                    canRemove: _photo != null,
                  );
                  if (choice != null) setState(() => _photo = choice.bytes);
                },
              ),
              const SizedBox(height: 20),
              const SectionLabel('¿Qué animal es?'),
              ChoiceChips(
                options: const ['🐶 Perro', '🐱 Gato', '🐾 Otro'],
                selected: _speciesIndex,
                onChanged: (i) => setState(() => _speciesIndex = i),
              ),
              const SizedBox(height: 20),
              const SectionLabel('¿Cómo está?'),
              ChoiceChips(
                options: _conditions,
                selected: _status,
                onChanged: (i) => setState(() => _status = i),
              ),
              const SizedBox(height: 20),
              const SectionLabel('Descripción'),
              PawTextField(
                controller: _description,
                hint: 'Perro pequeño blanco, sin collar, parece asustado',
                maxLines: 3,
              ),
              const SizedBox(height: 20),
              const SectionLabel('¿Dónde lo viste?'),
              PlacePicker(
                controller: _place,
                hint: 'Parque México, Condesa',
                point: _point,
                onPointChanged: (p) => setState(() => _point = p),
                onTextChanged: (_) => setState(() {}),
                errorText: _tried && _place.text.trim().isEmpty
                    ? 'Indica dónde lo viste'
                    : null,
              ),
              const SizedBox(height: 28),
              PrimaryButton(
                label: 'Enviar avistamiento',
                icon: Icons.send_rounded,
                color: AppColors.darkFill,
                loading: _sending,
                onPressed: _send,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MatchChip extends StatelessWidget {
  final Pet pet;
  final VoidCallback onTap;

  const _MatchChip({required this.pet, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          width: 96,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.surfaceBorder),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PetThumb(
                pet: pet,
                size: 36,
                radius: 10,
                iconColor: AppColors.lostFg,
              ),
              const SizedBox(height: 6),
              Text(
                pet.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              Text(
                pet.place,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
