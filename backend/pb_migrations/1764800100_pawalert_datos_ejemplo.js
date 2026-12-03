/// <reference path="../pb_data/types.d.ts" />
// Reportes de ejemplo (CDMX) para que la app no se vea vacía en la primera
// demostración. Sus dueños son cuentas de ejemplo con contraseña aleatoria
// (nadie puede entrar con ellas). Se pueden borrar desde el panel /_/.
migrate(
  (app) => {
    const users = app.findCollectionByNameOrId("users");
    const pets = app.findCollectionByNameOrId("pets");

    const people = [
      { email: "carlos@ejemplo.pawalert", name: "Carlos P.", colonia: "Roma Norte" },
      { email: "sofia@ejemplo.pawalert", name: "Sofía L.", colonia: "Del Valle" },
      { email: "diego@ejemplo.pawalert", name: "Diego S.", colonia: "Narvarte" },
    ];
    const ids = [];
    for (const p of people) {
      const u = new Record(users);
      u.set("email", p.email);
      u.setPassword($security.randomString(24));
      u.set("verified", true);
      u.set("name", p.name);
      u.set("colonia", p.colonia);
      u.set("alertsOn", false); // no reciben avisos
      u.set("radiusKm", 1);
      app.save(u);
      ids.push(u.id);
    }

    const hoursAgo = (h) => new Date(Date.now() - h * 3600 * 1000).toISOString();
    const samples = [
      {
        name: "Firulais",
        description: "Mestizo café",
        details: "Collar rojo, orejas caídas, mancha blanca en el pecho",
        species: "perro",
        place: "Av. Insurgentes esq. Roma",
        phone: "55 1234 5678",
        owner: ids[0],
        status: "lost",
        lastSeen: hoursAgo(0.5),
        lat: 19.4187,
        lng: -99.1631,
      },
      {
        name: "Michi",
        description: "Gato gris",
        details: "Ojos verdes, cola corta, muy asustadizo",
        species: "gato",
        place: "Col. Del Valle",
        phone: "55 8765 4321",
        owner: ids[1],
        status: "seen",
        lastSeen: hoursAgo(1),
        lat: 19.3871,
        lng: -99.1683,
      },
      {
        name: "Luna",
        description: "Gata siamesa",
        details: "Collar morado con cascabel",
        species: "gato",
        place: "Col. Narvarte",
        phone: "55 2468 1357",
        owner: ids[2],
        status: "lost",
        lastSeen: hoursAgo(3),
        lat: 19.3985,
        lng: -99.1521,
      },
    ];
    for (const s of samples) {
      const r = new Record(pets);
      for (const key of Object.keys(s)) r.set(key, s[key]);
      app.save(r);
    }
  },
  (app) => {
    for (const email of ["carlos@ejemplo.pawalert", "sofia@ejemplo.pawalert", "diego@ejemplo.pawalert"]) {
      try {
        app.delete(app.findAuthRecordByEmail("users", email));
      } catch (_) {}
    }
  },
);
