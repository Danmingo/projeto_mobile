import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:projeto_mobile/models/filme_api.dart';
import 'package:projeto_mobile/pages/buscar_filme_api_page.dart';
import 'package:projeto_mobile/services/tmdb_api_service.dart';

/// TMDB de mentira: "Clube da Luta" em alta e "A Origem" na busca.
TmdbApiService _tmdb({String token = 'token-teste'}) => TmdbApiService(
  accessToken: token,
  client: MockClient((request) async {
    final corpo = switch (request.url.path) {
      '/3/trending/movie/week' => {
        'results': [
          {'id': 550, 'title': 'Clube da Luta', 'release_date': '1999-10-15'},
        ],
      },
      '/3/search/movie' => {
        'results': [
          if (request.url.queryParameters['query'] == 'A Origem')
            {'id': 27205, 'title': 'A Origem', 'release_date': '2010-07-15'},
        ],
      },
      '/3/movie/27205' => {
        'title': 'A Origem',
        'release_date': '2010-07-15',
        'runtime': 148,
      },
      _ => fail('chamada inesperada: ${request.url}'),
    };
    return http.Response(jsonEncode(corpo), 200);
  }),
);

/// Abre a busca como o formulário faz e guarda o que ela devolver.
Future<List<FilmeApiDetalhes?>> _abrir(
  WidgetTester tester,
  TmdbApiService tmdb,
) async {
  final devolvidos = <FilmeApiDetalhes?>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => devolvidos.add(
            await Navigator.of(context).push<FilmeApiDetalhes>(
              MaterialPageRoute(builder: (_) => BuscarFilmeApiPage(tmdb: tmdb)),
            ),
          ),
          child: const Text('abrir'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return devolvidos;
}

Future<void> _buscar(WidgetTester tester, String termo) async {
  await tester.enterText(find.byType(TextField), termo);
  await tester.tap(find.widgetWithText(FilledButton, 'Buscar'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('abre mostrando os filmes em alta, sem abas', (tester) async {
    await _abrir(tester, _tmdb());

    expect(find.text('Em alta nesta semana'), findsOneWidget);
    expect(find.text('Clube da Luta'), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);
  });

  testWidgets('busca e devolve os detalhes do filme escolhido', (tester) async {
    final devolvidos = await _abrir(tester, _tmdb());

    await _buscar(tester, 'A Origem');
    expect(find.text('Clube da Luta'), findsNothing);
    await tester.tap(find.widgetWithText(ListTile, 'A Origem'));
    await tester.pumpAndSettle();

    expect(find.byType(BuscarFilmeApiPage), findsNothing);
    expect(devolvidos.single?.titulo, 'A Origem');
    expect(devolvidos.single?.duracao, 148);
  });

  testWidgets('avisa quando a busca não encontra nada', (tester) async {
    await _abrir(tester, _tmdb());

    await _buscar(tester, 'xyz');

    expect(find.text('Nenhum filme encontrado.'), findsOneWidget);
  });

  testWidgets('sem token explica como configurar', (tester) async {
    await _abrir(tester, _tmdb(token: ''));

    expect(find.text('TMDB ainda não configurado'), findsOneWidget);
    expect(find.textContaining('TMDB_ACCESS_TOKEN'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });
}
