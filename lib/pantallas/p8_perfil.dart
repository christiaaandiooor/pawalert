// PawAlert - Pantalla 8: Mi perfil
import 'package:flutter/material.dart';

import '../data/paw_store.dart';
import '../data/settings.dart';
import '../services/fotos.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import 'p2_reportar_mascota.dart';
import 'p5_detalle_reporte.dart';

class PantallaPerfil extends StatelessWidget {
  const PantallaPerfil({super.key});

  static const _radiusLabels = ['500 m', '1 km', '3 km', '5 km'];

  @override
  Widget build(BuildContext context) {
    final store = PawStore.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([store, AppSettings.instance]),
      builder: (context, _) => Scaffold(
        appBar: const PawAppBar(title: 'Mi perfil'),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Encabezado del usuario
                Row(
                  children: [
                    // Toca la foto para cambiarla (cámara frontal o galería).
                    Tooltip(
                      message: 'Cambiar foto de perfil',
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => _changeAvatar(context),
                        child: Stack(
                          children: [
                            const UserAvatar(),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: AppColors.darkFill,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.background,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.photo_camera,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            store.userName,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              if (store.colonia.isNotEmpty) store.colonia,
                              if (!store.isDemo) ?store.me?.email,
                            ].join('\n'),
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Editar perfil',
                      onPressed: () => _editProfile(context),
                      icon: const Icon(Icons.edit_outlined),
                      color: AppColors.dark,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Estadísticas
                Row(
                  children: [
                    _StatBox(
                      value: '${store.myReportsCount}',
                      label: 'Reportes',
                    ),
                    const SizedBox(width: 10),
                    _StatBox(
                      value: '${store.sightingsMade}',
                      label: 'Avistamientos',
                    ),
                    const SizedBox(width: 10),
                    _StatBox(
                      value: '${store.reunitedCount}',
                      label: 'Reunidos',
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const SectionLabel('Mis reportes'),
                if (store.myPets.isEmpty)
                  TextButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PantallaReportarMascota(),
                      ),
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Aún no tienes reportes. Crear uno'),
                  ),
                for (final pet in store.myPets) ...[
                  PetCard(
                    pet: pet,
                    detail:
                        '${timeAgo(pet.lastSeen)} · '
                        '${pet.sightings.length} avistamientos',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PantallaDetalleReporte(petId: pet.id),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 14),
                const SectionLabel('Preferencias'),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.surfaceBorder),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: AppColors.primary,
                      value: store.alertsOn,
                      onChanged: (v) =>
                          runGuarded(context, () => store.setAlerts(v)),
                      title: Text(
                        'Alertas cercanas',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      subtitle: Text(
                        'Recibe avisos de mascotas perdidas en tu zona',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const SectionLabel('Radio de alertas'),
                ChoiceChips(
                  options: _radiusLabels,
                  selected: PawStore.radiusOptions.indexOf(store.radiusKm),
                  onChanged: (i) {
                    runGuarded(
                      context,
                      () => store.setRadius(PawStore.radiusOptions[i]),
                    );
                    showPawSnack(
                      context,
                      'Verás reportes a ${_radiusLabels[i]} de ti',
                    );
                  },
                ),
                const SizedBox(height: 16),
                const SectionLabel('Apariencia'),
                ChoiceChips(
                  options: const ['📱 Sistema', '☀️ Claro', '🌙 Oscuro'],
                  selected: switch (AppSettings.instance.themeMode) {
                    ThemeMode.system => 0,
                    ThemeMode.light => 1,
                    ThemeMode.dark => 2,
                  },
                  onChanged: (i) => AppSettings.instance.setThemeMode(
                    [ThemeMode.system, ThemeMode.light, ThemeMode.dark][i],
                  ),
                ),
                const SizedBox(height: 28),
                Center(
                  child: TextButton.icon(
                    onPressed: () => _logout(context),
                    icon: Icon(Icons.logout_rounded, color: AppColors.lostFg),
                    label: Text(
                      store.isDemo ? 'Salir del modo demo' : 'Cerrar sesión',
                      style: TextStyle(
                        color: AppColors.lostFg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _changeAvatar(BuildContext context) async {
    final store = PawStore.instance;
    final choice = await pickPhoto(
      context,
      title: 'Foto de perfil',
      canRemove: store.hasAvatar,
      frontCamera: true,
    );
    if (choice == null || !context.mounted) return;
    final done = await runGuarded(
      context,
      () => store.setAvatar(choice.bytes).then((_) => true),
    );
    if (done == true && context.mounted) {
      showPawSnack(
        context,
        choice.bytes == null
            ? 'Foto de perfil eliminada'
            : 'Foto de perfil actualizada',
      );
    }
  }

  Future<void> _editProfile(BuildContext context) async {
    final store = PawStore.instance;
    final name = TextEditingController(text: store.userName);
    final colonia = TextEditingController(text: store.colonia);
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text('Editar perfil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PawTextField(
              controller: name,
              hint: 'Tu nombre',
              icon: Icons.person_outline,
            ),
            const SizedBox(height: 10),
            PawTextField(
              controller: colonia,
              hint: 'Tu colonia',
              icon: Icons.home_outlined,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    final newName = name.text.trim();
    final newColonia = colonia.text.trim();
    name.dispose();
    colonia.dispose();
    if (saved != true || newName.isEmpty || !context.mounted) return;
    final done = await runGuarded(
      context,
      () => store.updateProfile(newName, newColonia).then((_) => true),
    );
    if (done == true && context.mounted) {
      showPawSnack(context, 'Perfil actualizado');
    }
  }

  Future<void> _logout(BuildContext context) async {
    final store = PawStore.instance;
    final ok = await confirm(
      context,
      title: store.isDemo ? 'Salir del modo demo' : 'Cerrar sesión',
      message: store.isDemo
          ? 'Los datos de prueba se borrarán.'
          : 'Tus reportes siguen guardados en el servidor.',
      okLabel: store.isDemo ? 'Salir' : 'Cerrar sesión',
    );
    if (!ok || !context.mounted) return;
    Navigator.popUntil(context, (route) => route.isFirst);
    await AppSettings.instance.setDemoMode(false);
    await store.signOut();
  }
}

class _StatBox extends StatelessWidget {
  final String value;
  final String label;

  const _StatBox({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.surfaceBorder),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
