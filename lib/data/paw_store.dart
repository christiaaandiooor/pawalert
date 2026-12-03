// Estado compartido entre todas las pantallas de PawAlert.
// Los datos vienen de un Backend: el servidor PocketBase (compartido entre
// todos los teléfonos) o el modo demo en memoria.
import 'dart:async';

import 'package:flutter/foundation.dart';

import 'backend.dart';
import 'memory_backend.dart';
import 'models.dart';

export 'backend.dart' show BackendException;
export 'models.dart';

class PawStore extends ChangeNotifier {
  PawStore._();
  static final instance = PawStore._();

  static const radiusOptions = [0.5, 1.0, 3.0, 5.0];

  Backend? _backend;
  StreamSubscription<BackendEvent>? _sub;

  AppUser? me;
  final List<Pet> pets = [];
  final List<AppNotification> notifications = [];
  final List<Conversation> conversations = [];
  final Map<String, List<ChatMessage>> _messages = {};

  // Ubicación actual del teléfono (para distancias y el mapa).
  double? myLat;
  double? myLng;

  // Se llama con cada aviso nuevo que llega en tiempo real
  // (main.dart lo usa para mostrar la notificación del sistema).
  void Function(AppNotification n)? onIncomingNotification;

  bool get isReady => _backend != null && me != null;
  bool get isDemo => _backend?.isDemo ?? false;

  // --- Sesión ----------------------------------------------------------------

  // Conecta el backend ya autenticado y carga todos los datos.
  Future<void> attach(Backend backend) async {
    await _sub?.cancel();
    _backend = backend;
    me = backend.currentUser;
    final results = await Future.wait([
      backend.fetchPets(),
      backend.fetchNotifications(),
      backend.fetchConversations(),
    ]);
    pets
      ..clear()
      ..addAll(results[0] as List<Pet>);
    notifications
      ..clear()
      ..addAll(results[1] as List<AppNotification>);
    conversations
      ..clear()
      ..addAll(results[2] as List<Conversation>);
    _messages.clear();
    if (backend.isDemo) {
      myLat = MemoryBackend.demoLat;
      myLng = MemoryBackend.demoLng;
    }
    _sub = backend.events.listen(_onEvent);
    notifyListeners();
  }

  // Modo demo listo para usar (también lo usan las pruebas).
  Future<void> startDemo() async {
    final backend = MemoryBackend();
    await backend.signIn('demo@pawalert.app', '');
    await attach(backend);
  }

  Future<void> signOut() async {
    final backend = _backend;
    await _sub?.cancel();
    _sub = null;
    _backend = null;
    me = null;
    pets.clear();
    notifications.clear();
    conversations.clear();
    _messages.clear();
    myLat = null;
    myLng = null;
    notifyListeners();
    await backend?.signOut();
    await backend?.dispose();
  }

  Backend get _b {
    final b = _backend;
    if (b == null) throw BackendException('Inicia sesión primero');
    return b;
  }

  // --- Datos del usuario -----------------------------------------------------

  String get myId => me?.id ?? '';
  String get userName => me?.name ?? 'Vecino';
  String get colonia => me?.colonia ?? '';
  bool get alertsOn => me?.alertsOn ?? true;
  double get radiusKm {
    final r = me?.radiusKm ?? 1;
    return radiusOptions.contains(r) ? r : 1;
  }

  String? get avatarUrl => me?.avatarUrl;
  Uint8List? get avatarBytes => me?.avatarBytes;
  bool get hasAvatar => me?.hasAvatar ?? false;

  // --- Consultas -------------------------------------------------------------

  Pet? petById(String id) {
    for (final p in pets) {
      if (p.id == id) return p;
    }
    return null;
  }

  Conversation? conversationById(String id) {
    for (final c in conversations) {
      if (c.id == id) return c;
    }
    return null;
  }

