/// <reference path="../pb_data/types.d.ts" />
// Crea las colecciones (tablas) de PawAlert y sus reglas de acceso.
// PocketBase la aplica sola la primera vez que arranca el servidor.
//
// Reglas en resumen:
//  - Solo usuarios con sesión ven reportes, avistamientos y nombres.
//  - Cada quien solo edita/borra lo suyo.
//  - Notificaciones: solo las crea el servidor (pb_hooks) y solo las ve su
//    destinatario.
//  - Chats y mensajes: solo los ven las dos personas del chat.
//  - La ubicación de cada usuario es privada (solo la usa el servidor).
migrate(
  (app) => {
    const AUTH = '@request.auth.id != ""';

    // --- users (ya existe): datos extra del perfil ---------------------------
    const users = app.findCollectionByNameOrId("users");
    users.listRule = AUTH;
    users.viewRule = AUTH;
    users.fields.add(new TextField({ name: "colonia", max: 120 }));
    users.fields.add(new BoolField({ name: "alertsOn" }));
    users.fields.add(new NumberField({ name: "radiusKm", min: 0, max: 50 }));
    const avatar = users.fields.getByName("avatar");
    if (avatar) avatar.thumbs = ["200x200"];
    app.save(users);

    // --- pets: reportes de mascotas perdidas o avistadas ---------------------
    const pets = new Collection({
      type: "base",
      name: "pets",
      listRule: AUTH,
      viewRule: AUTH,
      createRule: AUTH + " && owner = @request.auth.id",
      updateRule:
        "owner = @request.auth.id && " +
        "(@request.body.owner:isset = false || @request.body.owner = @request.auth.id)",
      deleteRule: "owner = @request.auth.id",
      fields: [
        { type: "text", name: "name", required: true, max: 80 },
        { type: "text", name: "description", max: 300 },
        { type: "text", name: "details", max: 600 },
        { type: "select", name: "species", maxSelect: 1, values: ["perro", "gato", "otro"] },
        { type: "text", name: "place", required: true, max: 200 },
        { type: "text", name: "phone", max: 40 },
        {
          type: "relation",
          name: "owner",
          required: true,
          maxSelect: 1,
          collectionId: users.id,
          cascadeDelete: true,
        },
        { type: "select", name: "status", required: true, maxSelect: 1, values: ["lost", "seen", "found"] },
        { type: "date", name: "lastSeen" },
        { type: "number", name: "lat", min: -90, max: 90 },
        { type: "number", name: "lng", min: -180, max: 180 },
        {
          type: "file",
          name: "photo",
          maxSelect: 1,
          maxSize: 8 * 1024 * 1024,
          mimeTypes: ["image/jpeg", "image/png", "image/webp", "image/heic"],
          thumbs: ["800x0", "400x400"],
        },
        { type: "autodate", name: "created", onCreate: true, onUpdate: false },
        { type: "autodate", name: "updated", onCreate: true, onUpdate: true },
      ],
      indexes: ["CREATE INDEX idx_pets_lastSeen ON pets (lastSeen)"],
    });
    app.save(pets);

    // --- sightings: "lo vi" de los vecinos sobre un reporte ------------------
    const sightings = new Collection({
      type: "base",
      name: "sightings",
      listRule: AUTH,
      viewRule: AUTH,
      createRule: AUTH + " && author = @request.auth.id",
      updateRule: null,
      deleteRule: "author = @request.auth.id",
      fields: [
        { type: "relation", name: "pet", required: true, maxSelect: 1, collectionId: pets.id, cascadeDelete: true },
        { type: "relation", name: "author", required: true, maxSelect: 1, collectionId: users.id, cascadeDelete: true },
        { type: "text", name: "text", required: true, max: 500 },
        { type: "autodate", name: "created", onCreate: true, onUpdate: false },
      ],
    });
    app.save(sightings);

    // --- conversations: un chat por mascota y por vecino interesado ----------
    const conversations = new Collection({
      type: "base",
      name: "conversations",
      listRule: "owner = @request.auth.id || guest = @request.auth.id",
      viewRule: "owner = @request.auth.id || guest = @request.auth.id",
      createRule:
        AUTH + " && guest = @request.auth.id && owner = pet.owner && owner != guest",
      updateRule: null, // lastText lo actualiza el servidor
      deleteRule: "owner = @request.auth.id || guest = @request.auth.id",
      fields: [
        { type: "relation", name: "pet", required: true, maxSelect: 1, collectionId: pets.id, cascadeDelete: true },
        { type: "relation", name: "owner", required: true, maxSelect: 1, collectionId: users.id, cascadeDelete: true },
        { type: "relation", name: "guest", required: true, maxSelect: 1, collectionId: users.id, cascadeDelete: true },
        { type: "text", name: "lastText", max: 1000 },
        { type: "autodate", name: "created", onCreate: true, onUpdate: false },
        { type: "autodate", name: "updated", onCreate: true, onUpdate: true },
      ],
      indexes: ["CREATE UNIQUE INDEX idx_conversations_pet_guest ON conversations (pet, guest)"],
    });
    app.save(conversations);

    // --- messages: mensajes de un chat ---------------------------------------
    const PARTICIPANT =
      "(conversation.owner = @request.auth.id || conversation.guest = @request.auth.id)";
    const messages = new Collection({
      type: "base",
      name: "messages",
      listRule: PARTICIPANT,
      viewRule: PARTICIPANT,
      createRule: AUTH + " && author = @request.auth.id && " + PARTICIPANT,
      updateRule: null,
      deleteRule: null,
      fields: [
        {
          type: "relation",
          name: "conversation",
          required: true,
          maxSelect: 1,
          collectionId: conversations.id,
          cascadeDelete: true,
        },
        { type: "relation", name: "author", required: true, maxSelect: 1, collectionId: users.id, cascadeDelete: true },
        { type: "text", name: "text", required: true, max: 1000 },
        { type: "autodate", name: "created", onCreate: true, onUpdate: false },
      ],
      indexes: ["CREATE INDEX idx_messages_conversation ON messages (conversation, created)"],
    });
    app.save(messages);

    // --- notifications: avisos para cada usuario (los crea el servidor) ------
    const notifications = new Collection({
      type: "base",
      name: "notifications",
      listRule: "user = @request.auth.id",
      viewRule: "user = @request.auth.id",
      createRule: null,
      // Solo puede marcarla como leída (no cambiar a quién va dirigida).
      updateRule: "user = @request.auth.id && @request.body.user:isset = false",
      deleteRule: "user = @request.auth.id",
      fields: [
        { type: "relation", name: "user", required: true, maxSelect: 1, collectionId: users.id, cascadeDelete: true },
        {
          type: "select",
          name: "kind",
          required: true,
          maxSelect: 1,
          values: ["lost", "seen", "found", "message", "info"],
        },
        { type: "text", name: "title", required: true, max: 200 },
        { type: "text", name: "body", max: 1000 },
        { type: "relation", name: "pet", maxSelect: 1, collectionId: pets.id, cascadeDelete: true },
        {
          type: "relation",
          name: "conversation",
          maxSelect: 1,
          collectionId: conversations.id,
          cascadeDelete: true,
        },
        { type: "bool", name: "read" },
        { type: "autodate", name: "created", onCreate: true, onUpdate: false },
      ],
      indexes: ["CREATE INDEX idx_notifications_user ON notifications (user, created)"],
    });
    app.save(notifications);

    // --- locations: última ubicación de cada usuario (privada) ---------------
    const OWN_LOCATION = "user = @request.auth.id";
    const locations = new Collection({
      type: "base",
      name: "locations",
      listRule: OWN_LOCATION,
      viewRule: OWN_LOCATION,
      createRule: AUTH + " && user = @request.auth.id",
      updateRule:
        OWN_LOCATION + " && (@request.body.user:isset = false || @request.body.user = @request.auth.id)",
      deleteRule: OWN_LOCATION,
      fields: [
        { type: "relation", name: "user", required: true, maxSelect: 1, collectionId: users.id, cascadeDelete: true },
        { type: "number", name: "lat", required: true, min: -90, max: 90 },
        { type: "number", name: "lng", required: true, min: -180, max: 180 },
        { type: "autodate", name: "updated", onCreate: true, onUpdate: true },
      ],
      indexes: ["CREATE UNIQUE INDEX idx_locations_user ON locations (user)"],
    });
    app.save(locations);
  },
  (app) => {
    // Deshacer: borrar en orden inverso.
    for (const name of ["locations", "notifications", "messages", "conversations", "sightings", "pets"]) {
      try {
        app.delete(app.findCollectionByNameOrId(name));
      } catch (_) {}
    }
    const users = app.findCollectionByNameOrId("users");
    for (const name of ["colonia", "alertsOn", "radiusKm"]) users.fields.removeByName(name);
    app.save(users);
  },
);
