# PawAlert 🐾

App de Flutter para reportar mascotas perdidas y avisar a los vecinos.
Varios teléfonos se conectan al mismo servidor y ven los mismos reportes,
chats y avisos **en tiempo real**.

## Descargar

📱 **Android:** descarga `PawAlert.apk` en
[Releases](https://github.com/christiaaandiooor/pawalert/releases/latest),
ábrelo en el teléfono y acepta "Instalar apps de origen desconocido".

Sin servidor puedes probarla con **"Probar sin servidor (modo demo)"**.
Para compartir alertas entre teléfonos alguien debe correr el servidor
(ver [Cómo correrlo](#cómo-correrlo)).

## Qué hace

- **Cuentas** con correo y contraseña (o *modo demo* sin servidor).
- **Reportar** una mascota perdida o un avistamiento, con **foto** (cámara o
  galería/fototeca) y el lugar: se puede **escribir la dirección**, usar el
  **GPS** o **tocar el mapa** (y se convierte de una forma a la otra).
- **Mapa real** (OpenStreetMap, gratis) con todos los reportes y distancias.
- **Cómo llegar** con **Google Maps** o **Apple Maps** (en iPhone).
- **Avisos** a los vecinos que estén dentro de su radio (500 m a 5 km), al
  dueño cuando alguien ve a su mascota y a quienes ayudaron cuando aparece.
- **Chat** entre quien vio a la mascota y su dueño.
- **Modo oscuro** (Sistema / Claro / Oscuro, en Mi perfil).
- **Foto de perfil**.

## Cómo está hecho

```
lib/
  main.dart                 arranque, sesión guardada, tema claro/oscuro
  data/
    models.dart             Pet, Sighting, AppNotification, Conversation...
    backend.dart            contrato que cumple cualquier servidor
    pocketbase_backend.dart servidor real (PocketBase) + tiempo real
    memory_backend.dart     modo demo sin servidor (y pruebas)
    paw_store.dart          estado compartido por todas las pantallas
    settings.dart           tema, dirección del servidor
  services/                 fotos, mapas (Google/Apple), GPS, direcciones,
                            notificaciones del sistema
  widgets/                  mapa, selector de lugar, tarjetas, botones
  pantallas/                p0 (entrar) ... p10 (chat)
backend/
  iniciar_servidor.sh       descarga PocketBase v0.40.6 (si falta) y lo arranca
  pb_migrations/            crea las tablas y sus permisos
  pb_hooks/                 decide a quién avisar de cada cosa
  compartir_por_internet.sh lo publica en internet (túnel gratuito)
```

El servidor es [PocketBase](https://pocketbase.io): gratis, de código
abierto, un solo programa, sin cuentas en la nube.

## Cómo correrlo

### 1. Servidor (en tu computadora)

```bash
cd backend
./iniciar_servidor.sh
```

La primera vez descarga PocketBase (Linux o macOS; verifica su checksum) y
crea la base de datos (`backend/pb_data/`) con 3 reportes de ejemplo. El script muestra la dirección que hay que poner en la app.

Panel de administración (ver/borrar datos): `http://127.0.0.1:8090/_/`.
Crea tu usuario administrador con
`./pocketbase superuser upsert tu@correo.com unaContraseña`.

> En **Windows** descarga `pocketbase_0.40.6_windows_amd64.zip` de
> <https://github.com/pocketbase/pocketbase/releases/tag/v0.40.6>, pon
> `pocketbase.exe` en `backend/` y corre `pocketbase.exe serve --http 0.0.0.0:8090`.

### 2. App

```bash
flutter run
```

En la pantalla **Entrar**, abre **Servidor** y escribe la dirección:

| Dónde corre la app            | Dirección                          |
|-------------------------------|------------------------------------|
| Emulador de Android           | `http://10.0.2.2:8090` (ya viene)  |
| Teléfono en el **mismo WiFi** | `http://IP-DE-TU-PC:8090`          |
| Teléfono en otra red / datos  | la de `compartir_por_internet.sh`  |

Todos los teléfonos deben usar la **misma** dirección. Crea una cuenta en
cada uno y listo.

También se puede fijar al compilar:
`flutter run --dart-define=PB_URL=http://192.168.1.50:8090`

### 3. Por internet (opcional)

Con el servidor corriendo, en otra terminal:

```bash
cd backend
./compartir_por_internet.sh
```

Da una dirección `https://….trycloudflare.com` (gratis, sin cuenta; cambia
cada vez). Necesita `cloudflared` instalado; el script dice cómo.

## Limitaciones (para ser claros)

- **Los avisos llegan con la app abierta o en segundo plano**, no con la app
  totalmente cerrada. Para eso hace falta push con Firebase Cloud Messaging
  (y en iPhone, cuenta de Apple Developer de pago).
- El servidor solo funciona **mientras tu computadora lo tenga corriendo**.
  Para algo permanente habría que subirlo a un hosting (p. ej. PocketHost o
  Fly.io, con cuenta propia).
- La conversión dirección ⇄ coordenadas usa el geocodificador del teléfono:
  funciona en Android e iOS, no en web ni escritorio.

## Pruebas

```bash
flutter test                       # app (modo demo, sin servidor)

# servidor real: reglas de permisos y avisos (con el servidor corriendo)
PB_TEST_URL=http://127.0.0.1:8090 flutter test test/servidor_test.dart
```

## Licencia

[MIT](LICENSE): puedes usar, copiar y modificar el código libremente
mientras mantengas el aviso de autor. PocketBase tiene su propia licencia
MIT ([backend/POCKETBASE_LICENSE.md](backend/POCKETBASE_LICENSE.md)).
Los mapas son © colaboradores de [OpenStreetMap](https://www.openstreetmap.org/copyright).
