// Contrato que cumple cualquier "servidor" de PawAlert:
//  - PocketBaseBackend: servidor real, compartido entre todos los teléfonos.
//  - MemoryBackend: modo demo sin conexión (y para las pruebas).
import 'dart:typed_data';

import 'models.dart';

// Cambios que llegan en tiempo real (de este u otros teléfonos).
sealed class BackendEvent {}

class PetUpserted extends BackendEvent {
  final Pet pet;
  PetUpserted(this.pet);
}

class PetRemoved extends BackendEvent {
  final String id;
  PetRemoved(this.id);
}

class SightingAdded extends BackendEvent {
  final Sighting sighting;
  SightingAdded(this.sighting);
}

class NotificationUpserted extends BackendEvent {
  final AppNotification notification;
  NotificationUpserted(this.notification);
}

class NotificationRemoved extends BackendEvent {
  final String id;
  NotificationRemoved(this.id);
}

class ConversationUpserted extends BackendEvent {
  final Conversation conversation;
  ConversationUpserted(this.conversation);
}

class MessageAdded extends BackendEvent {
  final ChatMessage message;
  MessageAdded(this.message);
}

// Error con un mensaje listo para mostrarle al usuario.
class BackendException implements Exception {
  final String message;
  BackendException(this.message);

  @override
  String toString() => message;
}

abstract class Backend {
  // true en el modo demo (sin servidor).
  bool get isDemo;
  AppUser? get currentUser;

  // --- Cuenta ----------------------------------------------------------------
  Future<AppUser> signIn(String email, String password);
  Future<AppUser> signUp({
    required String email,
    required String password,
    required String name,
    required String colonia,
  });
  Future<void> signOut();
  Future<AppUser> updateProfile({
    String? name,
    String? colonia,
    bool? alertsOn,
    double? radiusKm,
  });
  Future<AppUser> setAvatar(Uint8List? bytes);
  // Se manda al servidor para calcular quién está cerca de cada alerta.
  // Nunca se muestra a otros usuarios.
  Future<void> updateMyLocation(double lat, double lng);

  // --- Datos -----------------------------------------------------------------
  Future<List<Pet>> fetchPets();
  Future<List<AppNotification>> fetchNotifications();
  Future<List<Conversation>> fetchConversations();
  Future<List<ChatMessage>> fetchMessages(String conversationId);

  // --- Acciones --------------------------------------------------------------
  Future<Pet> createPet(PetDraft draft);
  Future<Pet> markFound(Pet pet);
  Future<Pet> setPetPhoto(Pet pet, Uint8List? bytes);
  Future<void> deletePet(Pet pet);
  Future<Sighting> addSighting(Pet pet, String text);

  Future<void> markNotificationRead(String id);
  Future<void> deleteNotification(String id);

  // Busca el chat de esta mascota con su dueño o lo crea.
  Future<Conversation> openConversation(Pet pet);
  Future<ChatMessage> sendMessage(String conversationId, String text);

  // --- Tiempo real -----------------------------------------------------------
  Stream<BackendEvent> get events;
  Future<void> dispose();
}
