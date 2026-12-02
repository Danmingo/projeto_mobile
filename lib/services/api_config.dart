/// Credencial fornecida durante a execução, sem gravá-la no repositório.
/// Exemplo: flutter run --dart-define=TMDB_ACCESS_TOKEN=...
class ApiConfig {
  const ApiConfig._();

  /// API Read Access Token do TMDB, enviado no cabeçalho `Bearer`.
  /// Não é a API Key v3: com ela o TMDB responde HTTP 401.
  static const tmdbAccessToken = String.fromEnvironment('TMDB_ACCESS_TOKEN');
}
