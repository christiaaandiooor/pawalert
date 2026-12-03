// Modelos de datos de PawAlert. Los usan tanto el servidor (PocketBase)
// como el modo demo sin conexión.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// ---------------------------------------------------------------------------
// Estado de un reporte
// ---------------------------------------------------------------------------
enum PetStatus { lost, seen, found }

extension PetStatusStyle on PetStatus {
  String get label => switch (this) {
    PetStatus.lost => 'Perdido',
    PetStatus.seen => 'Avistado',
    PetStatus.found => 'Reunido 🎉',
  };

  Color get bg => switch (this) {
    PetStatus.lost => AppColors.lostBg,
    PetStatus.seen => AppColors.seenBg,
    PetStatus.found => AppColors.foundBg,
  };

  Color get fg => switch (this) {
    PetStatus.lost => AppColors.lostFg,
    PetStatus.seen => AppColors.seenFg,
    PetStatus.found => AppColors.foundFg,
  };
}

PetStatus petStatusFrom(String value) => PetStatus.values.firstWhere(
  (s) => s.name == value,
  orElse: () => PetStatus.lost,
);

// Especie: decide el ícono cuando no hay foto.
IconData iconForSpecies(String species) => switch (species) {
  'gato' => Icons.cruelty_free,
  'otro' => Icons.emoji_nature,
  _ => Icons.pets,
};

// ---------------------------------------------------------------------------
// Usuario
// ---------------------------------------------------------------------------
class AppUser {
  final String id;
  final String email;
  final String name;
  final String colonia;
  final bool alertsOn;
  final double radiusKm;
  final String? avatarUrl;
  // Solo en modo demo (no hay servidor donde subir la foto).
  final Uint8List? avatarBytes;

  const AppUser({
    required this.id,
    required this.email,
    required this.name,
    required this.colonia,
    this.alertsOn = true,
    this.radiusKm = 1,
    this.avatarUrl,
    this.avatarBytes,
  });

  bool get hasAvatar => avatarUrl != null || avatarBytes != null;

  AppUser copyWith({
    String? name,
    String? colonia,
    bool? alertsOn,
    double? radiusKm,
    String? avatarUrl,
    Uint8List? avatarBytes,
    bool clearAvatar = false,
  }) => AppUser(
    id: id,
    email: email,
    name: name ?? this.name,
    colonia: colonia ?? this.colonia,
    alertsOn: alertsOn ?? this.alertsOn,
    radiusKm: radiusKm ?? this.radiusKm,
    avatarUrl: clearAvatar ? null : avatarUrl ?? this.avatarUrl,
    avatarBytes: clearAvatar ? null : avatarBytes ?? this.avatarBytes,
  );
}

// ---------------------------------------------------------------------------
// Reportes
// ---------------------------------------------------------------------------
class Sighting {
  final String id;
  final String petId;
  final String authorId;
  final String who;
  final String text;
  final DateTime time;

  Sighting({
    required this.id,
    required this.petId,
    this.authorId = '',
    required this.who,
    required this.text,
    required this.time,
  });
}

class Pet {
  final String id;
  final String name;
  final String description;
  final String details;
  final String species; // perro, gato, otro
  final String place;
  final String phone;
  final String ownerId;
  final String owner; // nombre de quien reporta
  final bool isMine;
  // Coordenadas reales (GPS o tocando el mapa). Si son null, Google/Apple
  // Maps buscan por el texto de [place].
  final double? lat;
  final double? lng;
  final List<Sighting> sightings;
  // Foto: en el servidor es una URL; en modo demo, los bytes.
  final String? photoUrl;
  final Uint8List? photoBytes;
  PetStatus status;
  DateTime lastSeen;

  Pet({
    required this.id,
    required this.name,
    required this.description,
    required this.details,
    required this.species,
    required this.place,
    required this.phone,
    required this.ownerId,
    required this.owner,
    required this.isMine,
    required this.status,
    required this.lastSeen,
    this.lat,
    this.lng,
    this.photoUrl,
    this.photoBytes,
    List<Sighting>? sightings,
  }) : sightings = sightings ?? [];

  IconData get icon => iconForSpecies(species);
  bool get hasCoords => lat != null && lng != null;
  bool get hasPhoto => photoUrl != null || photoBytes != null;

