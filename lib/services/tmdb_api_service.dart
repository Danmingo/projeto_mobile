import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/filme_api.dart';
import 'api_config.dart';

class TmdbApiService {
  TmdbApiService({String? accessToken, http.Client? client})
    : _accessToken = accessToken ?? ApiConfig.tmdbAccessToken,
      _client = client ?? http.Client();

  final String _accessToken;
  final http.Client _client;

  bool get configurado => _accessToken.isNotEmpty;

  Future<List<FilmeApiResultado>> buscarFilmes(String consulta) async {
    _validarConfiguracao();
    final termo = consulta.trim();
    if (termo.isEmpty) return [];

    final json = await _getJson(
      Uri.https('api.themoviedb.org', '/3/search/movie', {
        'query': termo,
        'language': 'pt-BR',
        'include_adult': 'false',
        'page': '1',
      }),
    );
    return _mapearResultados(json['results']);
  }

  /// Filmes em alta na semana, exibidos como sugestões antes de uma busca.
  Future<List<FilmeApiResultado>> buscarEmAlta() async {
    _validarConfiguracao();
    final json = await _getJson(
      Uri.https('api.themoviedb.org', '/3/trending/movie/week', {
        'language': 'pt-BR',
      }),
    );
    return _mapearResultados(json['results']);
  }

  List<FilmeApiResultado> _mapearResultados(Object? resultados) {
    if (resultados is! List) return [];
    return resultados.whereType<Map<String, dynamic>>().map((item) {
      final posterPath = item['poster_path'] as String?;
      return FilmeApiResultado(
        id: '${item['id']}',
        titulo: (item['title'] as String?) ?? 'Título não informado',
        ano: _ano(item['release_date'] as String?),
        posterUrl: posterPath == null ? null : _urlPoster(posterPath),
      );
    }).toList();
  }

  Future<FilmeApiDetalhes> buscarDetalhes(FilmeApiResultado resultado) async {
    _validarConfiguracao();
    final json = await _getJson(
      Uri.https('api.themoviedb.org', '/3/movie/${resultado.id}', {
        'language': 'pt-BR',
      }),
    );

    final generosApi = json['genres'];
    final nomesGeneros = generosApi is List
        ? generosApi
              .whereType<Map<String, dynamic>>()
              .map((item) => item['name'] as String? ?? '')
              .toList()
        : <String>[];
    final posterPath = json['poster_path'] as String?;
    final posterUrl = posterPath == null ? null : _urlPoster(posterPath);

    return FilmeApiDetalhes(
      titulo: (json['title'] as String?) ?? resultado.titulo,
      ano: _anoInt(json['release_date'] as String?),
      genero: _mapearGenero(nomesGeneros.join(', ')),
      duracao: (json['runtime'] as num?)?.toInt(),
      nota: _nota(json['vote_average']),
      sinopse: (json['overview'] as String?) ?? '',
      poster: await _baixarPoster(posterUrl),
    );
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    try {
      final resposta = await _client
          .get(
            uri,
            headers: {
              'Authorization': 'Bearer $_accessToken',
              'accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 15));
      if (resposta.statusCode != 200) {
        throw FilmeApiException(
          'TMDB retornou o erro HTTP ${resposta.statusCode}.',
        );
      }
      final dados = jsonDecode(resposta.body);
      if (dados is! Map<String, dynamic>) {
        throw const FilmeApiException('A resposta do TMDB está inválida.');
      }
      return dados;
    } on TimeoutException {
      throw const FilmeApiException(
        'A consulta demorou demais. Tente novamente.',
      );
    } on http.ClientException {
      throw const FilmeApiException(
        'Não foi possível conectar ao TMDB. Verifique sua internet.',
      );
    } on FormatException {
      throw const FilmeApiException('O TMDB retornou uma resposta inválida.');
    }
  }

  Future<Uint8List?> _baixarPoster(String? url) async {
    if (url == null) return null;
    try {
      final resposta = await _client
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 8));
      if (resposta.statusCode == 200 && resposta.bodyBytes.isNotEmpty) {
        return Uint8List.fromList(resposta.bodyBytes);
      }
    } catch (_) {
      // A importação dos dados não deve falhar por indisponibilidade do pôster.
    }
    return null;
  }

  void _validarConfiguracao() {
    if (!configurado) {
      throw const FilmeApiException(
        'Configure o TMDB_ACCESS_TOKEN para utilizar a busca do TMDB.',
      );
    }
  }

  String _urlPoster(String caminho) =>
      'https://image.tmdb.org/t/p/w500$caminho';

  String _ano(String? data) => _anoInt(data)?.toString() ?? 'Ano não informado';

  int? _anoInt(String? data) {
    if (data == null || data.length < 4) return null;
    return int.tryParse(data.substring(0, 4));
  }

  double? _nota(Object? valor) {
    if (valor is! num || valor <= 0) return null;
    return valor.toDouble().clamp(0, 10).toDouble();
  }

  String? _mapearGenero(String generosApi) {
    final texto = generosApi.toLowerCase();
    if (texto.contains('action') || texto.contains('ação')) return 'Ação';
    if (texto.contains('animation') || texto.contains('animação')) {
      return 'Animação';
    }
    if (texto.contains('adventure') || texto.contains('aventura')) {
      return 'Aventura';
    }
    if (texto.contains('comedy') || texto.contains('comédia')) {
      return 'Comédia';
    }
    if (texto.contains('drama')) return 'Drama';
    if (texto.contains('science fiction') ||
        texto.contains('ficção científica')) {
      return 'Ficção Científica';
    }
    if (texto.contains('romance')) return 'Romance';
    if (texto.contains('horror') || texto.contains('terror')) return 'Terror';
    return texto.isEmpty ? null : 'Outro';
  }

  void close() => _client.close();
}
