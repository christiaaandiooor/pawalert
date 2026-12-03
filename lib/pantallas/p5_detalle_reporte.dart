// PawAlert - Pantalla 5: Detalle del reporte
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/paw_store.dart';
import '../services/fotos.dart';
import '../services/mapas.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/paw_map.dart';
import 'p10_chat.dart';
import 'p3_mascota_encontrada.dart';
import 'p6_mapa.dart';

class PantallaDetalleReporte extends StatelessWidget {
  final String petId;

  const PantallaDetalleReporte({super.key, required this.petId});

  @override
  Widget build(BuildContext context) {
    final store = PawStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final pet = store.petById(petId);
        if (pet == null) {
          return const Scaffold(
            appBar: PawAppBar(title: 'Detalle del reporte'),
            body: Center(child: Text('Este reporte ya no existe')),
          );
        }
        final distance = store.distanceTo(pet);
        return Scaffold(
          appBar: PawAppBar(
            title: 'Detalle del reporte',
            actions: [
              IconButton(
                tooltip: 'Compartir',
                onPressed: () => _share(context, pet),
                icon: const Icon(Icons.share_outlined),
              ),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Photo(pet: pet),
                  const SizedBox(height: 18),
                  Text(
                    pet.name,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: AppColors.text,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    pet.isMine
                        ? '${pet.description} · Tu reporte'
                        : '${pet.description} · Reporta ${pet.owner}',
                    style: TextStyle(fontSize: 14, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 18),
                  _InfoRow(
                    icon: Icons.place_outlined,
                    title: distance == null
                        ? 'Último lugar visto'
                        : 'Último lugar visto · a ${formatDistance(distance)}',
                    value: pet.place,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PantallaMapa(selectedId: pet.id),
                      ),
                    ),
                  ),
                  if (pet.hasCoords) ...[
                    _MiniMap(pet: pet),
                    const SizedBox(height: 14),
                  ],
                  _InfoRow(
                    icon: Icons.schedule_rounded,
                    title: 'Visto por última vez',
                    value: timeAgo(pet.lastSeen),
                  ),
                  _InfoRow(
                    icon: Icons.info_outline_rounded,
                    title: 'Señas particulares',
                    value: pet.details,
                  ),
                  if (pet.status != PetStatus.found) ...[
                    SecondaryButton(
                      label: 'Cómo llegar',
                      icon: Icons.directions_walk_rounded,
                      onPressed: () => showDirectionsSheet(context, pet),
                    ),
                    const SizedBox(height: 18),
                  ],
                  SectionLabel(
                    'Avistamientos de vecinos (${pet.sightings.length})',
                  ),
                  if (pet.sightings.isEmpty)
                    Text(
                      'Aún no hay avistamientos.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  for (final s in pet.sightings) ...[
                    _SightingTile(sighting: s),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 18),
                  ..._actions(context, pet),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // Los botones cambian según quién ve el reporte y su estado.
  List<Widget> _actions(BuildContext context, Pet pet) {
    final store = PawStore.instance;
    if (pet.status == PetStatus.found) {
      return [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.foundBg,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            '🏠 ¡Esta mascota ya está en casa!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.foundFg,
            ),
          ),
        ),
      ];
    }
    if (pet.isMine) {
      return [
        PrimaryButton(
          label: 'Marcar como encontrado',
          icon: Icons.home_rounded,
          color: AppColors.isDark ? AppColors.darkFill : AppColors.seenFg,
          onPressed: () async {
            final ok = await confirm(
              context,
              title: '¿${pet.name} ya apareció?',
              message: 'El reporte dejará de mostrarse a los vecinos.',
              okLabel: 'Sí, ya está en casa',
            );
            if (!ok || !context.mounted) return;
            final done = await runGuarded(
              context,
              () => store.markFound(pet).then((_) => true),
            );
            if (done != true || !context.mounted) return;
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => PantallaMascotaEncontrada(petId: pet.id),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        SecondaryButton(
          label: 'Agregar avistamiento',
          icon: Icons.add_location_alt_outlined,
          onPressed: () => _addSighting(context, pet),
        ),
        const SizedBox(height: 4),
        Center(
          child: TextButton.icon(
            onPressed: () async {
              final ok = await confirm(
                context,
                title: 'Eliminar reporte',
                message: 'Se borrará el reporte de ${pet.name}.',
                okLabel: 'Eliminar',
              );
              if (!ok || !context.mounted) return;
              final done = await runGuarded(
                context,
                () => store.deleteReport(pet).then((_) => true),
              );
              if (done != true || !context.mounted) return;
              Navigator.pop(context);
              showPawSnack(context, 'Reporte eliminado');
            },
            icon: Icon(Icons.delete_outline, color: AppColors.lostFg),
            label: Text(
              'Eliminar reporte',
              style: TextStyle(color: AppColors.lostFg),
            ),
          ),
        ),
      ];
    }
    return [
      PrimaryButton(
        label: 'Contactar al dueño',
        icon: Icons.chat_bubble_outline_rounded,
        onPressed: () => _contact(context, pet),
      ),
      const SizedBox(height: 12),
      SecondaryButton(
        label: 'Lo vi, reportar avistamiento',
        icon: Icons.visibility_outlined,
        onPressed: () => _addSighting(context, pet),
      ),
    ];
  }

  void _share(BuildContext context, Pet pet) {
    final where = pet.hasCoords ? ' ${googleMapsUrl(pet)}' : '';
    Clipboard.setData(
      ClipboardData(
        text:
            '🚨 PawAlert: ${pet.name} (${pet.description}) - '
            '${pet.status.label} en ${pet.place}.$where Tel: ${pet.phone}',
      ),
    );
    showPawSnack(context, 'Texto copiado, pégalo donde quieras compartirlo');
  }

  Future<void> _addSighting(BuildContext context, Pet pet) async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        title: Text('¿Dónde viste a ${pet.name}?'),
        content: PawTextField(
          controller: controller,
          hint: 'Ej. Cerca del mercado, iba hacia el norte',
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Enviar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (text == null || text.isEmpty || !context.mounted) return;
    final s = await runGuarded(
      context,
      () => PawStore.instance.addSighting(pet, text),
    );
    if (s != null && context.mounted) {
      showPawSnack(
        context,
        pet.isMine ? 'Avistamiento agregado' : '¡Gracias! Avisamos al dueño',
      );
    }
  }

  void _contact(BuildContext context, Pet pet) {
    final hasPhone = RegExp(r'\d{6,}').hasMatch(pet.phone.replaceAll(' ', ''));
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionLabel('Contactar al dueño'),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: InitialAvatar(pet.owner),
                title: Text(
                  pet.owner,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(pet.phone),
              ),
              const SizedBox(height: 8),
              PrimaryButton(
                label: 'Enviar mensaje por el chat',
                icon: Icons.chat_bubble_outline_rounded,
                onPressed: () async {
                  Navigator.pop(sheetContext);
                  final c = await runGuarded(
                    context,
                    () => PawStore.instance.openChat(pet),
                  );
                  if (c == null || !context.mounted) return;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PantallaChat(
                        conversationId: c.id,
                        draft: 'Hola, creo que vi a ${pet.name}.',
                      ),
                    ),
                  );
                },
              ),
              if (hasPhone) ...[
                const SizedBox(height: 10),
                SecondaryButton(
                  label: 'Llamar',
                  icon: Icons.call_outlined,
                  onPressed: () async {
                    Navigator.pop(sheetContext);
                    final ok = await launchUrl(
                      Uri(scheme: 'tel', path: pet.phone.replaceAll(' ', '')),
                    );
                    if (!ok && context.mounted) {
                      Clipboard.setData(ClipboardData(text: pet.phone));
                      showPawSnack(context, 'Teléfono copiado: ${pet.phone}');
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  final Pet pet;
  const _Photo({required this.pet});

  Future<void> _change(BuildContext context) async {
    final choice = await pickPhoto(context, canRemove: pet.hasPhoto);
    if (choice == null || !context.mounted) return;
    await runGuarded(
      context,
      () => PawStore.instance.setPetPhoto(pet, choice.bytes),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 240,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.surfaceBorder, width: 1.5),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: pet.hasPhoto ? () => _viewFull(context) : null,
            child: PetPhoto(pet: pet, iconSize: 72),
          ),
          Positioned(left: 14, top: 14, child: StatusBadge.of(pet.status)),
          // El dueño del reporte puede agregar o cambiar la foto.
          if (pet.isMine)
            Positioned(
              right: 12,
              bottom: 12,
              child: FilledButton.tonalIcon(
                onPressed: () => _change(context),
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: Text(pet.hasPhoto ? 'Cambiar' : 'Agregar foto'),
              ),
            ),
        ],
      ),
    );
  }

  // Foto a pantalla completa con zoom.
  void _viewFull(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(pet.name),
          ),
          body: Center(
            child: InteractiveViewer(
              maxScale: 5,
              child: PetPhoto(pet: pet, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }
}

// Mapa pequeño con el punto exacto del reporte.
class _MiniMap extends StatelessWidget {
  final Pet pet;
  const _MiniMap({required this.pet});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PantallaMapa(selectedId: pet.id)),
      ),
      child: Container(
        height: 150,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.surfaceBorder),
        ),
        child: AbsorbPointer(
          child: PawMap(
            pets: [pet],
            center: LatLng(pet.lat!, pet.lng!),
            zoom: 16,
            interactive: false,
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback? onTap;

  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'Ver mapa ›',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SightingTile extends StatelessWidget {
  final Sighting sighting;

  const _SightingTile({required this.sighting});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.seenBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          InitialAvatar(sighting.who, radius: 16, color: AppColors.seenFg),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${sighting.who} · ${timeAgo(sighting.time)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.seenFg,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sighting.text,
                  style: TextStyle(fontSize: 13, color: AppColors.dark),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
