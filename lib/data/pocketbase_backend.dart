// Servidor real: PocketBase (carpeta backend/ del proyecto).
// Todos los teléfonos conectados al mismo servidor ven los mismos reportes,
// chats y avisos, en tiempo real.
import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:pocketbase/pocketbase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backend.dart';
import 'models.dart';

class PocketBaseBackend implements Backend {
  PocketBaseBackend._(this.pb);

  final PocketBase pb;
  final _events = StreamController<BackendEvent>.broadcast();
  final List<UnsubscribeFunc> _unsubscribers = [];
  AppUser? _user;
  String? _locationId;

  static const _authKey = 'pb_auth';

  // Crea el cliente y recupera la sesión guardada (si había).
  static Future<PocketBaseBackend> connect(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final authStore = AsyncAuthStore(
      save: (data) => prefs.setString(_authKey, data),
      initial: prefs.getString(_authKey),
      clear: () => prefs.remove(_authKey),
    );
    return PocketBaseBackend._(PocketBase(url, authStore: authStore));
  }

  // Si había sesión guardada, la valida con el servidor.
  Future<AppUser?> restoreSession() async {
    if (!pb.authStore.isValid) return null;
    try {
      final auth = await pb.collection('users').authRefresh();
      return await _startSession(auth.record);
    } on ClientException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403 || e.statusCode == 404) {
        pb.authStore.clear();
        return null;
      }
      throw _friendly(e);
    }
  }

  @override
  bool get isDemo => false;

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<BackendEvent> get events => _events.stream;

  String get _me => _user!.id;

  // --- Cuenta ----------------------------------------------------------------

  @override
  Future<AppUser> signIn(String email, String password) async {
    try {
      final auth = await pb
          .collection('users')
          .authWithPassword(email.trim(), password);
      return await _startSession(auth.record);
    } on ClientException catch (e) {
      if (e.statusCode == 400) {
        throw BackendException('Correo o contraseña incorrectos');
      }
      throw _friendly(e);
    }
  }

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
    required String name,
    required String colonia,
  }) async {
    try {
      await pb
          .collection('users')
          .create(
            body: {
              'email': email.trim(),
              'password': password,
              'passwordConfirm': password,
              'name': name,
              'colonia': colonia,
              'alertsOn': true,
              'radiusKm': 1,
              'emailVisibility': false,
            },
          );
    } on ClientException catch (e) {
      final data = e.response['data'];
      if (data is Map) {
        final emailCode = (data['email'] as Map?)?['code'];
        if (emailCode == 'validation_not_unique') {
          throw BackendException('Ese correo ya está registrado');
        }
        if (data.containsKey('email')) {
          throw BackendException('Escribe un correo válido');
        }
        if (data.containsKey('password')) {
          throw BackendException(
            'La contraseña debe tener al menos 8 caracteres',
          );
        }
      }
      throw _friendly(e);
    }
    return signIn(email, password);
  }

  @override
  Future<void> signOut() async {
    await _unsubscribeAll();
    pb.authStore.clear();
    _user = null;
    _locationId = null;
  }

  @override
  Future<AppUser> updateProfile({
    String? name,
    String? colonia,
    bool? alertsOn,
    double? radiusKm,
  }) => _guard(() async {
    final r = await pb
        .collection('users')
        .update(
          _me,
          body: {
            'name': ?name,
            'colonia': ?colonia,
            'alertsOn': ?alertsOn,
            'radiusKm': ?radiusKm,
          },
        );
    return _user = _parseUser(r);
  });

  @override
  Future<AppUser> setAvatar(Uint8List? bytes) => _guard(() async {
    final r = bytes == null
        ? await pb.collection('users').update(_me, body: {'avatar': null})
        : await pb
              .collection('users')
              .update(
                _me,
                files: [
                  http.MultipartFile.fromBytes(
                    'avatar',
                    bytes,
                    filename: 'avatar.jpg',
                  ),
                ],
              );
    return _user = _parseUser(r);
  });

  @override
  Future<void> updateMyLocation(double lat, double lng) => _guard(() async {
    final body = {'user': _me, 'lat': lat, 'lng': lng};
    if (_locationId == null) {
      try {
        final r = await pb
            .collection('locations')
            .getFirstListItem(pb.filter('user = {:me}', {'me': _me}));
        _locationId = r.id;
      } on ClientException catch (e) {
        if (e.statusCode != 404) rethrow;
      }
    }
    if (_locationId == null) {
      _locationId = (await pb.collection('locations').create(body: body)).id;
    } else {
      await pb.collection('locations').update(_locationId!, body: body);
    }
  });

  // --- Datos -----------------------------------------------------------------

  @override
  Future<List<Pet>> fetchPets() => _guard(() async {
    final records = await pb
        .collection('pets')
        .getFullList(sort: '-lastSeen', expand: 'owner');
    final sightings = await pb
        .collection('sightings')
        .getFullList(sort: '-created', expand: 'author');
    final byPet = <String, List<Sighting>>{};
    for (final s in sightings) {
      final parsed = _parseSighting(s);
      byPet.putIfAbsent(parsed.petId, () => []).add(parsed);
    }
    return [
      for (final r in records) _parsePet(r, sightings: byPet[r.id] ?? []),
    ];
  });

  @override
  Future<List<AppNotification>> fetchNotifications() => _guard(() async {
    final records = await pb
        .collection('notifications')
        .getFullList(sort: '-created');
    return records.map(_parseNotification).toList();
  });

  @override
  Future<List<Conversation>> fetchConversations() => _guard(() async {
    final records = await pb
        .collection('conversations')
        .getFullList(sort: '-updated', expand: 'pet,owner,guest');
    return records.map(_parseConversation).toList();
  });

  @override
  Future<List<ChatMessage>> fetchMessages(String conversationId) =>
      _guard(() async {
        final records = await pb
            .collection('messages')
            .getFullList(
              sort: 'created',
              filter: pb.filter('conversation = {:c}', {'c': conversationId}),
            );
        return records.map(_parseMessage).toList();
      });

  // --- Acciones --------------------------------------------------------------

  @override
  Future<Pet> createPet(PetDraft d) => _guard(() async {
    final r = await pb
        .collection('pets')
        .create(
          expand: 'owner',
          body: {
            'name': d.name,
            'description': d.description,
            'details': d.details,
            'species': d.species,
            'place': d.place,
            'phone': d.phone,
            'owner': _me,
            'status': d.status.name,
            'lastSeen': d.lastSeen.toUtc().toIso8601String(),
            'lat': ?d.lat,
            'lng': ?d.lng,
          },
          files: [
            if (d.photo != null)
              http.MultipartFile.fromBytes(
                'photo',
                d.photo!,
                filename: 'mascota.jpg',
              ),
          ],
        );
    return _parsePet(r);
  });

  @override
  Future<Pet> markFound(Pet pet) => _guard(() async {
    final r = await pb
        .collection('pets')
        .update(pet.id, body: {'status': 'found'}, expand: 'owner');
    return _parsePet(r, sightings: pet.sightings);
  });

  @override
  Future<Pet> setPetPhoto(Pet pet, Uint8List? bytes) => _guard(() async {
    final r = bytes == null
        ? await pb
              .collection('pets')
              .update(pet.id, body: {'photo': null}, expand: 'owner')
        : await pb
              .collection('pets')
              .update(
                pet.id,
                expand: 'owner',
                files: [
                  http.MultipartFile.fromBytes(
                    'photo',
                    bytes,
                    filename: 'mascota.jpg',
                  ),
                ],
              );
    return _parsePet(r, sightings: pet.sightings);
  });

  @override
  Future<void> deletePet(Pet pet) =>
      _guard(() => pb.collection('pets').delete(pet.id));

  @override
  Future<Sighting> addSighting(Pet pet, String text) => _guard(() async {
    final r = await pb
        .collection('sightings')
        .create(
          body: {'pet': pet.id, 'author': _me, 'text': text},
          expand: 'author',
        );
    return _parseSighting(r);
  });

  @override
  Future<void> markNotificationRead(String id) => _guard(
    () => pb.collection('notifications').update(id, body: {'read': true}),
  );

  @override
  Future<void> deleteNotification(String id) =>
      _guard(() => pb.collection('notifications').delete(id));

  @override
  Future<Conversation> openConversation(Pet pet) => _guard(() async {
    const expand = 'pet,owner,guest';
    try {
      final r = await pb
          .collection('conversations')
          .getFirstListItem(
            pb.filter('pet = {:pet} && guest = {:me}', {
              'pet': pet.id,
              'me': _me,
            }),
            expand: expand,
          );
      return _parseConversation(r);
    } on ClientException catch (e) {
      if (e.statusCode != 404) rethrow;
    }
    final r = await pb
        .collection('conversations')
        .create(
          expand: expand,
          body: {'pet': pet.id, 'owner': pet.ownerId, 'guest': _me},
        );
    return _parseConversation(r);
  });

  @override
  Future<ChatMessage> sendMessage(String conversationId, String text) => _guard(
    () async {
      final r = await pb
          .collection('messages')
          .create(
            body: {'conversation': conversationId, 'author': _me, 'text': text},
          );
      return _parseMessage(r);
    },
  );

  @override
  Future<void> dispose() async {
    await _unsubscribeAll();
    await _events.close();
  }

  // --- Tiempo real -----------------------------------------------------------

  Future<AppUser> _startSession(RecordModel record) async {
    _user = _parseUser(record);
    await _subscribe();
    return _user!;
  }

  Future<void> _subscribe() async {
    await _unsubscribeAll();
    void emit(BackendEvent e) {
      if (!_events.isClosed) _events.add(e);
    }

    _unsubscribers.addAll([
      await pb.collection('pets').subscribe('*', (e) {
        if (e.record == null) return;
        emit(
          e.action == 'delete'
              ? PetRemoved(e.record!.id)
              : PetUpserted(_parsePet(e.record!)),
        );
      }, expand: 'owner'),
      await pb.collection('sightings').subscribe('*', (e) {
        if (e.action == 'create' && e.record != null) {
          emit(SightingAdded(_parseSighting(e.record!)));
        }
      }, expand: 'author'),
      await pb.collection('notifications').subscribe('*', (e) {
        if (e.record == null) return;
        emit(
          e.action == 'delete'
              ? NotificationRemoved(e.record!.id)
              : NotificationUpserted(_parseNotification(e.record!)),
        );
      }),
      await pb.collection('conversations').subscribe('*', (e) {
        if (e.action != 'delete' && e.record != null) {
          emit(ConversationUpserted(_parseConversation(e.record!)));
        }
      }, expand: 'pet,owner,guest'),
      await pb.collection('messages').subscribe('*', (e) {
        if (e.action == 'create' && e.record != null) {
          emit(MessageAdded(_parseMessage(e.record!)));
        }
      }),
    ]);
  }

  Future<void> _unsubscribeAll() async {
    for (final unsubscribe in _unsubscribers) {
      try {
        await unsubscribe();
      } catch (_) {
        // La conexión ya estaba cerrada.
      }
    }
    _unsubscribers.clear();
  }

  // --- Conversión de registros -----------------------------------------------

  DateTime _date(RecordModel r, String field) {
    final raw = r.getStringValue(field);
    return DateTime.tryParse(raw)?.toLocal() ?? DateTime.now();
  }

  double? _number(RecordModel r, String field) {
    final v = r.data[field];
    if (v is num && v != 0) return v.toDouble();
    return null;
  }

  String? _fileUrl(RecordModel r, String field, {String? thumb}) {
    final name = r.getStringValue(field);
    if (name.isEmpty) return null;
    return pb.files.getURL(r, name, thumb: thumb).toString();
  }

  AppUser _parseUser(RecordModel r) => AppUser(
    id: r.id,
    email: r.getStringValue('email'),
    name: r.getStringValue('name').isEmpty
        ? 'Vecino'
        : r.getStringValue('name'),
    colonia: r.getStringValue('colonia'),
    alertsOn: r.getBoolValue('alertsOn', true),
    radiusKm: (_number(r, 'radiusKm') ?? 1),
    avatarUrl: _fileUrl(r, 'avatar', thumb: '200x200'),
  );

  Pet _parsePet(RecordModel r, {List<Sighting>? sightings}) {
    final ownerId = r.getStringValue('owner');
    final ownerName = r.getStringValue('expand.owner.name');
    return Pet(
      id: r.id,
      name: r.getStringValue('name'),
      description: r.getStringValue('description'),
      details: r.getStringValue('details'),
      species: r.getStringValue('species'),
      place: r.getStringValue('place'),
      phone: r.getStringValue('phone'),
      ownerId: ownerId,
      owner: ownerName.isEmpty ? 'Vecino' : ownerName,
      isMine: _user != null && ownerId == _user!.id,
      status: petStatusFrom(r.getStringValue('status')),
      lastSeen: _date(r, 'lastSeen'),
      lat: _number(r, 'lat'),
      lng: _number(r, 'lng'),
      photoUrl: _fileUrl(r, 'photo', thumb: '800x0'),
      sightings: sightings,
    );
  }

  Sighting _parseSighting(RecordModel r) {
    final who = r.getStringValue('expand.author.name');
    return Sighting(
      id: r.id,
      petId: r.getStringValue('pet'),
      authorId: r.getStringValue('author'),
      who: who.isEmpty ? 'Vecino' : who,
      text: r.getStringValue('text'),
      time: _date(r, 'created'),
    );
  }

  AppNotification _parseNotification(RecordModel r) {
    String? opt(String f) {
      final v = r.getStringValue(f);
      return v.isEmpty ? null : v;
    }

    return AppNotification(
      id: r.id,
      kind: notifKindFrom(r.getStringValue('kind')),
      title: r.getStringValue('title'),
      body: r.getStringValue('body'),
      time: _date(r, 'created'),
      petId: opt('pet'),
      conversationId: opt('conversation'),
      read: r.getBoolValue('read'),
    );
  }

  Conversation _parseConversation(RecordModel r) {
    String name(String path) {
      final v = r.getStringValue(path);
      return v.isEmpty ? 'Vecino' : v;
    }

    return Conversation(
      id: r.id,
      petId: r.getStringValue('pet'),
      petName: name('expand.pet.name'),
      ownerId: r.getStringValue('owner'),
      ownerName: name('expand.owner.name'),
      guestId: r.getStringValue('guest'),
      guestName: name('expand.guest.name'),
      lastText: r.getStringValue('lastText'),
      updated: _date(r, 'updated'),
    );
  }

  ChatMessage _parseMessage(RecordModel r) => ChatMessage(
    id: r.id,
    conversationId: r.getStringValue('conversation'),
    authorId: r.getStringValue('author'),
    text: r.getStringValue('text'),
    time: _date(r, 'created'),
  );

  // --- Errores ---------------------------------------------------------------

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on ClientException catch (e) {
      throw _friendly(e);
    }
  }

  BackendException _friendly(ClientException e) {
    if (e.statusCode == 0) {
      return BackendException(
        'No se pudo conectar con el servidor. Revisa la dirección y tu red.',
      );
    }
    if (e.statusCode == 401) {
      return BackendException('Tu sesión expiró. Vuelve a entrar.');
    }
    if (e.statusCode == 403) {
      return BackendException('No tienes permiso para hacer eso.');
    }
    final message = e.response['message'];
    return BackendException(
      message is String && message.isNotEmpty
          ? 'Error del servidor: $message'
          : 'Error del servidor (${e.statusCode})',
    );
  }
}
