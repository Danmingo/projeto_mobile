import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:projeto_mobile/models/filme.dart';
import 'package:projeto_mobile/services/filme_repository_sqlite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _rascunho = Filme(
  id: '',
  titulo: 'Duna',
  genero: 'Ficção Científica',
  ano: 2021,
  duracao: 155,
  classificacao: '14',
  nota: 8.0,
);

/// Roda o SQLite do computador; no celular, quem faz isso é o sqflite.
FilmeRepositorySqlite _abrir(
  String caminho, {
  List<Filme> iniciais = const [],
}) => FilmeRepositorySqlite(
  iniciais: iniciais,
  fabrica: databaseFactoryFfi,
  caminho: caminho,
);

void main() {
  late Directory pasta;
  late String caminho;
  late FilmeRepositorySqlite repositorio;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    pasta = await Directory.systemTemp.createTemp('moviepick_teste_');
    caminho = join(pasta.path, 'moviepick.db');
    repositorio = _abrir(caminho);
  });

  tearDown(() async {
    await repositorio.fechar();
    await pasta.delete(recursive: true);
  });

  test('banco novo começa com os filmes iniciais', () async {
    repositorio = _abrir(caminho, iniciais: [_rascunho]);

    final filmes = await repositorio.listar(usuarioId: 1);

    expect(filmes.map((f) => f.titulo), ['Duna']);
    expect(filmes.single.id, isNotEmpty);
  });

  test('inserir gera ids diferentes e listar mantém a ordem', () async {
    final primeiro = await repositorio.inserir(_rascunho, usuarioId: 1);
    final segundo = await repositorio.inserir(
      _rascunho.copyWith(titulo: 'Duna: Parte Dois'),
      usuarioId: 1,
    );

    expect(primeiro.id, isNot(segundo.id));
    expect((await repositorio.listar(usuarioId: 1)).map((f) => f.titulo), [
      'Duna',
      'Duna: Parte Dois',
    ]);
  });

  test('atualizar grava todos os campos, inclusive pôster', () async {
    final salvo = await repositorio.inserir(_rascunho, usuarioId: 1);
    final poster = Uint8List.fromList([1, 2, 3]);

    await repositorio.atualizar(
      salvo.copyWith(
        nota: 9,
        sinopse: 'Paul Atreides em Arrakis.',
        poster: poster,
      ),
      usuarioId: 1,
    );
    await repositorio.atualizarStatus(
      salvo.copyWith(assistido: true, naMinhaLista: true),
      usuarioId: 1,
    );

    final lido = (await repositorio.listar(usuarioId: 1)).single;
    expect(lido.nota, 9.0);
    expect(lido.sinopse, 'Paul Atreides em Arrakis.');
    expect(lido.assistido, isTrue);
    expect(lido.naMinhaLista, isTrue);
    expect(lido.poster, poster);
  });

  test('atualizar um filme inexistente falha', () async {
    await expectLater(
      repositorio.atualizar(_rascunho.copyWith(id: '999'), usuarioId: 1),
      throwsStateError,
    );
  });

  test('status pessoais de contas diferentes ficam separados', () async {
    final salvo = await repositorio.inserir(_rascunho, usuarioId: 1);

    await repositorio.atualizarStatus(
      salvo.copyWith(assistido: true, naMinhaLista: true),
      usuarioId: 2,
    );

    final statusDaContaA = (await repositorio.listar(usuarioId: 1)).single;
    final statusDaContaB = (await repositorio.listar(usuarioId: 2)).single;
    expect(statusDaContaA.assistido, isFalse);
    expect(statusDaContaA.naMinhaLista, isFalse);
    expect(statusDaContaB.assistido, isTrue);
    expect(statusDaContaB.naMinhaLista, isTrue);
  });

  test('outro usuário não consegue editar nem excluir o filme', () async {
    final salvo = await repositorio.inserir(_rascunho, usuarioId: 1);

    await expectLater(
      repositorio.atualizar(
        salvo.copyWith(titulo: 'Alterado por outro usuário'),
        usuarioId: 2,
      ),
      throwsStateError,
    );
    await expectLater(
      repositorio.remover(salvo.id, usuarioId: 2),
      throwsStateError,
    );

    expect((await repositorio.listar(usuarioId: 1)).single.titulo, 'Duna');
  });

  test('remover apaga o filme do banco', () async {
    final salvo = await repositorio.inserir(_rascunho, usuarioId: 1);

    await repositorio.remover(salvo.id, usuarioId: 1);

    expect(await repositorio.listar(usuarioId: 1), isEmpty);
  });

  test('migra banco da Parte 2 e preserva os registros antigos', () async {
    final bancoAntigo = await databaseFactoryFfi.openDatabase(
      caminho,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE filmes (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              titulo TEXT NOT NULL, genero TEXT NOT NULL, ano INTEGER NOT NULL,
              duracao INTEGER NOT NULL, classificacao TEXT NOT NULL,
              nota REAL NOT NULL, sinopse TEXT NOT NULL DEFAULT '',
              assistido INTEGER NOT NULL DEFAULT 0,
              na_minha_lista INTEGER NOT NULL DEFAULT 0, poster BLOB
            )
          ''');
          await db.insert('filmes', {
            'titulo': 'Filme antigo',
            'genero': 'Drama',
            'ano': 2020,
            'duracao': 100,
            'classificacao': '12',
            'nota': 7.5,
            'sinopse': 'Registro anterior à migração.',
          });
        },
      ),
    );
    await bancoAntigo.close();

    final filmes = await repositorio.listar(usuarioId: 1);

    expect(filmes.single.titulo, 'Filme antigo');
    expect(filmes.single.usuarioIdCriador, isNull);
    await expectLater(
      repositorio.atualizar(
        filmes.single.copyWith(titulo: 'Tentativa de alteração'),
        usuarioId: 1,
      ),
      throwsStateError,
    );
  });

  test('migra status da versão 2 para o perfil do criador', () async {
    final bancoAntigo = await databaseFactoryFfi.openDatabase(
      caminho,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE filmes (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              titulo TEXT NOT NULL, genero TEXT NOT NULL, ano INTEGER NOT NULL,
              duracao INTEGER NOT NULL, classificacao TEXT NOT NULL,
              nota REAL NOT NULL, sinopse TEXT NOT NULL DEFAULT '',
              assistido INTEGER NOT NULL DEFAULT 0,
              na_minha_lista INTEGER NOT NULL DEFAULT 0, poster BLOB,
              usuario_id INTEGER
            )
          ''');
          await db.insert('filmes', {
            'titulo': 'Filme da conta 7',
            'genero': 'Drama',
            'ano': 2020,
            'duracao': 100,
            'classificacao': '12',
            'nota': 7.5,
            'sinopse': '',
            'assistido': 1,
            'na_minha_lista': 1,
            'usuario_id': 7,
          });
        },
      ),
    );
    await bancoAntigo.close();

    final statusDoCriador = (await repositorio.listar(usuarioId: 7)).single;
    final statusDeOutraConta = (await repositorio.listar(usuarioId: 8)).single;

    expect(statusDoCriador.assistido, isTrue);
    expect(statusDoCriador.naMinhaLista, isTrue);
    expect(statusDeOutraConta.assistido, isFalse);
    expect(statusDeOutraConta.naMinhaLista, isFalse);
  });

  test('os filmes continuam salvos depois de fechar o banco', () async {
    await repositorio.inserir(_rascunho, usuarioId: 1);
    await repositorio.fechar();

    repositorio = _abrir(caminho, iniciais: [_rascunho]);

    // Os iniciais só entram na criação: o banco já existia.
    expect((await repositorio.listar(usuarioId: 1)).map((f) => f.titulo), [
      'Duna',
    ]);
  });
}
