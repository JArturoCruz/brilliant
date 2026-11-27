import 'dart:async';
import 'dart:convert';

import 'package:brilliant/datos/autenticacion/auth_client.dart';
import 'package:brilliant/datos/multijugador/multiplayer_client.dart';
import 'package:brilliant/presentacion/pantalla_inicio.dart';
import 'package:brilliant/presentacion/pantalla_multijugador.dart';
import 'package:brilliant/presentacion/salon_de_la_fama.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _TokenStore implements AuthTokenStore {
  @override
  Future<String?> read() async => 'token';
  @override
  Future<void> write(String token) async {}
  @override
  Future<void> delete() async {}
}

class _AuthGateway implements AuthGateway {
  static const user = AuthUser(id: 'p04', name: 'Jugador 4', email: 'a@b.test');
  @override
  Future<AuthUser?> currentUser() async => user;
  @override
  Future<AuthUser> register({
    required String name,
    required String password,
  }) async => user;
  @override
  Future<AuthUser> signIn({
    required String name,
    required String password,
  }) async => user;
  @override
  Future<void> signOut() async {}
  @override
  Future<void> deleteAccount(String password) async {}
}

MultiplayerClient _client(
  Future<http.Response> Function(http.Request) handler,
) => MultiplayerClient(
  authClient: AuthClient(
    baseUrl: 'http://localhost:3000',
    tokenStore: _TokenStore(),
    httpClient: MockClient(handler),
  ),
);

Map<String, dynamic> _player(int position, {String? name}) => {
  'id': 'p${position.toString().padLeft(2, '0')}',
  'name': name ?? 'Jugador $position',
  'rating': 2000.6 - position,
  'games': 10,
  'position': position,
};

Map<String, dynamic> _ranking({int total = 27, int? current = 4}) => {
  'top': List.generate(total < 10 ? total : 10, (index) => _player(index + 1)),
  'currentPlayer': current == null ? null : _player(current),
};

Future<void> _open(
  WidgetTester tester,
  MultiplayerClient client,
  String id,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => SalonDeLaFama(client: client, currentUserId: id),
            ),
            child: const Text('Abrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Abrir'));
  await tester.pumpAndSettle();
}

void main() {
  for (final position in [4, 10, 11, 27]) {
    testWidgets('muestra la posición $position sin duplicar la fila propia', (
      tester,
    ) async {
      final client = _client(
        (_) async =>
            http.Response(jsonEncode(_ranking(current: position)), 200),
      );
      final id = 'p${position.toString().padLeft(2, '0')}';
      await _open(tester, client, id);
      expect(find.text('Salón de la Fama'), findsOneWidget);
      expect(find.byKey(ValueKey('ranking-player-$id')), findsOneWidget);
      expect(find.text('Tú'), findsOneWidget);
      expect(find.text('⋮'), position > 10 ? findsOneWidget : findsNothing);
      expect(find.text('$position'), findsOneWidget);
      expect(find.byTooltip('Oro'), findsOneWidget);
      expect(find.byTooltip('Plata'), findsOneWidget);
      expect(find.byTooltip('Bronce'), findsOneWidget);
    });
  }

  testWidgets(
    'muestra seis jugadores sin huecos y avisa al jugador sin partidas',
    (tester) async {
      final client = _client(
        (_) async =>
            http.Response(jsonEncode(_ranking(total: 6, current: null)), 200),
      );
      await _open(tester, client, 'new');
      for (var position = 1; position <= 6; position++) {
        expect(
          find.byKey(ValueKey('ranking-player-p0$position')),
          findsOneWidget,
        );
      }
      expect(find.byKey(const ValueKey('ranking-player-p07')), findsNothing);
      expect(
        find.text('Juega tu primera partida para aparecer en el ranking.'),
        findsOneWidget,
      );
      expect(find.text('⋮'), findsNothing);
    },
  );

  testWidgets('muestra carga, error y reintento, y permite actualizar', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    var requests = 0;
    final client = _client((_) {
      requests++;
      if (requests == 1) return pending.future;
      final ranking = _ranking(total: 6);
      if (requests == 3) {
        final top = ranking['top'] as List<Map<String, dynamic>>;
        top[3]['rating'] = 1750.7;
        ranking['currentPlayer'] = top[3];
      }
      return Future.value(http.Response(jsonEncode(ranking), 200));
    });
    await tester.pumpWidget(
      MaterialApp(
        home: SalonDeLaFama(client: client, currentUserId: 'p04'),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete(http.Response('{"message":"No se pudo cargar."}', 500));
    await tester.pumpAndSettle();
    expect(
      find.text('El servidor tuvo un problema. Inténtalo de nuevo más tarde.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ranking-player-p04')), findsOneWidget);
    await tester.tap(find.text('Actualizar'));
    await tester.pumpAndSettle();
    expect(requests, 3);
    expect(find.text('1751'), findsNWidgets(2));
  });

  testWidgets('recorta nombres largos en una pantalla pequeña', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const name = 'Un nombre de jugador especialmente largo para el ranking';
    final ranking = _ranking(total: 1, current: 1);
    ranking['top'] = [_player(1, name: name)];
    ranking['currentPlayer'] = _player(1, name: name);
    final client = _client(
      (_) async => http.Response(jsonEncode(ranking), 200),
    );
    await _open(tester, client, 'p01');
    final text = tester.widget<Text>(find.text(name));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(find.text('2000'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('abre el salón desde el inicio y permite cerrarlo', (
    tester,
  ) async {
    final client = _client(
      (_) async => http.Response(jsonEncode(_ranking()), 200),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: PantallaInicio(
          authGateway: _AuthGateway(),
          multiplayerClient: client,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('open-hall-of-fame')));
    await tester.tap(find.byKey(const Key('open-hall-of-fame')));
    await tester.pumpAndSettle();
    expect(find.byType(SalonDeLaFama), findsOneWidget);
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.byType(SalonDeLaFama), findsNothing);
  });

  testWidgets('abre el salón desde el lobby', (tester) async {
    final client = _client((request) async {
      if (request.url.path.endsWith('/lobby')) {
        return http.Response(
          jsonEncode({'activePlayers': [], 'rooms': []}),
          200,
        );
      }
      return http.Response(jsonEncode(_ranking()), 200);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: PantallaMultijugador(user: _AuthGateway.user, client: client),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lobby-hall-of-fame')));
    await tester.pumpAndSettle();
    expect(find.byType(SalonDeLaFama), findsOneWidget);
    expect(find.byKey(const ValueKey('ranking-player-p04')), findsOneWidget);
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
