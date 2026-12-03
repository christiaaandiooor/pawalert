// PawAlert - Pantalla 1: Inicio
import 'package:flutter/material.dart';

import '../data/paw_store.dart';
import '../services/ubicacion.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/paw_map.dart';
import 'p2_reportar_mascota.dart';
import 'p4_vi_una_mascota.dart';
import 'p5_detalle_reporte.dart';
import 'p6_mapa.dart';
import 'p7_notificaciones.dart';
import 'p8_perfil.dart';
import 'p9_chats.dart';

// Navega a una pantalla nueva.
void _go(BuildContext context, Widget screen) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

// ---------------------------------------------------------------------------
// Pantalla de inicio
// ---------------------------------------------------------------------------
class PantallaInicio extends StatefulWidget {
  const PantallaInicio({super.key});

  @override
  State<PantallaInicio> createState() => _PantallaInicioState();
}

class _PantallaInicioState extends State<PantallaInicio> {
  @override
  void initState() {
    super.initState();
    // Ubicación para calcular distancias y avisarte de alertas cercanas.
    if (!PawStore.instance.isDemo) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _locate());
    }
  }

  Future<void> _locate() async {
    final pos = await currentPosition(mounted ? context : null);
    if (pos == null || !mounted) return;
    await runGuarded(
      context,
      () => PawStore.instance.setMyLocation(pos.latitude, pos.longitude),
    );
  }

  Future<void> _refresh() async {
    final store = PawStore.instance;
    if (store.isDemo) return;
    await _locate();
  }

  @override
  Widget build(BuildContext context) {
    // Se redibuja cada vez que cambian los datos compartidos.
    return ListenableBuilder(
      listenable: PawStore.instance,
      builder: (context, _) => Scaffold(
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Header(),
                  if (PawStore.instance.isDemo) ...[
                    const SizedBox(height: 8),
                    _DemoBanner(),
                  ],
                  const SizedBox(height: 16),
                  _MapPreview(),
                  const SizedBox(height: 22),
                  _Greeting(),
                  const SizedBox(height: 18),
                  _ActionButtons(),
                  const SizedBox(height: 26),
                  _NearbySection(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header: logo + nombre + chats + notificaciones + perfil
// ---------------------------------------------------------------------------
class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final store = PawStore.instance;
    final unread = store.unreadCount;
    final unreadChats = store.unreadMessages;
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.pets, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'PawAlert',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'serif',
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppColors.text,
              letterSpacing: -0.5,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Mensajes',
          onPressed: () => _go(context, const PantallaChats()),
          icon: Badge(
            isLabelVisible: unreadChats > 0,
            label: Text('$unreadChats'),
            backgroundColor: AppColors.lostFg,
            child: const Icon(Icons.chat_bubble_outline_rounded),
          ),
          color: AppColors.dark,
        ),
        IconButton(
          tooltip: 'Notificaciones',
          onPressed: () => _go(context, const PantallaNotificaciones()),
          icon: Badge(
            isLabelVisible: unread > 0,
            label: Text('$unread'),
            backgroundColor: AppColors.lostFg,
            child: Icon(
              store.alertsOn
                  ? Icons.notifications_none_rounded
                  : Icons.notifications_off_outlined,
            ),
          ),
          color: AppColors.dark,
        ),
        IconButton(
          tooltip: 'Mi perfil',
          onPressed: () => _go(context, const PantallaPerfil()),
          icon: store.hasAvatar
              ? const UserAvatar(radius: 14)
              : const Icon(Icons.account_circle_outlined),
          color: AppColors.dark,
        ),
      ],
    );
  }
}

class _DemoBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.foundBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'Modo demo: los datos solo están en este teléfono.',
        style: TextStyle(fontSize: 12, color: AppColors.foundFg),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Vista previa del mapa real con los reportes activos
// ---------------------------------------------------------------------------
class _MapPreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final pets = PawStore.instance.pets
        .where((p) => p.status != PetStatus.found)
        .toList();
    return GestureDetector(
      onTap: () => _go(context, const PantallaMapa()),
      child: Container(
        height: 170,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.surfaceBorder, width: 1.5),
        ),
        child: Stack(
          children: [
            // AbsorbPointer: el toque abre el mapa completo.
            AbsorbPointer(
              child: PawMap(
                pets: pets,
                zoom: 13,
                interactive: false,
                compactPins: true,
              ),
            ),
            Positioned(
              right: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.map_outlined, color: AppColors.dark, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      'Mapa de reportes cercanos',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Saludo
// ---------------------------------------------------------------------------
class _Greeting extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hola, ${PawStore.instance.userName} 👋',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: AppColors.text,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Tu red de barrio está lista para ayudar a reunir mascotas con sus familias.',
          style: TextStyle(
            fontSize: 14,
            height: 1.4,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Botones de acción principal
// ---------------------------------------------------------------------------
class _ActionButtons extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            onPressed: () => _go(context, const PantallaReportarMascota()),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 3,
              shadowColor: AppColors.primary.withValues(alpha: 0.4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
            child: const Text(
              '🚨 Perdí a mi mascota',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: OutlinedButton(
            onPressed: () => _go(context, const PantallaViUnaMascota()),
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.seenBg,
              foregroundColor: AppColors.dark,
              side: BorderSide(color: AppColors.seenBorder, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
            child: const Text(
              '👀 Vi una mascota perdida',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Sección "CERCA DE TI AHORA"
// ---------------------------------------------------------------------------
class _NearbySection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final store = PawStore.instance;
    final nearby = store.nearby;
    final radius = store.radiusKm < 1
        ? '${(store.radiusKm * 1000).round()} m'
        : '${store.radiusKm.round()} km';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'CERCA DE TI AHORA',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                  color: AppColors.primary,
                ),
              ),
            ),
            // Toca para cambiar el radio en el perfil
            GestureDetector(
              onTap: () => _go(context, const PantallaPerfil()),
              child: Text(
                'radio $radius ›',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
        if (store.myLat == null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Activa tu ubicación para filtrar por distancia.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ),
        const SizedBox(height: 12),
        if (nearby.isEmpty)
          Text(
            'No hay reportes activos en tu radio. ¡Buenas noticias! 🐾',
            style: TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
        for (final pet in nearby) ...[
          PetCard(
            pet: pet,
            onTap: () => _go(context, PantallaDetalleReporte(petId: pet.id)),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
