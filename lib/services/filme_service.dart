import 'package:flutter/foundation.dart';

import '../models/filme.dart';
import 'filme_repository.dart';

int? _usuarioDeTeste() => 1;

/// Regras de negócio do catálogo e autorização sobre os dados dos filmes.
/// Os status de assistido/Minha Lista são pessoais e separados por conta.
class FilmeService extends ChangeNotifier {
  FilmeService(this._repositorio, {int? Function()? usuarioAtualId})
    : _filmes = [],
      _usuarioAtualId = usuarioAtualId ?? _usuarioDeTeste;

  FilmeService.emMemoria({
    List<Filme> iniciais = const [],
    int? Function()? usuarioAtualId,
    int? usuarioInicialId = 1,
  }) : _repositorio = FilmeRepositoryMemoria(
         iniciais: iniciais,
         usuarioInicialId: usuarioInicialId,
       ),
       _filmes = _filmesIniciais(
         iniciais,
         usuarioInicialId,
         (usuarioAtualId ?? _usuarioDeTeste)(),
       ),
       _usuarioAtualId = usuarioAtualId ?? _usuarioDeTeste;

  factory FilmeService.comExemplos({
    int? Function()? usuarioAtualId,
    int? usuarioInicialId = 1,
  }) => FilmeService.emMemoria(
    iniciais: filmesDeExemplo,
    usuarioAtualId: usuarioAtualId,
    usuarioInicialId: usuarioInicialId,
  );

  final FilmeRepository _repositorio;
  final List<Filme> _filmes;
  final int? Function() _usuarioAtualId;

  bool _carregando = false;
  int? _usuarioCarregadoId;
  Future<void>? _carregamentoAtual;
  Object? _erroAoCarregar;

  bool get carregando => _carregando;
  bool get falhouAoCarregar => _erroAoCarregar != null;

  int _usuarioParaConsulta() => _usuarioAtualId() ?? 0;

  int _exigirUsuarioAtual() {
    final id = _usuarioAtualId();
    if (id == null) throw StateError('É necessário entrar em uma conta.');
    return id;
  }

  bool pertenceAoUsuario(Filme filme) {
    final id = _usuarioAtualId();
    return id != null && filme.usuarioIdCriador == id;
  }

  /// Carrega o catálogo com os status pessoais da conta autenticada.
  /// Antes do login, usa o identificador 0, que não possui status pessoais.
  Future<void> carregar() async {
    final usuarioId = _usuarioParaConsulta();
    if (_carregando) {
      final carregamentoAtual = _carregamentoAtual;
      if (carregamentoAtual != null) await carregamentoAtual;
      if (_usuarioCarregadoId != usuarioId) await carregar();
      return;
    }

    _carregando = true;
    _erroAoCarregar = null;
    final carregamento = _carregarPara(usuarioId);
    _carregamentoAtual = carregamento;
    notifyListeners();
    await carregamento;
  }

