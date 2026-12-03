// PawAlert - Pantalla 7: Notificaciones
import 'package:flutter/material.dart';

import '../data/paw_store.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import 'p10_chat.dart';
import 'p5_detalle_reporte.dart';
import 'p8_perfil.dart';

class PantallaNotificaciones extends StatelessWidget {
  const PantallaNotificaciones({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PawStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final today = store.notifications.where((n) => isToday(n.time));
        final older = store.notifications.where((n) => !isToday(n.time));
        return Scaffold(
          appBar: PawAppBar(
            title: 'Notificaciones',
            actions: [
              TextButton(
                onPressed: store.unreadCount == 0
                    ? null
                    : () {
                        runGuarded(context, store.markAllRead);
                        showPawSnack(context, 'Todo marcado como leído');
                      },
                child: const Text(
                  'Marcar leídas',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                if (!store.alertsOn)
                  _AlertsOffBanner(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PantallaPerfil()),
                    ),
                  ),
                if (store.notifications.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 60),
                    child: Center(
                      child: Text(
                        'No tienes notificaciones 🐾',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                  ),
                if (today.isNotEmpty) const SectionLabel('Hoy'),
                for (final n in today) _tile(context, n),
                if (older.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const SectionLabel('Anteriores'),
                ],
                for (final n in older) _tile(context, n),
                if (store.notifications.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Desliza una notificación para borrarla',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tile(BuildContext context, AppNotification n) {
    final store = PawStore.instance;
    return Dismissible(
      key: ValueKey(n.id),
      onDismissed: (_) {
        runGuarded(context, () => store.dismiss(n));
        showPawSnack(context, 'Notificación borrada');
      },
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: AppColors.lostBg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(Icons.delete_outline, color: AppColors.lostFg),
      ),
      child: _NotificationTile(
        notification: n,
        onTap: () {
          runGuarded(context, () => store.markRead(n));
          final chatId = n.conversationId;
          if (chatId != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PantallaChat(conversationId: chatId),
              ),
            );
            return;
          }
          final petId = n.petId;
          if (petId == null || store.petById(petId) == null) {
            showPawSnack(context, 'Ese reporte ya no está disponible');
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PantallaDetalleReporte(petId: petId),
            ),
          );
        },
      ),
    );
  }
}

class _AlertsOffBanner extends StatelessWidget {
  final VoidCallback onTap;
  const _AlertsOffBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: AppColors.lostBg,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.notifications_off_outlined, color: AppColors.lostFg),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Tienes las alertas cercanas apagadas. Toca para activarlas.',
                    style: TextStyle(fontSize: 13, color: AppColors.lostFg),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback? onTap;

  const _NotificationTile({required this.notification, this.onTap});

  @override
  Widget build(BuildContext context) {
    final n = notification;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: n.read ? AppColors.background : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.surfaceBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: n.bg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(n.icon, color: n.fg, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        n.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        n.body,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.3,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        timeAgo(n.time),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.label,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!n.read)
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(top: 4, left: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
