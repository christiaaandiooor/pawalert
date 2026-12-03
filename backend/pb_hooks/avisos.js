// Funciones compartidas por pawalert.pb.js. (Este archivo no termina en
// .pb.js, así que PocketBase no lo carga solo: se usa con require().)

// Distancia en km entre dos puntos (Haversine).
function distanceKm(lat1, lng1, lat2, lng2) {
  const rad = (d) => (d * Math.PI) / 180;
  const dLat = rad(lat2 - lat1);
  const dLng = rad(lng2 - lng1);
  const a =
    Math.pow(Math.sin(dLat / 2), 2) +
    Math.cos(rad(lat1)) * Math.cos(rad(lat2)) * Math.pow(Math.sin(dLng / 2), 2);
  return 2 * 6371 * Math.asin(Math.sqrt(a));
}

// Crea un aviso para un usuario. Llega a su teléfono en tiempo real.
function notify(app, userId, kind, title, body, petId, conversationId) {
  if (!userId) return;
  const n = new Record(app.findCollectionByNameOrId("notifications"));
  n.set("user", userId);
  n.set("kind", kind);
  n.set("title", title.slice(0, 200));
  n.set("body", (body || "").slice(0, 1000));
  if (petId) n.set("pet", petId);
  if (conversationId) n.set("conversation", conversationId);
  n.set("read", false);
  app.save(n);
}

function userName(app, id) {
  try {
    return app.findRecordById("users", id).getString("name") || "Un vecino";
  } catch (_) {
    return "Un vecino";
  }
}

// Vecinos a los que hay que avisar de un reporte en (lat, lng):
// alertas activas y el punto dentro de su radio. Si el reporte no tiene
// punto o no sabemos dónde está el vecino, se le avisa igual.
function neighbors(app, lat, lng, exceptId) {
  const users = app.findRecordsByFilter(
    "users",
    "alertsOn = true && id != {:except}",
    "",
    0,
    0,
    { except: exceptId },
  );
  const result = [];
  for (const u of users) {
    if (!lat && !lng) {
      result.push(u.id);
      continue;
    }
    let loc = null;
    try {
      loc = app.findFirstRecordByFilter("locations", "user = {:u}", { u: u.id });
    } catch (_) {
      loc = null;
    }
    if (!loc) {
      result.push(u.id);
      continue;
    }
    const radius = u.getFloat("radiusKm") || 1;
    const d = distanceKm(lat, lng, loc.getFloat("lat"), loc.getFloat("lng"));
    if (d <= radius) result.push(u.id);
  }
  return result;
}

// Alguien publicó un reporte (perdido o avistado).
function onPetCreated(app, pet) {
  const owner = pet.getString("owner");
  const name = pet.getString("name");
  const place = pet.getString("place");
  const description = pet.getString("description");
  const lat = pet.getFloat("lat");
  const lng = pet.getFloat("lng");
  const radius = (() => {
    try {
      return app.findRecordById("users", owner).getFloat("radiusKm") || 1;
    } catch (_) {
      return 1;
    }
  })();
  const radiusText = radius < 1 ? Math.round(radius * 1000) + " m" : Math.round(radius) + " km";
  const nearby = neighbors(app, lat, lng, owner);

  if (pet.getString("status") === "lost") {
    notify(
      app,
      owner,
      "lost",
      "Tu alerta de " + name + " está activa",
      "Avisamos a " + nearby.length + " vecinos cerca de " + place + " (radio " + radiusText + ").",
      pet.id,
    );
    for (const id of nearby) {
      notify(
        app,
        id,
        "lost",
        "Nueva alerta cerca de ti",
        name + (description ? ", " + description.toLowerCase() : "") + ", se perdió en " + place + ".",
        pet.id,
      );
    }
  } else {
    notify(
      app,
      owner,
      "seen",
      "Avistamiento publicado",
      "Avisamos a " + nearby.length + " vecinos cerca de " + place + ".",
      pet.id,
    );
    for (const id of nearby) {
      notify(
        app,
        id,
        "seen",
        "Vieron un animal cerca de ti",
        (description || name) + " en " + place + ". ¿Es tuyo?",
        pet.id,
      );
    }
  }
}

// El dueño marcó su mascota como encontrada.
function onPetFound(app, pet) {
  const owner = pet.getString("owner");
  const name = pet.getString("name");
  notify(app, owner, "found", "¡" + name + " volvió a casa! 🎉", "Gracias a los vecinos que ayudaron.", pet.id);

  // Avisar a quienes ayudaron (avistamientos y chats), una vez cada uno.
  const helpers = {};
  for (const s of app.findRecordsByFilter("sightings", "pet = {:p}", "", 0, 0, { p: pet.id })) {
    helpers[s.getString("author")] = true;
  }
  for (const c of app.findRecordsByFilter("conversations", "pet = {:p}", "", 0, 0, { p: pet.id })) {
    helpers[c.getString("guest")] = true;
  }
  delete helpers[owner];
  for (const id of Object.keys(helpers)) {
    notify(app, id, "found", "¡" + name + " ya está en casa! 🎉", "Gracias por ayudar a encontrarlo.", pet.id);
  }
}

// Un vecino dijo "lo vi" en un reporte.
function onSighting(app, sighting) {
  const pet = app.findRecordById("pets", sighting.getString("pet"));
  pet.set("lastSeen", new Date().toISOString());
  app.save(pet);

  const author = sighting.getString("author");
  const owner = pet.getString("owner");
  if (author === owner) return;
  notify(
    app,
    owner,
    "seen",
    userName(app, author) + " vio a " + pet.getString("name"),
    sighting.getString("text"),
    pet.id,
  );
}

// Mensaje nuevo en un chat: actualiza el chat y avisa a la otra persona.
function onMessage(app, message) {
  const conv = app.findRecordById("conversations", message.getString("conversation"));
  const text = message.getString("text");
  conv.set("lastText", text.slice(0, 1000));
  app.save(conv);

  const author = message.getString("author");
  const recipient = author === conv.getString("owner") ? conv.getString("guest") : conv.getString("owner");
  let petName = "tu mascota";
  try {
    petName = app.findRecordById("pets", conv.getString("pet")).getString("name");
  } catch (_) {}
  notify(
    app,
    recipient,
    "message",
    userName(app, author) + " · " + petName,
    text,
    conv.getString("pet"),
    conv.id,
  );
}

module.exports = { distanceKm, notify, neighbors, onPetCreated, onPetFound, onSighting, onMessage };