  Pet copyWith({
    PetStatus? status,
    DateTime? lastSeen,
    String? photoUrl,
    Uint8List? photoBytes,
    bool clearPhoto = false,
    List<Sighting>? sightings,
  }) => Pet(
    id: id,
    name: name,
    description: description,
    details: details,
    species: species,
    place: place,
    phone: phone,
    ownerId: ownerId,
    owner: owner,
    isMine: isMine,
    status: status ?? this.status,
    lastSeen: lastSeen ?? this.lastSeen,
    lat: lat,
    lng: lng,
    photoUrl: clearPhoto ? null : photoUrl ?? this.photoUrl,
    photoBytes: clearPhoto ? null : photoBytes ?? this.photoBytes,
    sightings: sightings ?? this.sightings,
  );
}

// Datos del formulario para crear un reporte.
class PetDraft {
  final String name;
  final String description;
  final String details;
  final String species;
  final String place;
  final String phone;
  final PetStatus status;
  final DateTime lastSeen;
  final double? lat;
  final double? lng;
  final Uint8List? photo;

  const PetDraft({
    required this.name,
    required this.description,
    required this.details,
    required this.species,
    required this.place,
    required this.phone,
    required this.status,
    required this.lastSeen,
    this.lat,
    this.lng,
    this.photo,
  });
}

// ---------------------------------------------------------------------------
// Notificaciones
// ---------------------------------------------------------------------------
enum NotifKind { lost, seen, found, message, info }

NotifKind notifKindFrom(String value) => NotifKind.values.firstWhere(
  (k) => k.name == value,
  orElse: () => NotifKind.info,
);

class AppNotification {
  final String id;
  final NotifKind kind;
  final String title;
  final String body;
  final DateTime time;
  final String? petId;
  final String? conversationId;
  bool read;

  AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.time,
    this.petId,
    this.conversationId,
    this.read = false,
  });

  IconData get icon => switch (kind) {
    NotifKind.lost => Icons.campaign_outlined,
    NotifKind.seen => Icons.visibility_outlined,
    NotifKind.found => Icons.favorite_rounded,
    NotifKind.message => Icons.chat_bubble_outline_rounded,
    NotifKind.info => Icons.info_outline_rounded,
  };

  Color get bg => switch (kind) {
    NotifKind.lost => AppColors.lostBg,
    NotifKind.seen => AppColors.seenBg,
    NotifKind.found || NotifKind.message => AppColors.foundBg,
    NotifKind.info => AppColors.surface,
  };

  Color get fg => switch (kind) {
    NotifKind.lost => AppColors.lostFg,
    NotifKind.seen => AppColors.seenFg,
    NotifKind.found || NotifKind.message => AppColors.foundFg,
    NotifKind.info => AppColors.textMuted,
  };
}

// ---------------------------------------------------------------------------
// Chat
// ---------------------------------------------------------------------------
class Conversation {
  final String id;
  final String petId;
  final String petName;
  final String ownerId;
  final String ownerName;
  final String guestId;
  final String guestName;
  final String lastText;
  final DateTime updated;

  const Conversation({
    required this.id,
    required this.petId,
    required this.petName,
    required this.ownerId,
    required this.ownerName,
    required this.guestId,
    required this.guestName,
    required this.lastText,
    required this.updated,
  });

  // Nombre de la otra persona del chat.
  String otherName(String myId) => myId == ownerId ? guestName : ownerName;

  Conversation copyWith({String? lastText, DateTime? updated}) => Conversation(
    id: id,
    petId: petId,
    petName: petName,
    ownerId: ownerId,
    ownerName: ownerName,
    guestId: guestId,
    guestName: guestName,
    lastText: lastText ?? this.lastText,
    updated: updated ?? this.updated,
  );
}

class ChatMessage {
  final String id;
  final String conversationId;
  final String authorId;
  final String text;
  final DateTime time;

  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.authorId,
    required this.text,
    required this.time,
  });
}

// ---------------------------------------------------------------------------
// Utilidades
// ---------------------------------------------------------------------------

// "hace 20 min", "ayer", etc.
String timeAgo(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) return 'justo ahora';
  if (diff.inMinutes < 60) return 'hace ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'hace ${diff.inHours} h';
  if (diff.inDays < 2) return 'ayer';
  return 'hace ${diff.inDays} días';
}

// Para que el mismo día cuente como "Hoy" en las notificaciones.
bool isToday(DateTime time) {
  final now = DateTime.now();
  return time.year == now.year &&
      time.month == now.month &&
      time.day == now.day;
}

// Distancia en km entre dos puntos (fórmula de Haversine).
double distanceKm(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

String formatDistance(double km) =>
    km < 1 ? '${(km * 1000).round()} m' : '${km.toStringAsFixed(1)} km';