  Future<void> _carregarPara(int usuarioId) async {
    try {
      final lidos = await _repositorio.listar(usuarioId: usuarioId);
      _filmes
        ..clear()
        ..addAll(lidos);
      _usuarioCarregadoId = usuarioId;
    } catch (erro) {
      debugPrint('Erro ao carregar os filmes: $erro');
      _erroAoCarregar = erro;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  List<Filme> get filmes => List.unmodifiable(_filmes);

  Filme? buscarPorId(String id) {
    for (final filme in _filmes) {
      if (filme.id == id) return filme;
    }
    return null;
  }

  Future<Filme> adicionar(Filme filme) async {
    final usuarioId = _exigirUsuarioAtual();
    final novo = await _repositorio.inserir(filme, usuarioId: usuarioId);
    _filmes.add(novo);
    notifyListeners();
    return novo;
  }

  /// Altera os dados compartilhados do filme e o status pessoal de quem edita
  /// (o formulário tem os dois). Os status das outras contas não mudam.
  Future<void> atualizar(Filme filme) async {
    final usuarioId = _exigirUsuarioAtual();
    final atual = buscarPorId(filme.id);
    if (atual == null) throw ArgumentError('Filme ${filme.id} não encontrado');
    if (!pertenceAoUsuario(atual)) {
      throw StateError('Você só pode editar filmes cadastrados por você.');
    }

    final atualizado = filme.copyWith(usuarioIdCriador: usuarioId);
    await _repositorio.atualizar(atualizado, usuarioId: usuarioId);
    await _repositorio.atualizarStatus(atualizado, usuarioId: usuarioId);
    final indice = _filmes.indexWhere((f) => f.id == filme.id);
    if (indice != -1) _filmes[indice] = atualizado;
    notifyListeners();
  }

  Future<void> remover(String id) async {
    final usuarioId = _exigirUsuarioAtual();
    final atual = buscarPorId(id);
    if (atual == null) throw ArgumentError('Filme $id não encontrado');
    if (!pertenceAoUsuario(atual)) {
      throw StateError('Você só pode excluir filmes cadastrados por você.');
    }
    await _repositorio.remover(id, usuarioId: usuarioId);
    _filmes.removeWhere((f) => f.id == id);
    notifyListeners();
  }

  /// Altera somente o status pessoal da conta atual. Isso não edita o filme
  /// cadastrado por outro usuário.
  Future<Filme> alternarMinhaLista(String id) =>
      _alterarStatus(id, (f) => f.copyWith(naMinhaLista: !f.naMinhaLista));

  Future<Filme> alternarAssistido(String id) =>
      _alterarStatus(id, (f) => f.copyWith(assistido: !f.assistido));

  Future<Filme> _alterarStatus(String id, Filme Function(Filme) mudanca) async {
    final usuarioId = _exigirUsuarioAtual();
    final atual = buscarPorId(id);
    if (atual == null) throw ArgumentError('Filme $id não encontrado');
    final novo = mudanca(atual);
    await _repositorio.atualizarStatus(novo, usuarioId: usuarioId);
    final indice = _filmes.indexWhere((f) => f.id == id);
    if (indice != -1) _filmes[indice] = novo;
    notifyListeners();
    return novo;
  }
}

List<Filme> _filmesIniciais(
  List<Filme> iniciais,
  int? usuarioInicialId,
  int? usuarioAtualId,
) => [
  for (final filme in iniciais)
    filme.copyWith(
      usuarioIdCriador: filme.usuarioIdCriador ?? usuarioInicialId,
      assistido: usuarioInicialId != null && usuarioAtualId == usuarioInicialId
          ? filme.assistido
          : false,
      naMinhaLista:
          usuarioInicialId != null && usuarioAtualId == usuarioInicialId
          ? filme.naMinhaLista
          : false,
    ),
];

const filmesDeExemplo = [
  Filme(
    id: 'exemplo-1',
    titulo: 'Interestelar',
    genero: 'Ficção Científica',
    ano: 2014,
    duracao: 169,
    classificacao: '10',
    nota: 8.7,
    assistido: true,
    sinopse:
        'Com a Terra à beira do colapso, um grupo de astronautas atravessa '
        'um buraco de minhoca em busca de um novo lar para a humanidade.',
  ),
  Filme(
    id: 'exemplo-2',
    titulo: 'O Batman',
    genero: 'Ação',
    ano: 2022,
    duracao: 176,
    classificacao: '14',
    nota: 7.8,
    sinopse:
        'Em seu segundo ano como vigilante, Batman investiga uma série de '
        'assassinatos que expõe a corrupção de Gotham.',
  ),
  Filme(
    id: 'exemplo-3',
    titulo: 'Coringa',
    genero: 'Drama',
    ano: 2019,
    duracao: 122,
    classificacao: '16',
    nota: 8.4,
    assistido: true,
    sinopse:
        'Ignorado pela sociedade, um comediante fracassado de Gotham entra '
        'em uma espiral de violência.',
  ),
  Filme(
    id: 'exemplo-4',
    titulo: 'Shrek',
    genero: 'Animação',
    ano: 2001,
    duracao: 90,
    classificacao: 'Livre',
    nota: 7.9,
    sinopse:
        'Um ogro que só quer sossego aceita resgatar uma princesa para '
        'recuperar seu pântano.',
  ),
  Filme(
    id: 'exemplo-5',
    titulo: 'Vingadores: Ultimato',
    genero: 'Ação',
    ano: 2019,
    duracao: 181,
    classificacao: '12',
    nota: 8.4,
    sinopse:
        'Depois do estalar de dedos de Thanos, os heróis restantes se unem '
        'para tentar desfazer a tragédia.',
  ),
];
