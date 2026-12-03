// Modo demo: todo vive en la memoria del teléfono, sin servidor.
// Sirve para probar la app sin conexión y para las pruebas automáticas.
// Imita las notificaciones que en modo real genera el servidor.
import 'dart:async';

import 'package:flutter/foundation.dart';

import 'backend.dart';
import 'models.dart';

class MemoryBackend implements Backend {
  MemoryBackend() {
    _seed();
  }

  final _events = StreamController<BackendEvent>.broadcast();
  final List<Pet> _pets = [];
  final List<AppNotification> _notifications = [];
  final List<Conversation> _conversations = [];
  final List<ChatMessage> _messages = [];
  int _nextId = 100;
  AppUser? _user;

  String _id() => '${_nextId++}';

  // Dónde "está" el usuario en el modo demo: Col. Roma Norte, CDMX.
  static const demoLat = 19.4196;
  static const demoLng = -99.1597;

  @override
  bool get isDemo => true;

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<BackendEvent> get events => _events.stream;

  void _emit(BackendEvent e) {
    if (!_events.isClosed) _events.add(e);
  }

  // Para las pruebas: simula algo que llega desde otro teléfono.
  @visibleForTesting
  void simulateRemote(BackendEvent e) => _emit(e);

  // --- Cuenta ----------------------------------------------------------------

