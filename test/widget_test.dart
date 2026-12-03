import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pawalert/data/backend.dart';
import 'package:pawalert/data/memory_backend.dart';
import 'package:pawalert/data/paw_store.dart';
import 'package:pawalert/data/settings.dart';
import 'package:pawalert/main.dart';
import 'package:pawalert/pantallas/p0_login.dart';
import 'package:pawalert/pantallas/p10_chat.dart';
import 'package:pawalert/pantallas/p2_reportar_mascota.dart';
import 'package:pawalert/pantallas/p3_mascota_encontrada.dart';
import 'package:pawalert/pantallas/p4_vi_una_mascota.dart';
import 'package:pawalert/pantallas/p5_detalle_reporte.dart';
import 'package:pawalert/pantallas/p6_mapa.dart';
import 'package:pawalert/pantallas/p7_notificaciones.dart';
import 'package:pawalert/pantallas/p8_perfil.dart';
import 'package:pawalert/pantallas/p9_chats.dart';
import 'package:pawalert/services/mapas.dart';
import 'package:pawalert/theme/app_colors.dart';
import 'package:pawalert/widgets/paw_map.dart';

// Pantalla de celular (390 x 844).
void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

// PNG de 1x1 píxel para simular una foto.
final pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

PetDraft _draft({
  String name = 'Toby',
  String description = 'beagle',
  String place = 'Condesa',
  double? lat,
  double? lng,
  Uint8List? photo,
}) => PetDraft(
  name: name,
  description: description,
  details: description,
  species: 'perro',
  place: place,
  phone: '',
  status: PetStatus.lost,
  lastSeen: DateTime.now(),
  lat: lat,
  lng: lng,
  photo: photo,
);

