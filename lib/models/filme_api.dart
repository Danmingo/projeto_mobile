import 'dart:typed_data';

class FilmeApiResultado {
  const FilmeApiResultado({
    required this.id,
    required this.titulo,
    required this.ano,
    this.posterUrl,
  });

  final String id;
  final String titulo;
  final String ano;
  final String? posterUrl;
}

/// Dados importados do TMDB para preencher o formulário local.
/// A classificação indicativa brasileira continua sendo confirmada pelo usuário.
class FilmeApiDetalhes {
  const FilmeApiDetalhes({
    required this.titulo,
    this.ano,
    this.genero,
    this.duracao,
    this.nota,
    this.sinopse,
    this.poster,
  });

  final String titulo;
  final int? ano;
  final String? genero;
  final int? duracao;
  final double? nota;
  final String? sinopse;
  final Uint8List? poster;
}

class FilmeApiException implements Exception {
  const FilmeApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