  @override
  Future<AppUser> signIn(String email, String password) async =>
      _user = AppUser(
        id: 'me',
        email: email,
        name: 'Vecino',
        colonia: 'Col. Roma Norte, CDMX',
      );

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
    required String name,
    required String colonia,
  }) async =>
      _user = AppUser(id: 'me', email: email, name: name, colonia: colonia);

  @override
  Future<void> signOut() async => _user = null;

  @override
  Future<AppUser> updateProfile({
    String? name,
    String? colonia,
    bool? alertsOn,
    double? radiusKm,
  }) async => _user = _user!.copyWith(
    name: name,
    colonia: colonia,
    alertsOn: alertsOn,
    radiusKm: radiusKm,
  );

  @override
  Future<AppUser> setAvatar(Uint8List? bytes) async =>
      _user = _user!.copyWith(avatarBytes: bytes, clearAvatar: bytes == null);

  @override
  Future<void> updateMyLocation(double lat, double lng) async {}

  // --- Datos -----------------------------------------------------------------

  @override
  Future<List<Pet>> fetchPets() async => List.of(_pets);

  @override
  Future<List<AppNotification>> fetchNotifications() async =>
      List.of(_notifications);

  @override
  Future<List<Conversation>> fetchConversations() async =>
      List.of(_conversations);

  @override
  Future<List<ChatMessage>> fetchMessages(String conversationId) async =>
      _messages.where((m) => m.conversationId == conversationId).toList();

  // --- Acciones --------------------------------------------------------------

  @override
  Future<Pet> createPet(PetDraft d) async {
    final pet = Pet(
      id: _id(),
      name: d.name,
      description: d.description,
      details: d.details,
      species: d.species,
      place: d.place,
      phone: d.phone,
      ownerId: _user!.id,
      owner: _user!.name,
      isMine: true,
      status: d.status,
      lastSeen: d.lastSeen,
      lat: d.lat,
      lng: d.lng,
      photoBytes: d.photo,
    );
    _pets.insert(0, pet);
    if (d.status == PetStatus.lost) {
      _notify(
        NotifKind.lost,
        'Tu alerta de ${pet.name} está activa',
        'Avisamos a los vecinos a ${_radiusText()} a la redonda.',
        petId: pet.id,
      );
    } else {
      _notify(
        NotifKind.seen,
        'Avistamiento publicado',
        'Lo compararemos con las mascotas perdidas cerca de ${pet.place}.',
        petId: pet.id,
      );
    }
    return pet;
  }

  @override
  Future<Pet> markFound(Pet pet) async {
    final updated = _replace(pet.copyWith(status: PetStatus.found));
    _notify(
      NotifKind.found,
      '¡${pet.name} volvió a casa! 🎉',
      'Gracias a los vecinos que ayudaron.',
      petId: pet.id,
    );
    return updated;
  }

  @override
  Future<Pet> setPetPhoto(Pet pet, Uint8List? bytes) async =>
      _replace(pet.copyWith(photoBytes: bytes, clearPhoto: bytes == null));

  @override
  Future<void> deletePet(Pet pet) async {
    _pets.removeWhere((p) => p.id == pet.id);
    final gone = _notifications.where((n) => n.petId == pet.id).toList();
    for (final n in gone) {
      _notifications.remove(n);
      _emit(NotificationRemoved(n.id));
    }
  }

  @override
  Future<Sighting> addSighting(Pet pet, String text) async {
    final s = Sighting(
      id: _id(),
      petId: pet.id,
      authorId: _user!.id,
      who: _user!.name,
      text: text,
      time: DateTime.now(),
    );
    final current = _pets.firstWhere((p) => p.id == pet.id);
    current.sightings.insert(0, s);
    current.lastSeen = s.time;
    _notify(
      NotifKind.seen,
      pet.isMine
          ? 'Nuevo avistamiento de ${pet.name}'
          : 'Avisamos a ${pet.owner}',
      text,
      petId: pet.id,
    );
    return s;
  }

  @override
  Future<void> markNotificationRead(String id) async {
    for (final n in _notifications) {
      if (n.id == id) n.read = true;
    }
  }

  @override
  Future<void> deleteNotification(String id) async =>
      _notifications.removeWhere((n) => n.id == id);

  @override
  Future<Conversation> openConversation(Pet pet) async {
    for (final c in _conversations) {
      if (c.petId == pet.id && c.guestId == _user!.id) return c;
    }
    final c = Conversation(
      id: _id(),
      petId: pet.id,
      petName: pet.name,
      ownerId: pet.ownerId,
      ownerName: pet.owner,
      guestId: _user!.id,
      guestName: _user!.name,
      lastText: '',
      updated: DateTime.now(),
    );
    _conversations.insert(0, c);
    return c;
  }

  @override
  Future<ChatMessage> sendMessage(String conversationId, String text) async {
    final m = ChatMessage(
      id: _id(),
      conversationId: conversationId,
      authorId: _user!.id,
      text: text,
      time: DateTime.now(),
    );
    _messages.add(m);
    final i = _conversations.indexWhere((c) => c.id == conversationId);
    if (i >= 0) {
      _conversations[i] = _conversations[i].copyWith(
        lastText: text,
        updated: m.time,
      );
      _emit(ConversationUpserted(_conversations[i]));
    }
    return m;
  }

  @override
  Future<void> dispose() async {
    // No se espera el cierre: nadie escucha ya y así no se bloquea.
    unawaited(_events.close());
  }

  // --- Ayudantes -------------------------------------------------------------

  Pet _replace(Pet pet) {
    final i = _pets.indexWhere((p) => p.id == pet.id);
    if (i >= 0) _pets[i] = pet;
    return pet;
  }

  void _notify(NotifKind kind, String title, String body, {String? petId}) {
    final n = AppNotification(
      id: _id(),
      kind: kind,
      title: title,
      body: body,
      time: DateTime.now(),
      petId: petId,
    );
    _notifications.insert(0, n);
    _emit(NotificationUpserted(n));
  }

  String _radiusText() {
    final km = _user?.radiusKm ?? 1;
    return km < 1 ? '${(km * 1000).round()} m' : '${km.round()} km';
  }

  // Datos de ejemplo.
  void _seed() {
    final now = DateTime.now();
    _pets.addAll([
      Pet(
        id: '1',
        name: 'Firulais',
        description: 'Mestizo café',
        details: 'Collar rojo, orejas caídas, mancha blanca en el pecho',
        species: 'perro',
        place: 'Av. Insurgentes esq. Roma',
        phone: '55 1234 5678',
        ownerId: 'carlos',
        owner: 'Carlos P.',
        isMine: false,
        lat: 19.4187,
        lng: -99.1631,
        status: PetStatus.lost,
        lastSeen: now.subtract(const Duration(minutes: 20)),
        sightings: [
          Sighting(
            id: 's1',
            petId: '1',
            who: 'Ana M.',
            text: 'Lo vi corriendo hacia el Parque España',
            time: now.subtract(const Duration(minutes: 15)),
          ),
          Sighting(
            id: 's2',
            petId: '1',
            who: 'Luis R.',
            text: 'Estaba cerca del Oxxo de Medellín',
            time: now.subtract(const Duration(minutes: 40)),
          ),
        ],
      ),
      Pet(
        id: '2',
        name: 'Michi',
        description: 'Gato gris',
        details: 'Ojos verdes, cola corta, muy asustadizo',
        species: 'gato',
        place: 'Col. Del Valle',
        phone: '55 8765 4321',
        ownerId: 'sofia',
        owner: 'Sofía L.',
        isMine: false,
        lat: 19.3871,
        lng: -99.1683,
        status: PetStatus.seen,
        lastSeen: now.subtract(const Duration(hours: 1)),
      ),
      Pet(
        id: '3',
        name: 'Luna',
        description: 'Gata siamesa',
        details: 'Collar morado con cascabel',
        species: 'gato',
        place: 'Col. Narvarte',
        phone: '55 2468 1357',
        ownerId: 'diego',
        owner: 'Diego S.',
        isMine: false,
        lat: 19.3985,
        lng: -99.1521,
        status: PetStatus.lost,
        lastSeen: now.subtract(const Duration(hours: 3)),
      ),
      Pet(
        id: '4',
        name: 'Rocky',
        description: 'Labrador negro',
        details: 'Placa con su nombre',
        species: 'perro',
        place: 'Col. Roma Norte',
        phone: '55 1357 2468',
        ownerId: 'me',
        owner: 'Vecino',
        isMine: true,
        lat: 19.4196,
        lng: -99.1597,
        status: PetStatus.found,
        lastSeen: now.subtract(const Duration(days: 11)),
      ),
    ]);
    _notifications.addAll([
      AppNotification(
        id: 'n1',
        kind: NotifKind.seen,
        title: 'Alguien vio a Firulais',
        body: 'Ana M. lo vio cerca del Parque España.',
        time: now.subtract(const Duration(minutes: 15)),
        petId: '1',
      ),
      AppNotification(
        id: 'n2',
        kind: NotifKind.lost,
        title: 'Nueva alerta cerca de ti',
        body: 'Luna, gata siamesa, se perdió en Col. Narvarte.',
        time: now.subtract(const Duration(hours: 3)),
        petId: '3',
      ),
      AppNotification(
        id: 'n3',
        kind: NotifKind.found,
        title: '¡Rocky volvió a casa! 🎉',
        body: 'Gracias a 12 vecinos que compartieron la alerta.',
        time: now.subtract(const Duration(days: 3)),
        petId: '4',
        read: true,
      ),
    ]);
  }
}
