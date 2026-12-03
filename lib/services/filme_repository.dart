import '../models/filme.dart';

/// A consulta retorna o catálogo completo, mas os status são carregados para
/// a conta atual. Os dados do filme continuam pertencendo ao criador.
abstract interface class FilmeRepository {
  Future<List<Filme>> listar({required int usuarioId});

  Future<Filme> inserir(Filme filme, {required int usuarioId});

  /// Atualiza os dados do filme. Somente o usuário criador pode executar.
  Future<void> atualizar(Filme filme, {required int usuarioId});

  /// Atualiza os status pessoais da conta, inclusive em filmes compartilhados.
  Future<void> atualizarStatus(Filme filme, {required int usuarioId});

  Future<void> remover(String id, {required int usuarioId});
}

class FilmeRepositoryMemoria implements FilmeRepository {
  FilmeRepositoryMemoria({
    List<Filme> iniciais = const [],
    int? usuarioInicialId = 1,
  }) : _filmes = [
         for (final filme in iniciais)
           filme.copyWith(
             usuarioIdCriador: filme.usuarioIdCriador ?? usuarioInicialId,
             assistido: false,
             naMinhaLista: false,
           ),
       ] {
    if (usuarioInicialId != null) {
      for (final filme in iniciais) {
        _salvarStatus(
          filme.id,
          usuarioInicialId,
          assistido: filme.assistido,
          naMinhaLista: filme.naMinhaLista,
        );
      }
    }
  }

  final List<Filme> _filmes;
  final Map<int, Map<String, _StatusFilme>> _statusPorUsuario = {};
  int _sequencia = 0;

  @override
  Future<List<Filme>> listar({required int usuarioId}) async => [
    for (final filme in _filmes)
      filme.copyWith(
        assistido: _statusPorUsuario[usuarioId]?[filme.id]?.assistido ?? false,
        naMinhaLista:
            _statusPorUsuario[usuarioId]?[filme.id]?.naMinhaLista ?? false,
      ),
  ];

  @override
  Future<Filme> inserir(Filme filme, {required int usuarioId}) async {
    _sequencia++;
    final novo = filme.copyWith(
      id: 'filme-$_sequencia',
      usuarioIdCriador: usuarioId,
      assistido: false,
      naMinhaLista: false,
    );
    _filmes.add(novo);
    _salvarStatus(
      novo.id,
      usuarioId,
      assistido: filme.assistido,
      naMinhaLista: filme.naMinhaLista,
    );
    return novo.copyWith(
      assistido: filme.assistido,
      naMinhaLista: filme.naMinhaLista,
    );
  }

  @override
  Future<void> atualizar(Filme filme, {required int usuarioId}) async {
    final indice = _filmes.indexWhere((f) => f.id == filme.id);
    if (indice == -1) {
      throw ArgumentError('Filme ${filme.id} não encontrado');
    }
    if (_filmes[indice].usuarioIdCriador != usuarioId) {
      throw StateError('Você só pode editar filmes cadastrados por você.');
    }
    _filmes[indice] = filme.copyWith(
      usuarioIdCriador: usuarioId,
      assistido: false,
      naMinhaLista: false,
    );
  }

  @override
  Future<void> atualizarStatus(Filme filme, {required int usuarioId}) async {
    if (!_filmes.any((f) => f.id == filme.id)) {
      throw ArgumentError('Filme ${filme.id} não encontrado');
    }
    _salvarStatus(
      filme.id,
      usuarioId,
      assistido: filme.assistido,
      naMinhaLista: filme.naMinhaLista,
    );
  }

  @override
  Future<void> remover(String id, {required int usuarioId}) async {
    final indice = _filmes.indexWhere((f) => f.id == id);
    if (indice == -1) return;
    if (_filmes[indice].usuarioIdCriador != usuarioId) {
      throw StateError('Você só pode excluir filmes cadastrados por você.');
    }
    _filmes.removeAt(indice);
    for (final status in _statusPorUsuario.values) {
      status.remove(id);
    }
  }

  void _salvarStatus(
    String filmeId,
    int usuarioId, {
    required bool assistido,
    required bool naMinhaLista,
  }) {
    _statusPorUsuario.putIfAbsent(usuarioId, () => {})[filmeId] = _StatusFilme(
      assistido: assistido,
      naMinhaLista: naMinhaLista,
    );
  }
}

class _StatusFilme {
  const _StatusFilme({required this.assistido, required this.naMinhaLista});

  final bool assistido;
  final bool naMinhaLista;
}
