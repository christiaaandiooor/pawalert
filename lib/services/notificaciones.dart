// Avisos del sistema (los que salen arriba en la barra del teléfono) con
// flutter_local_notifications.
//
// Llegan mientras la app está abierta o en segundo plano y conectada al
// servidor. Con la app totalmente cerrada no llegan: para eso haría falta
// un servicio de push (Firebase Cloud Messaging), que no es gratuito de
// montar sin cuenta propia.
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../data/models.dart';

class LocalNotifications {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  // Al tocar un aviso se llama con el id del reporte o del chat.
  static void Function(String payload)? onTap;

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> init() async {
    if (!_supported || _ready) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) onTap?.call(payload);
        },
      );
      _ready = true;
    } catch (e) {
      debugPrint('No se pudieron iniciar las notificaciones: $e');
    }
  }

  // Pide permiso (Android 13+ e iOS). Se llama después de iniciar sesión.
  static Future<void> requestPermission() async {
    if (!_ready) return;
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  static Future<void> show(AppNotification n) async {
    if (!_ready) return;
    final payload = n.conversationId != null
        ? 'chat:${n.conversationId}'
        : n.petId != null
        ? 'pet:${n.petId}'
        : '';
    await _plugin.show(
      id: n.id.hashCode & 0x7fffffff,
      title: n.title,
      body: n.body,
      payload: payload,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          n.kind == NotifKind.message ? 'chat' : 'alertas',
          n.kind == NotifKind.message ? 'Mensajes' : 'Alertas de mascotas',
          channelDescription: n.kind == NotifKind.message
              ? 'Mensajes del chat'
              : 'Mascotas perdidas y avistamientos cerca de ti',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }
}
