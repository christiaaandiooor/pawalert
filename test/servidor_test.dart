// Prueba del servidor real (reglas de acceso + avisos automáticos).
// Solo corre si hay un servidor PocketBase arrancado:
//
//   backend/iniciar_servidor.sh            (en otra terminal)
//   PB_TEST_URL=http://127.0.0.1:8090 flutter test test/servidor_test.dart
//
// Crea 3 cuentas de prueba temporales y las borra al terminar.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketbase/pocketbase.dart';

final _url = Platform.environment['PB_TEST_URL'];

Future<PocketBase> _newUser(String name, String tag) async {
  final pb = PocketBase(_url!);
  final email = 'prueba_${name.toLowerCase()}_$tag@ejemplo.pawalert';
  const password = 'contrasena-de-prueba';
  await pb
      .collection('users')
      .create(
        body: {
          'email': email,
          'password': password,
          'passwordConfirm': password,
          'name': name,
          'alertsOn': true,
          'radiusKm': 1,
        },
      );
  await pb.collection('users').authWithPassword(email, password);
  return pb;
}

String _id(PocketBase pb) => pb.authStore.record!.id;

Future<List<RecordModel>> _notifs(PocketBase pb) async {
  // Los avisos se crean justo después de la petición; damos un respiro.
  await Future<void>.delayed(const Duration(milliseconds: 300));
  return pb.collection('notifications').getFullList(sort: '-created');
}

void main() {
  group(
    'Servidor PocketBase',
    () {
      late PocketBase ana; // pierde a su perro
      late PocketBase beto; // vecino cercano, lo ve y escribe
      late PocketBase caro; // vecina lejana, no debe enterarse del chat
      late String petId;

      setUpAll(() async {
        final tag = DateTime.now().millisecondsSinceEpoch.toString();
        ana = await _newUser('Ana', tag);
        beto = await _newUser('Beto', tag);
        caro = await _newUser('Caro', tag);
        // Beto vive a ~300 m del reporte; Caro a ~20 km.
        await beto
            .collection('locations')
            .create(body: {'user': _id(beto), 'lat': 19.4210, 'lng': -99.1620});
        await caro
            .collection('locations')
            .create(body: {'user': _id(caro), 'lat': 19.2500, 'lng': -99.1000});
      });

      tearDownAll(() async {
        for (final pb in [ana, beto, caro]) {
          try {
            await pb.collection('users').delete(_id(pb));
          } catch (_) {}
        }
      });

      test('Reporte nuevo avisa solo a los vecinos dentro del radio', () async {
        final pet = await ana
            .collection('pets')
            .create(
              body: {
                'name': 'Toby',
                'description': 'Beagle',
                'species': 'perro',
                'place': 'Parque España',
                'owner': _id(ana),
                'status': 'lost',
                'lastSeen': DateTime.now().toUtc().toIso8601String(),
                'lat': 19.4187,
                'lng': -99.1631,
              },
            );
        petId = pet.id;

        final forAna = await _notifs(ana);
        expect(
          forAna.first.getStringValue('title'),
          'Tu alerta de Toby está activa',
        );

        final forBeto = await _notifs(beto);
        expect(
          forBeto.map((n) => n.getStringValue('title')),
          contains('Nueva alerta cerca de ti'),
        );
        final forCaro = await _notifs(caro);
        expect(forCaro.where((n) => n.getStringValue('pet') == petId), isEmpty);
      });

      test('Nadie puede editar el reporte de otra persona', () async {
        await expectLater(
          beto.collection('pets').update(petId, body: {'status': 'found'}),
          throwsA(isA<ClientException>()),
        );
        // Ni crear reportes a nombre de otro.
        await expectLater(
          beto
              .collection('pets')
              .create(
                body: {
                  'name': 'Falso',
                  'place': 'x',
                  'owner': _id(ana),
                  'status': 'lost',
                },
              ),
          throwsA(isA<ClientException>()),
        );
      });

      test('La ubicación de cada quien es privada', () async {
        final seen = await ana.collection('locations').getFullList();
        expect(seen, isEmpty);
      });

      test('Avistamiento: avisa al dueño y actualiza la hora', () async {
        await beto
            .collection('sightings')
            .create(
              body: {
                'pet': petId,
                'author': _id(beto),
                'text': 'Iba hacia el metro',
              },
            );
        final forAna = await _notifs(ana);
        expect(forAna.first.getStringValue('title'), 'Beto vio a Toby');
        expect(forAna.first.getStringValue('body'), 'Iba hacia el metro');
      });

      test('Chat: mensajes privados y aviso al otro', () async {
        final conv = await beto
            .collection('conversations')
            .create(
              body: {'pet': petId, 'owner': _id(ana), 'guest': _id(beto)},
            );

        // No se puede crear un chat haciéndose pasar por otro dueño.
        await expectLater(
          caro
              .collection('conversations')
              .create(
                body: {'pet': petId, 'owner': _id(caro), 'guest': _id(caro)},
              ),
          throwsA(isA<ClientException>()),
        );

        await beto
            .collection('messages')
            .create(
              body: {
                'conversation': conv.id,
                'author': _id(beto),
                'text': 'Lo vi!',
              },
            );

        final forAna = await _notifs(ana);
        expect(forAna.first.getStringValue('kind'), 'message');
        expect(forAna.first.getStringValue('conversation'), conv.id);

        final updated = await ana.collection('conversations').getOne(conv.id);
        expect(updated.getStringValue('lastText'), 'Lo vi!');

        // Caro no ve el chat ni sus mensajes.
        expect(await caro.collection('conversations').getFullList(), isEmpty);
        expect(await caro.collection('messages').getFullList(), isEmpty);
        // Y no puede escribir en él.
        await expectLater(
          caro
              .collection('messages')
              .create(
                body: {
                  'conversation': conv.id,
                  'author': _id(caro),
                  'text': 'hola',
                },
              ),
          throwsA(isA<ClientException>()),
        );
      });

      test('Encontrado: avisa a quienes ayudaron', () async {
        await ana.collection('pets').update(petId, body: {'status': 'found'});
        final forBeto = await _notifs(beto);
        expect(
          forBeto.first.getStringValue('title'),
          '¡Toby ya está en casa! 🎉',
        );
        // Solo se avisa una vez aunque se vuelva a guardar.
        await ana.collection('pets').update(petId, body: {'status': 'found'});
        final again = await _notifs(beto);
        expect(
          again.where((n) => n.getStringValue('kind') == 'found').length,
          1,
        );
      });

      test('Las notificaciones no se pueden crear desde la app', () async {
        await expectLater(
          beto
              .collection('notifications')
              .create(
                body: {'user': _id(ana), 'kind': 'info', 'title': 'Spam'},
              ),
          throwsA(isA<ClientException>()),
        );
      });
    },
    skip: _url == null
        ? 'Arranca backend/iniciar_servidor.sh y define PB_TEST_URL'
        : false,
  );
}