  // Distancia desde mi ubicación (null si falta alguna de las dos).
  double? distanceTo(Pet pet) {
    if (myLat == null || myLng == null || !pet.hasCoords) return null;
    return distanceKm(myLat!, myLng!, pet.lat!, pet.lng!);
  }

  // Reportes activos dentro del radio, los más recientes primero.
  // Si no sabemos dónde estás (o el reporte no tiene ubicación) se muestra.
  List<Pet> get nearby => pets.where((p) {
    if (p.status == PetStatus.found) return false;
    final d = distanceTo(p);
    return d == null || d <= radiusKm;
  }).toList()..sort((a, b) => b.lastSeen.compareTo(a.lastSeen));

  List<Pet> get myPets => pets.where((p) => p.isMine).toList();

  int get unreadCount =>
      alertsOn ? notifications.where((n) => !n.read).length : 0;

  int get unreadMessages =>
      notifications.where((n) => !n.read && n.kind == NotifKind.message).length;

  int get myReportsCount => myPets.length;

  int get reunitedCount =>
      myPets.where((p) => p.status == PetStatus.found).length;

  int get sightingsMade {
    var count = 0;
    for (final p in pets) {
      if (p.isMine && p.status == PetStatus.seen) count++;
      count += p.sightings.where((s) => s.authorId == myId).length;
    }
    return count;
  }

  List<ChatMessage> messagesOf(String conversationId) =>
      _messages[conversationId] ?? const [];

  // --- Acciones --------------------------------------------------------------

  Future<Pet> report(PetDraft draft) async {
    final pet = await _b.createPet(draft);
    _upsertPet(pet);
    notifyListeners();
    return pet;
  }

  Future<Sighting> addSighting(Pet pet, String text) async {
    final s = await _b.addSighting(pet, text);
    _addSighting(s);
    notifyListeners();
    return s;
  }

  Future<void> markFound(Pet pet) async {
    _upsertPet(await _b.markFound(pet));
    notifyListeners();
  }

  Future<void> setPetPhoto(Pet pet, Uint8List? bytes) async {
    _upsertPet(await _b.setPetPhoto(pet, bytes));
    notifyListeners();
  }

  Future<void> deleteReport(Pet pet) async {
    await _b.deletePet(pet);
    pets.removeWhere((p) => p.id == pet.id);
    notifications.removeWhere((n) => n.petId == pet.id);
    notifyListeners();
  }

  Future<void> markRead(AppNotification n) async {
    if (n.read) return;
    n.read = true;
    notifyListeners();
    await _b.markNotificationRead(n.id);
  }

  Future<void> markAllRead() async {
    final unread = notifications.where((n) => !n.read).toList();
    for (final n in unread) {
      n.read = true;
    }
    notifyListeners();
    await Future.wait(unread.map((n) => _b.markNotificationRead(n.id)));
  }

  Future<void> dismiss(AppNotification n) async {
    notifications.remove(n);
    notifyListeners();
    await _b.deleteNotification(n.id);
  }

  Future<void> updateProfile(String name, String newColonia) async {
    me = await _b.updateProfile(name: name, colonia: newColonia);
    _renameMine();
    notifyListeners();
  }

  Future<void> setAvatar(Uint8List? bytes) async {
    me = await _b.setAvatar(bytes);
    notifyListeners();
  }

  Future<void> setAlerts(bool value) async {
    me = me?.copyWith(alertsOn: value);
    notifyListeners();
    me = await _b.updateProfile(alertsOn: value);
    notifyListeners();
  }

  Future<void> setRadius(double km) async {
    me = me?.copyWith(radiusKm: km);
    notifyListeners();
    me = await _b.updateProfile(radiusKm: km);
    notifyListeners();
  }

  Future<void> setMyLocation(double lat, double lng) async {
    myLat = lat;
    myLng = lng;
    notifyListeners();
    await _b.updateMyLocation(lat, lng);
  }

  // --- Chat ------------------------------------------------------------------

  Future<Conversation> openChat(Pet pet) async {
    final c = await _b.openConversation(pet);
    _upsertConversation(c);
    notifyListeners();
    return c;
  }

