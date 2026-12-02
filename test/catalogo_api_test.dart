import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:projeto_mobile/models/filme_api.dart';
import 'package:projeto_mobile/services/tmdb_api_service.dart';

void main() {
  group('TMDB API', () {
    test('busca filmes em português e envia token de autorização', () async {
      final client = MockClient((request) async {
        expect(request.url.host, 'api.themoviedb.org');
        expect(request.url.path, '/3/search/movie');
        expect(request.url.queryParameters['language'], 'pt-BR');
        expect(request.headers['Authorization'], 'Bearer token-teste');
        return http.Response(
          jsonEncode({
            'results': [
              {
                'id': 27205,
                'title': 'A Origem',
                'release_date': '2010-07-15',
                'poster_path': '/poster.jpg',
              },
            ],
          }),
          200,
        );
      });
      final service = TmdbApiService(
        accessToken: 'token-teste',
        client: client,
      );

      final resultados = await service.buscarFilmes('A Origem');

      expect(resultados, hasLength(1));
      expect(resultados.single.id, '27205');
      expect(resultados.single.titulo, 'A Origem');
      expect(resultados.single.ano, '2010');
      service.close();
    });

    test('carrega filmes em alta na semana', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/3/trending/movie/week');
        expect(request.url.queryParameters['language'], 'pt-BR');
        return http.Response(
          jsonEncode({
            'results': [
              {
                'id': 550,
                'title': 'Clube da Luta',
                'release_date': '1999-10-15',
              },
            ],
          }),
          200,
        );
      });
      final service = TmdbApiService(
        accessToken: 'token-teste',
        client: client,
      );

      final resultados = await service.buscarEmAlta();

      expect(resultados.single.titulo, 'Clube da Luta');
      service.close();
    });

    test('carrega detalhes e converte os campos para o formulário', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/3/movie/27205');
        return http.Response(
          jsonEncode({
            'title': 'A Origem',
            'release_date': '2010-07-15',
            'runtime': 148,
            'vote_average': 8.4,
            'overview': 'Um ladrão invade sonhos.',
            'genres': [
              {'id': 878, 'name': 'Ficção científica'},
            ],
            'poster_path': null,
          }),
          200,
        );
      });
      final service = TmdbApiService(
        accessToken: 'token-teste',
        client: client,
      );

      final detalhes = await service.buscarDetalhes(
        const FilmeApiResultado(id: '27205', titulo: 'A Origem', ano: '2010'),
      );

      expect(detalhes.ano, 2010);
      expect(detalhes.duracao, 148);
      expect(detalhes.genero, 'Ficção Científica');
      expect(detalhes.nota, 8.4);
      expect(detalhes.sinopse, 'Um ladrão invade sonhos.');
      service.close();
    });

    test('busca sem resultados devolve lista vazia', () async {
      final client = MockClient(
        (_) async => http.Response(jsonEncode({'results': []}), 200),
      );
      final service = TmdbApiService(
        accessToken: 'token-teste',
        client: client,
      );

      expect(await service.buscarFilmes('filme inexistente'), isEmpty);
      service.close();
    });

    test('token recusado vira mensagem compreensível', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({'success': false, 'status_message': 'Invalid API key'}),
          401,
        ),
      );
      final service = TmdbApiService(accessToken: 'invalido', client: client);

      await expectLater(
        service.buscarFilmes('Duna'),
        throwsA(
          isA<FilmeApiException>().having(
            (erro) => erro.message,
            'message',
            contains('401'),
          ),
        ),
      );
      service.close();
    });

    test('sem token não chama a API e diz o que configurar', () async {
      final client = MockClient((_) async => fail('não deveria chamar a API'));
      final service = TmdbApiService(accessToken: '', client: client);

      await expectLater(
        service.buscarEmAlta(),
        throwsA(
          isA<FilmeApiException>().having(
            (erro) => erro.message,
            'message',
            contains('TMDB_ACCESS_TOKEN'),
          ),
        ),
      );
      service.close();
    });
  });
}