void main() {
  late MemoryBackend backend;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PawMap.showTiles = false; // sin internet en las pruebas
    AppSettings.instance.themeMode = ThemeMode.light;
    AppColors.isDark = false;
    await PawStore.instance.signOut();
    backend = MemoryBackend();
    await backend.signIn('demo@pawalert.app', '');
    await PawStore.instance.attach(backend);
  });

  testWidgets('La pantalla de inicio muestra los elementos principales', (
    WidgetTester tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(const PawAlertApp());
    await tester.pump();

    expect(find.text('PawAlert'), findsOneWidget);
    expect(find.text('Hola, Vecino 👋'), findsOneWidget);
    expect(find.text('Mapa de reportes cercanos'), findsOneWidget);
    expect(find.text('🚨 Perdí a mi mascota'), findsOneWidget);
    expect(find.text('👀 Vi una mascota perdida'), findsOneWidget);
    expect(find.text('CERCA DE TI AHORA'), findsOneWidget);
    expect(find.text('Firulais · Mestizo café'), findsOneWidget);
    // Luna está a ~2.4 km, fuera del radio de 1 km.
    expect(find.text('Luna · Gata siamesa'), findsNothing);
  });

  testWidgets('Sin sesión se muestra la pantalla de entrar', (tester) async {
    _phone(tester);
    // La sesión se abrió en setUp (fuera del reloj falso de la prueba).
    await tester.runAsync(() => PawStore.instance.signOut());
    await tester.pumpWidget(const PawAlertApp());
    await tester.pumpAndSettle();
    expect(find.text('Probar sin servidor (modo demo)'), findsOneWidget);

    // Valida el correo antes de llamar al servidor.
    await tester.enterText(find.byType(TextField).at(0), 'no-es-correo');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Entrar'));
    await tester.pump();
    expect(find.text('Escribe un correo válido'), findsOneWidget);

    // El modo demo entra sin servidor.
    await tester.tap(find.text('Probar sin servidor (modo demo)'));
    await tester.pumpAndSettle();
    expect(find.text('Hola, Vecino 👋'), findsOneWidget);
  });

  testWidgets('Crear cuenta pide nombre', (tester) async {
    _phone(tester);
    await tester.pumpWidget(const MaterialApp(home: PantallaLogin()));
    await tester.tap(find.text('Crear cuenta').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(2), 'ana@correo.com');
    await tester.enterText(find.byType(TextField).at(3), '12345678');
    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Crear cuenta'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Crear cuenta'));
    await tester.pump();
    expect(find.text('Escribe tu nombre'), findsOneWidget);
  });

  // Cada pantalla debe dibujarse sin errores en tamaño de celular.
  final screens = <String, Widget Function()>{
    'Reportar mascota perdida': () => const PantallaReportarMascota(),
    'Vi una mascota': () => const PantallaViUnaMascota(),
    'Detalle del reporte': () => const PantallaDetalleReporte(petId: '1'),
    'Mapa de reportes': () => const PantallaMapa(),
    'Notificaciones': () => const PantallaNotificaciones(),
    'Mi perfil': () => const PantallaPerfil(),
    'Mensajes': () => const PantallaChats(),
  };
  screens.forEach((title, screen) {
    testWidgets('Pantalla "$title" se muestra', (WidgetTester tester) async {
      _phone(tester);
      await tester.pumpWidget(MaterialApp(home: screen()));
      await tester.pump();
      expect(find.text(title), findsOneWidget);
    });
  });

  testWidgets('Pantalla "Mascota encontrada" se muestra', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      const MaterialApp(home: PantallaMascotaEncontrada(petId: '4')),
    );
    expect(find.text('¡Rocky fue encontrado!'), findsOneWidget);
  });

  testWidgets('Las pantallas se dibujan en modo oscuro', (tester) async {
    _phone(tester);
    AppSettings.instance.themeMode = ThemeMode.dark;
    await tester.pumpWidget(const PawAlertApp());
    await tester.pumpAndSettle();
    expect(AppColors.isDark, isTrue);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    final bg =
        scaffold.backgroundColor ??
        Theme.of(tester.element(find.byType(Scaffold).first))
            .scaffoldBackgroundColor;
    expect(bg.computeLuminance(), lessThan(0.1));

    // Cambiar a claro desde el perfil.
    await tester.tap(find.byTooltip('Mi perfil'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('☀️ Claro'));
    await tester.tap(find.text('☀️ Claro'));
    await tester.pumpAndSettle();
    expect(AppColors.isDark, isFalse);
    expect(AppSettings.instance.themeMode, ThemeMode.light);
  });

  testWidgets('Publicar una alerta la muestra en Inicio y en notificaciones', (
    WidgetTester tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(const PawAlertApp());
    await tester.pump();

    await tester.tap(find.text('🚨 Perdí a mi mascota'));
    await tester.pumpAndSettle();

    // Sin datos no deja publicar.
    await tester.ensureVisible(find.text('Publicar alerta'));
    await tester.tap(find.text('Publicar alerta'));
    await tester.pump();
    expect(find.text('Escribe al menos el nombre'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Toby, beagle');
    await tester.enterText(find.byType(TextField).at(1), 'Parque México');
    await tester.ensureVisible(find.text('Publicar alerta'));
    await tester.tap(find.text('Publicar alerta'));
    await tester.pumpAndSettle();

    // Abre el detalle del reporte recién creado.
    expect(find.text('Toby'), findsOneWidget);
    expect(find.text('Marcar como encontrado'), findsOneWidget);

    // De regreso en Inicio aparece en la lista.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Toby · beagle'), findsOneWidget);

    // Y hay una notificación nueva.
    await tester.tap(find.byTooltip('Notificaciones'));
    await tester.pumpAndSettle();
    expect(find.text('Tu alerta de Toby está activa'), findsOneWidget);
  });

  testWidgets('Marcar como encontrado actualiza el reporte', (
    WidgetTester tester,
  ) async {
    _phone(tester);
    final pet = await PawStore.instance.report(_draft());
    await tester.pumpWidget(
      MaterialApp(home: PantallaDetalleReporte(petId: pet.id)),
    );

    await tester.ensureVisible(find.text('Marcar como encontrado'));
    await tester.tap(find.text('Marcar como encontrado'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sí, ya está en casa'));
    await tester.pumpAndSettle();

    // Abre la pantalla de resultado.
    expect(PawStore.instance.petById(pet.id)!.status, PetStatus.found);
    expect(find.text('¡Toby fue encontrado!'), findsOneWidget);
    expect(find.text('Reunido 🎉'), findsOneWidget);

    await tester.tap(find.text('Agradecer a la red'));
    await tester.pump();
    expect(find.text('¡Gracias enviadas!'), findsOneWidget);
  });

  testWidgets('Marcar leídas quita el contador de la campana', (
    WidgetTester tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(const PawAlertApp());
    await tester.pump();
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.byTooltip('Notificaciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marcar leídas'));
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(PawStore.instance.unreadCount, 0);
    expect(find.text('2'), findsNothing);
  });

  testWidgets('Cambiar el radio en el perfil cambia la lista de Inicio', (
    WidgetTester tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(const PawAlertApp());
    await tester.pump();
    expect(find.text('Luna · Gata siamesa'), findsNothing);

    await tester.tap(find.byTooltip('Mi perfil'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('3 km'));
    await tester.tap(find.text('3 km'));
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Luna · Gata siamesa'), findsOneWidget);
  });

  test('La distancia se calcula con coordenadas reales', () {
    final store = PawStore.instance;
    final firulais = store.petById('1')!;
    final luna = store.petById('3')!;
    expect(store.distanceTo(firulais)!, closeTo(0.36, 0.1));
    expect(store.distanceTo(luna)!, greaterThan(2));
    expect(store.distanceTo(luna)!, lessThan(3));
  });

  test('Cómo llegar usa coordenadas GPS cuando existen', () {
    final firulais = PawStore.instance.petById('1')!;
    final google = googleMapsUrl(firulais);
    expect(google.host, 'www.google.com');
    expect(google.queryParameters['destination'], '19.4187,-99.1631');
    expect(google.queryParameters['travelmode'], 'walking');

    final apple = appleMapsUrl(firulais);
    expect(apple.host, 'maps.apple.com');
    expect(apple.queryParameters['daddr'], '19.4187,-99.1631');
  });

  test('Sin GPS, Cómo llegar busca por la dirección escrita', () async {
    final pet = await PawStore.instance.report(
      _draft(place: 'Parque México, Condesa'),
    );
    expect(pet.hasCoords, isFalse);
    expect(
      googleMapsUrl(pet).queryParameters['destination'],
      'Parque México, Condesa',
    );
  });

  testWidgets('Detalle muestra Cómo llegar y Apple Maps solo en iOS', (
    tester,
  ) async {
    _phone(tester);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await tester.pumpWidget(
      const MaterialApp(home: PantallaDetalleReporte(petId: '1')),
    );
    await tester.ensureVisible(find.text('Cómo llegar'));
    await tester.tap(find.text('Cómo llegar'));
    await tester.pumpAndSettle();
    expect(find.text('Abrir en Google Maps'), findsOneWidget);
    expect(find.text('Abrir en Apple Maps'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('En Android solo se ofrece Google Maps', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      const MaterialApp(home: PantallaDetalleReporte(petId: '1')),
    );
    await tester.ensureVisible(find.text('Cómo llegar'));
    await tester.tap(find.text('Cómo llegar'));
    await tester.pumpAndSettle();
    expect(find.text('Abrir en Google Maps'), findsOneWidget);
    expect(find.text('Abrir en Apple Maps'), findsNothing);
  });

  testWidgets('La foto de la mascota se ve en el detalle', (tester) async {
    _phone(tester);
    final pet = await PawStore.instance.report(_draft(photo: pixel));
    await tester.pumpWidget(
      MaterialApp(home: PantallaDetalleReporte(petId: pet.id)),
    );
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Cambiar'), findsOneWidget);
  });

  testWidgets('La foto de perfil aparece en Perfil y en Inicio', (
    tester,
  ) async {
    _phone(tester);
    await PawStore.instance.setAvatar(pixel);
    await tester.pumpWidget(const PawAlertApp());
    await tester.pump();
    expect(find.byIcon(Icons.account_circle_outlined), findsNothing);

    await tester.tap(find.byTooltip('Mi perfil'));
    await tester.pumpAndSettle();
    final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar).first);
    expect(avatar.backgroundImage, isA<MemoryImage>());
  });

  testWidgets('El formulario ofrece escribir dirección, GPS y mapa', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(const MaterialApp(home: PantallaReportarMascota()));
    expect(find.text('Usar mi ubicación actual'), findsOneWidget);
    expect(find.byTooltip('Buscar en el mapa'), findsOneWidget);
    expect(find.text('toca el mapa para marcar el punto'), findsOneWidget);
    expect(find.text('cámara o galería'), findsOneWidget);
  });

  testWidgets('Chat: contactar al dueño y enviar un mensaje', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      const MaterialApp(home: PantallaDetalleReporte(petId: '1')),
    );
    await tester.ensureVisible(find.text('Contactar al dueño'));
    await tester.tap(find.text('Contactar al dueño'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enviar mensaje por el chat'));
    await tester.pumpAndSettle();

    // Abre el chat con el mensaje sugerido.
    expect(find.text('Carlos P. · Firulais'), findsOneWidget);
    expect(find.text('Hola, creo que vi a Firulais.'), findsOneWidget);
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pumpAndSettle();

    final chat = PawStore.instance.conversations.single;
    expect(
      PawStore.instance.messagesOf(chat.id).single.text,
      'Hola, creo que vi a Firulais.',
    );
    // El campo se vacía y el mensaje queda en pantalla.
    expect(find.text('Hola, creo que vi a Firulais.'), findsOneWidget);

    // Aparece en la lista de chats.
    await tester.pumpWidget(const MaterialApp(home: PantallaChats()));
    expect(find.text('Carlos P. · Firulais'), findsOneWidget);
  });

  testWidgets('Un mensaje que llega de otro teléfono aparece en el chat', (
    tester,
  ) async {
    _phone(tester);
    final store = PawStore.instance;
    final chat = await store.openChat(store.petById('1')!);
    await tester.pumpWidget(
      MaterialApp(home: PantallaChat(conversationId: chat.id)),
    );
    await tester.pumpAndSettle();

    backend.simulateRemote(
      MessageAdded(
        ChatMessage(
          id: 'remoto1',
          conversationId: chat.id,
          authorId: 'carlos',
          text: '¡Gracias! ¿Por dónde?',
          time: DateTime.now(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('¡Gracias! ¿Por dónde?'), findsOneWidget);
  });

  test('Alerta de otro vecino: se agrega y dispara la notificación', () async {
    final store = PawStore.instance;
    final shown = <AppNotification>[];
    store.onIncomingNotification = shown.add;
    addTearDown(() => store.onIncomingNotification = null);

    backend.simulateRemote(
      PetUpserted(
        Pet(
          id: 'remoto',
          name: 'Canela',
          description: 'Chihuahua',
          details: '',
          species: 'perro',
          place: 'Parque España',
          phone: '',
          ownerId: 'otro',
          owner: 'Marta',
          isMine: false,
          status: PetStatus.lost,
          lastSeen: DateTime.now(),
          lat: 19.4170,
          lng: -99.1640,
        ),
      ),
    );
    backend.simulateRemote(
      NotificationUpserted(
        AppNotification(
          id: 'aviso',
          kind: NotifKind.lost,
          title: 'Nueva alerta cerca de ti',
          body: 'Canela se perdió en Parque España',
          time: DateTime.now(),
          petId: 'remoto',
        ),
      ),
    );
    await Future<void>.delayed(Duration.zero);

    expect(store.petById('remoto')?.name, 'Canela');
    expect(store.nearby.map((p) => p.name), contains('Canela'));
    expect(shown.single.title, 'Nueva alerta cerca de ti');
    expect(store.unreadCount, 3);
  });
}