  Future<void> loadMessages(String conversationId) async {
    _messages[conversationId] = await _b.fetchMessages(conversationId);
    notifyListeners();
  }

  Future<void> sendMessage(String conversationId, String text) async {
    final m = await _b.sendMessage(conversationId, text);
    _addMessage(m);
    final c = conversationById(conversationId);
    if (c != null) {
      _upsertConversation(c.copyWith(lastText: text, updated: m.time));
    }
    notifyListeners();
  }

  // Al abrir un chat, sus avisos de mensaje cuentan como leídos.
  Future<void> markChatRead(String conversationId) async {
    final unread = notifications
        .where((n) => !n.read && n.conversationId == conversationId)
        .toList();
    if (unread.isEmpty) return;
    for (final n in unread) {
      n.read = true;
    }
    notifyListeners();
    await Future.wait(unread.map((n) => _b.markNotificationRead(n.id)));
  }

  // --- Tiempo real -----------------------------------------------------------

  void _onEvent(BackendEvent e) {
    switch (e) {
      case PetUpserted(:final pet):
        _upsertPet(pet);
      case PetRemoved(:final id):
        pets.removeWhere((p) => p.id == id);
      case SightingAdded(:final sighting):
        _addSighting(sighting);
      case NotificationUpserted(:final notification):
        final isNew = !notifications.any((n) => n.id == notification.id);
        _upsertNotification(notification);
        if (isNew && !notification.read && alertsOn) {
          onIncomingNotification?.call(notification);
        }
      case NotificationRemoved(:final id):
        notifications.removeWhere((n) => n.id == id);
      case ConversationUpserted(:final conversation):
        _upsertConversation(conversation);
      case MessageAdded(:final message):
        _addMessage(message);
    }
    notifyListeners();
  }

  void _upsertPet(Pet pet) {
    final i = pets.indexWhere((p) => p.id == pet.id);
    if (i < 0) {
      pets.insert(0, pet);
      return;
    }
    // Los eventos del servidor no traen los avistamientos: se conservan.
    pets[i] = pet.sightings.isEmpty && pets[i].sightings.isNotEmpty
        ? pet.copyWith(sightings: pets[i].sightings)
        : pet;
  }

  void _addSighting(Sighting s) {
    final pet = petById(s.petId);
    if (pet == null || pet.sightings.any((x) => x.id == s.id)) return;
    pet.sightings.insert(0, s);
    if (s.time.isAfter(pet.lastSeen)) pet.lastSeen = s.time;
  }

  void _upsertNotification(AppNotification n) {
    final i = notifications.indexWhere((x) => x.id == n.id);
    if (i < 0) {
      notifications.insert(0, n);
    } else {
      notifications[i] = n;
    }
  }

  void _upsertConversation(Conversation c) {
    conversations.removeWhere((x) => x.id == c.id);
    conversations.insert(0, c);
    conversations.sort((a, b) => b.updated.compareTo(a.updated));
  }

  void _addMessage(ChatMessage m) {
    final list = _messages.putIfAbsent(m.conversationId, () => []);
    if (list.any((x) => x.id == m.id)) return;
    list.add(m);
  }

  // En modo demo los reportes propios muestran el nombre nuevo.
  void _renameMine() {
    if (!isDemo) return;
    for (var i = 0; i < pets.length; i++) {
      final p = pets[i];
      if (!p.isMine) continue;
      pets[i] = Pet(
        id: p.id,
        name: p.name,
        description: p.description,
        details: p.details,
        species: p.species,
        place: p.place,
        phone: p.phone,
        ownerId: p.ownerId,
        owner: userName,
        isMine: true,
        status: p.status,
        lastSeen: p.lastSeen,
        lat: p.lat,
        lng: p.lng,
        photoUrl: p.photoUrl,
        photoBytes: p.photoBytes,
        sightings: p.sightings,
      );
    }
  }
}
