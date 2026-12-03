// PawAlert - Pantalla 3: Mascota encontrada (Resultado)
import 'package:flutter/material.dart';

import '../data/paw_store.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';

class PantallaMascotaEncontrada extends StatefulWidget {
  final String petId;

  const PantallaMascotaEncontrada({super.key, required this.petId});

  @override
  State<PantallaMascotaEncontrada> createState() =>
      _PantallaMascotaEncontradaState();
}

class _PantallaMascotaEncontradaState extends State<PantallaMascotaEncontrada> {
  bool _thanked = false;

  @override
  Widget build(BuildContext context) {
    final pet = PawStore.instance.petById(widget.petId);
    return Scaffold(
      body: SafeArea(
        child: pet == null
            ? const Center(child: Text('Este reporte ya no existe'))
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 48, 20, 24),
                child: Column(
                  children: [
                    // Círculo con la mascota
                    Container(
                      width: 96,
                      height: 96,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: AppColors.seenBg,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: pet.hasPhoto
                          ? PetPhoto(pet: pet)
                          : const Text('🐶', style: TextStyle(fontSize: 44)),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      '¡${pet.name} fue encontrado!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'serif',
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      pet.sightings.isEmpty
                          ? 'Gracias a tu red de vecinos por estar al pendiente.'
                          : '${pet.sightings.length} vecinos reportaron '
                                'avistamientos hasta reunirlo con su familia.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 24),
                    PetCard(pet: pet, detail: 'Reunido en ${pet.place}'),
                    const SizedBox(height: 22),
                    PrimaryButton(
                      label: _thanked
                          ? '¡Gracias enviadas!'
                          : 'Agradecer a la red',
                      icon: _thanked
                          ? Icons.check_rounded
                          : Icons.volunteer_activism_outlined,
                      onPressed: () {
                        if (_thanked) return;
                        setState(() => _thanked = true);
                        showPawSnack(
                          context,
                          'Enviamos tu agradecimiento a los vecinos 💛',
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: OutlinedButton(
                        onPressed: () => Navigator.popUntil(
                          context,
                          (route) => route.isFirst,
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.text,
                          side: BorderSide(
                            color: AppColors.surfaceBorder,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: const Text(
                          'Volver al inicio',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
