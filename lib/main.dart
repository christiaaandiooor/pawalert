// PawAlert - Punto de entrada de la app.
// Las pantallas están en lib/pantallas/ (p0 a p10) y comparten datos con
// PawStore (lib/data/paw_store.dart), que habla con el servidor PocketBase
// (carpeta backend/) o con el modo demo.
import 'package:flutter/material.dart';

import 'data/paw_store.dart';
import 'data/pocketbase_backend.dart';
import 'data/settings.dart';
import 'pantallas/p0_login.dart';
import 'pantallas/p10_chat.dart';
import 'pantallas/p1_inicio.dart';
import 'pantallas/p5_detalle_reporte.dart';
import 'services/notificaciones.dart';
import 'theme/app_colors.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSettings.instance.load();
  await LocalNotifications.init();
  PawStore.instance.onIncomingNotification = LocalNotifications.show;
  LocalNotifications.onTap = _openFromNotification;
  runApp(const PawAlertApp());
}

// Al tocar una notificación del sistema se abre el reporte o el chat.
void _openFromNotification(String payload) {
  final nav = navigatorKey.currentState;
  if (nav == null || !PawStore.instance.isReady) return;
  final sep = payload.indexOf(':');
  if (sep < 0) return;
  final kind = payload.substring(0, sep);
  final id = payload.substring(sep + 1);
  if (kind == 'chat') {
    nav.push(
      MaterialPageRoute(builder: (_) => PantallaChat(conversationId: id)),
    );
  } else if (kind == 'pet') {
    nav.push(
      MaterialPageRoute(builder: (_) => PantallaDetalleReporte(petId: id)),
    );
  }
}

class PawAlertApp extends StatelessWidget {
  const PawAlertApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp(
        title: 'PawAlert',
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: AppColors.theme(Brightness.light),
        darkTheme: AppColors.theme(Brightness.dark),
        themeMode: settings.themeMode,
        builder: (context, child) => _PaletteSync(child: child!),
        home: const AuthGate(),
      ),
    );
  }
}

// Mantiene AppColors en el modo (claro/oscuro) del tema actual y, cuando
// cambia, vuelve a dibujar toda la app sin perder la navegación.
class _PaletteSync extends StatefulWidget {
  final Widget child;
  const _PaletteSync({required this.child});

  @override
  State<_PaletteSync> createState() => _PaletteSyncState();
}

class _PaletteSyncState extends State<_PaletteSync> {
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (dark != AppColors.isDark) {
      AppColors.isDark = dark;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        void rebuild(Element e) {
          e.markNeedsBuild();
          e.visitChildren(rebuild);
        }

        (context as Element).visitChildren(rebuild);
      });
    }
    return widget.child;
  }
}

// Decide qué mostrar: inicio de sesión o la app.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _restoring = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (!PawStore.instance.isReady) _restore();
  }

  // Recupera la sesión guardada (o el modo demo) al abrir la app.
  Future<void> _restore() async {
    setState(() => _restoring = true);
    final settings = AppSettings.instance;
    final store = PawStore.instance;
    try {
      if (settings.demoMode) {
        await store.startDemo();
      } else {
        final backend = await PocketBaseBackend.connect(settings.serverUrl);
        if (await backend.restoreSession() != null) {
          await store.attach(backend);
        }
      }
    } on BackendException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'No se pudo conectar con el servidor';
    }
    if (mounted) setState(() => _restoring = false);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PawStore.instance,
      builder: (context, _) {
        if (PawStore.instance.isReady) return const PantallaInicio();
        if (_restoring) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.pets, size: 48, color: AppColors.primary),
                  const SizedBox(height: 16),
                  const CircularProgressIndicator(),
                ],
              ),
            ),
          );
        }
        return PantallaLogin(initialError: _error);
      },
    );
  }
}
