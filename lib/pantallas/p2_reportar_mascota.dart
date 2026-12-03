// PawAlert - Pantalla 2: Reportar mascota perdida (Acción)
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../data/paw_store.dart';
import '../services/fotos.dart';
import '../widgets/common.dart';
import '../widgets/place_picker.dart';
import 'p5_detalle_reporte.dart';

class PantallaReportarMascota extends StatefulWidget {
  const PantallaReportarMascota({super.key});

  @override
  State<PantallaReportarMascota> createState() =>
      _PantallaReportarMascotaState();
}

class _PantallaReportarMascotaState extends State<PantallaReportarMascota> {
  static const _species = ['perro', 'gato', 'otro'];

  final _name = TextEditingController();
  final _place = TextEditingController();
  final _phone = TextEditingController();
  Uint8List? _photo;
  LatLng? _point;
  int _speciesIndex = 0;
  int _when = 0;
  bool _tried = false;
  bool _sending = false;

  @override
  void dispose() {
    _name.dispose();
    _place.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    setState(() => _tried = true);
    if (_name.text.trim().isEmpty || _place.text.trim().isEmpty) {
      showPawSnack(context, 'Completa el nombre y el lugar');
      return;
    }
    // "Nombre, resto de la descripción"
    final parts = _name.text.split(',');
    final description = parts.skip(1).join(',').trim();
    final days = [0, 1, 3][_when];
    setState(() => _sending = true);
    final pet = await runGuarded(
      context,
      () => PawStore.instance.report(
        PetDraft(
          name: parts.first.trim(),
          description: description,
          details: description.isEmpty ? 'Sin señas registradas' : description,
          species: _species[_speciesIndex],
          place: _place.text.trim(),
          phone: _phone.text.trim().isEmpty
              ? 'Sin teléfono'
              : _phone.text.trim(),
          status: PetStatus.lost,
          lastSeen: DateTime.now().subtract(Duration(days: days)),
          lat: _point?.latitude,
          lng: _point?.longitude,
          photo: _photo,
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (pet == null) return;
    showPawSnack(context, '¡Alerta publicada a tus vecinos!');
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => PantallaDetalleReporte(petId: pet.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PawAppBar(title: 'Reportar mascota perdida'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionLabel('Foto de la mascota'),
              UploadBox(
                icon: Icons.image_outlined,
                title: 'sube una foto',
                subtitle: 'cámara o $galleryName',
                photo: _photo,
                onTap: () async {
                  final choice = await pickPhoto(
                    context,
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
              const SectionLabel('Nombre y descripción'),
              PawTextField(
                controller: _name,
                hint:
                    'Firulais, mestizo café claro, collar rojo, orejas caídas',
                maxLines: 2,
                onChanged: (_) => setState(() {}),
                errorText: _tried && _name.text.trim().isEmpty
                    ? 'Escribe al menos el nombre'
                    : null,
              ),
              const SizedBox(height: 20),
              const SectionLabel('Último lugar donde se vio'),
              PlacePicker(
                controller: _place,
                hint: 'Av. Insurgentes esq. Roma, CDMX',
                point: _point,
                onPointChanged: (p) => setState(() => _point = p),
                onTextChanged: (_) => setState(() {}),
                errorText: _tried && _place.text.trim().isEmpty
                    ? 'Indica dónde se vio'
                    : null,
              ),
              const SizedBox(height: 20),
              const SectionLabel('Hace cuánto'),
              ChoiceChips(
                options: const ['Hoy', 'Ayer', 'Hace más'],
                selected: _when,
                onChanged: (i) => setState(() => _when = i),
              ),
              const SizedBox(height: 20),
              const SectionLabel('Teléfono de contacto'),
              PawTextField(
                controller: _phone,
                hint: '55 1234 5678',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 28),
              PrimaryButton(
                label: 'Publicar alerta',
                icon: Icons.campaign_outlined,
                loading: _sending,
                onPressed: _publish,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
