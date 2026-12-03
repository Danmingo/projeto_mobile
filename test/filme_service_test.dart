import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_mobile/models/filme.dart';
import 'package:projeto_mobile/services/filme_service.dart';

import 'helpers.dart';

const _rascunho = Filme(
  id: '',
  titulo: 'Duna',
  genero: 'Ficção Científica',
  ano: 2021,
  duracao: 155,
  classificacao: '14',
  nota: 8.0,
);

void main() {
  late FilmeService service;
  late int notificacoes;

  setUp(() {
    service = FilmeService.emMemoria();
    notificacoes = 0;
    service.addListener(() => notificacoes++);
  });

  test('adicionar gera id único e avisa as telas', () async {
    final primeiro = await service.adicionar(_rascunho);
    final segundo = await service.adicionar(_rascunho);

    expect(primeiro.id, isNotEmpty);
    expect(primeiro.id, isNot(segundo.id));
    expect(service.filmes, hasLength(2));
    expect(notificacoes, 2);
  });

  test('atualizar substitui o filme com o mesmo id', () async {
    final salvo = await service.adicionar(_rascunho);

    await service.atualizar(salvo.copyWith(titulo: 'Duna: Parte Um'));

    expect(service.buscarPorId(salvo.id)!.titulo, 'Duna: Parte Um');
    expect(service.filmes, hasLength(1));
  });

  test('atualizar grava o status só na conta de quem editou', () async {
    var usuarioAtualId = 1;
    final service = FilmeService.emMemoria(
      usuarioAtualId: () => usuarioAtualId,
    );
    final salvo = await service.adicionar(_rascunho);

    await service.atualizar(salvo.copyWith(assistido: true));
    await service.carregar();
    expect(service.buscarPorId(salvo.id)!.assistido, isTrue);

    usuarioAtualId = 2;
    await service.carregar();
    expect(service.buscarPorId(salvo.id)!.assistido, isFalse);
  });

  test('atualizar um filme inexistente falha', () async {
    await expectLater(
      service.atualizar(_rascunho.copyWith(id: 'nao-existe')),
      throwsArgumentError,
    );
  });

  test('remover tira o filme da lista', () async {
    final salvo = await service.adicionar(_rascunho);

    await service.remover(salvo.id);

    expect(service.filmes, isEmpty);
    expect(service.buscarPorId(salvo.id), isNull);
  });

  test('a lista exposta não pode ser alterada por fora', () {
    expect(() => service.filmes.add(_rascunho), throwsUnsupportedError);
  });

  test('comExemplos começa com filmes cadastrados', () {
    expect(FilmeService.comExemplos().filmes, isNotEmpty);
  });

  test('duracaoFormatada converte minutos em horas', () {
    expect(_rascunho.duracaoFormatada, '2h 35min');
    expect(_rascunho.copyWith(duracao: 90).duracaoFormatada, '1h 30min');
  });

  test('alternarMinhaLista coloca e tira o filme da lista', () async {
    final salvo = await service.adicionar(_rascunho);

    final dentro = await service.alternarMinhaLista(salvo.id);
    expect(dentro.naMinhaLista, isTrue);
    expect(service.buscarPorId(salvo.id)!.naMinhaLista, isTrue);

    final fora = await service.alternarMinhaLista(salvo.id);
    expect(fora.naMinhaLista, isFalse);
  });

  test('alternarAssistido inverte o status de assistido', () async {
    final salvo = await service.adicionar(_rascunho);

    final assistido = await service.alternarAssistido(salvo.id);

    expect(assistido.assistido, isTrue);
    expect(service.buscarPorId(salvo.id)!.assistido, isTrue);
  });

  test('usuário só pode alterar ou excluir filmes próprios', () async {
    var usuarioAtualId = 1;
    final service = FilmeService.emMemoria(
      usuarioAtualId: () => usuarioAtualId,
    );
    final salvo = await service.adicionar(_rascunho);

    usuarioAtualId = 2;
    await service.carregar();
    expect(service.pertenceAoUsuario(salvo), isFalse);
    await expectLater(
      service.atualizar(salvo.copyWith(titulo: 'Tentativa de edição')),
      throwsStateError,
    );
    await expectLater(service.remover(salvo.id), throwsStateError);

    final statusDaContaB = await service.alternarMinhaLista(salvo.id);
    expect(statusDaContaB.naMinhaLista, isTrue);
    expect(service.buscarPorId(salvo.id)!.titulo, 'Duna');

    usuarioAtualId = 1;
    await service.carregar();
    expect(service.buscarPorId(salvo.id)!.naMinhaLista, isFalse);
  });

  test('alternar um filme inexistente falha', () async {
    await expectLater(
      service.alternarMinhaLista('nao-existe'),
      throwsArgumentError,
    );
  });

  test('carregar traz os filmes do repositório', () async {
    final repositorio = RepositorioControlado();
    final service = FilmeService(repositorio, usuarioAtualId: () => 1);

    final carregando = service.carregar();
    expect(service.carregando, isTrue);

    repositorio.leitura.complete([_rascunho.copyWith(id: '1')]);
    await carregando;

    expect(service.carregando, isFalse);
    expect(service.falhouAoCarregar, isFalse);
    expect(service.filmes.single.titulo, 'Duna');
  });

  test('carregar com erro marca falhouAoCarregar', () async {
    final repositorio = RepositorioControlado()
      ..leitura.completeError(Exception('banco corrompido'));
    final service = FilmeService(repositorio, usuarioAtualId: () => 1);

    await service.carregar();

    expect(service.carregando, isFalse);
    expect(service.falhouAoCarregar, isTrue);
    expect(service.filmes, isEmpty);
  });
}
