/// <reference path="../pb_data/types.d.ts" />
// Lógica del servidor de PawAlert: cuando pasa algo, crea los avisos para
// las personas correctas. Los avisos llegan a sus teléfonos en tiempo real.
//
// Nota: cada función de PocketBase corre aislada, por eso cada una hace su
// propio require() de avisos.js.

// Nuevo reporte (mascota perdida o avistada) -> avisar a los vecinos.
onRecordCreateRequest((e) => {
  e.next(); // primero se guarda el reporte
  try {
    require(`${__hooks}/avisos.js`).onPetCreated(e.app, e.record);
  } catch (err) {
    e.app.logger().error("PawAlert: avisos de reporte nuevo", "error", String(err));
  }
}, "pets");

// Reporte marcado como encontrado -> avisar al dueño y a quienes ayudaron.
onRecordUpdateRequest((e) => {
  let wasFound = false;
  try {
    // Antes de guardar, la base de datos aún tiene el estado anterior.
    wasFound = e.app.findRecordById("pets", e.record.id).getString("status") === "found";
  } catch (_) {}
  e.next();
  if (wasFound || e.record.getString("status") !== "found") return;
  try {
    require(`${__hooks}/avisos.js`).onPetFound(e.app, e.record);
  } catch (err) {
    e.app.logger().error("PawAlert: avisos de encontrado", "error", String(err));
  }
}, "pets");

// "Lo vi" -> actualizar el reporte y avisar al dueño.
onRecordCreateRequest((e) => {
  e.next();
  try {
    require(`${__hooks}/avisos.js`).onSighting(e.app, e.record);
  } catch (err) {
    e.app.logger().error("PawAlert: avisos de avistamiento", "error", String(err));
  }
}, "sightings");

// Mensaje de chat -> avisar a la otra persona.
onRecordCreateRequest((e) => {
  e.next();
  try {
    require(`${__hooks}/avisos.js`).onMessage(e.app, e.record);
  } catch (err) {
    e.app.logger().error("PawAlert: avisos de mensaje", "error", String(err));
  }
}, "messages");
