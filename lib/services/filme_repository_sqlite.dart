import 'dart:typed_data';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/filme.dart';
import 'filme_repository.dart';

/// Catálogo compartilhado no SQLite. Os dados do filme ficam na tabela
/// `filmes`; os status pessoais ficam separados em `filmes_usuario`.
class FilmeRepositorySqlite implements FilmeRepository {
  FilmeRepositorySqlite({
    this.iniciais = const [],
    this._fabrica,
    this._caminho,
  });

  final List<Filme> iniciais;
  final DatabaseFactory? _fabrica;
  final String? _caminho;

  static const _tabela = 'filmes';
  static const _tabelaStatus = 'filmes_usuario';

  Future<Database>? _banco;
  Future<Database> get _db => _banco ??= _abrir();

  Future<Database> _abrir() async {
    final fabrica = _fabrica ?? databaseFactory;
    final caminho =
        _caminho ?? join(await fabrica.getDatabasesPath(), 'moviepick.db');
    return fabrica.openDatabase(
      caminho,
      options: OpenDatabaseOptions(
        version: 3,
        onCreate: _criar,
        onUpgrade: _atualizarEsquema,
      ),
    );
  }

  Future<void> _criar(Database db, int _) async {
    await db.execute('''
      CREATE TABLE $_tabela (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        titulo TEXT NOT NULL,
        genero TEXT NOT NULL,
        ano INTEGER NOT NULL,
        duracao INTEGER NOT NULL,
        classificacao TEXT NOT NULL,
        nota REAL NOT NULL,
        sinopse TEXT NOT NULL DEFAULT '',
        assistido INTEGER NOT NULL DEFAULT 0,
        na_minha_lista INTEGER NOT NULL DEFAULT 0,
        poster BLOB,
        usuario_id INTEGER
      )
    ''');
    await _criarTabelaStatus(db);

    final lote = db.batch();
    for (final filme in iniciais) {
      lote.insert(_tabela, _paraLinha(filme));
    }
    await lote.commit(noResult: true);
  }

  /// Migra as bases das Partes 2 e 3 sem apagar os filmes existentes.
  Future<void> _atualizarEsquema(Database db, int versaoAntiga, int _) async {
    if (versaoAntiga < 2) {
      await db.execute('ALTER TABLE $_tabela ADD COLUMN usuario_id INTEGER');
    }
    if (versaoAntiga < 3) {
      await _criarTabelaStatus(db);
      // Registros que já tinham proprietário mantêm os status no perfil dele.
      await db.execute('''
        INSERT OR IGNORE INTO $_tabelaStatus
          (filme_id, usuario_id, assistido, na_minha_lista)
        SELECT id, usuario_id, assistido, na_minha_lista
        FROM $_tabela
        WHERE usuario_id IS NOT NULL
      ''');
    }
  }

  Future<void> _criarTabelaStatus(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_tabelaStatus (
        filme_id INTEGER NOT NULL,
        usuario_id INTEGER NOT NULL,
        assistido INTEGER NOT NULL DEFAULT 0,
        na_minha_lista INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (filme_id, usuario_id)
      )
    ''');
  }

  Future<void> fechar() async {
    final banco = _banco;
    _banco = null;
    if (banco != null) await (await banco).close();
  }

  @override
  Future<List<Filme>> listar({required int usuarioId}) async {
    final linhas = await (await _db).rawQuery(
      '''
      SELECT f.*,
        COALESCE(fu.assistido, 0) AS status_assistido,
        COALESCE(fu.na_minha_lista, 0) AS status_na_minha_lista
      FROM $_tabela f
      LEFT JOIN $_tabelaStatus fu
        ON fu.filme_id = f.id AND fu.usuario_id = ?
      ORDER BY f.id
      ''',
      [usuarioId],
    );
    return linhas.map(_deLinha).toList();
  }

  @override
  Future<Filme> inserir(Filme filme, {required int usuarioId}) async {
    final filmeDoUsuario = filme.copyWith(usuarioIdCriador: usuarioId);
    final db = await _db;
    final id = await db.insert(_tabela, _paraLinha(filmeDoUsuario));
    await db.insert(_tabelaStatus, {
      'filme_id': id,
      'usuario_id': usuarioId,
      'assistido': filme.assistido ? 1 : 0,
      'na_minha_lista': filme.naMinhaLista ? 1 : 0,
    });
    return filmeDoUsuario.copyWith(id: '$id');
  }

  @override
  Future<void> atualizar(Filme filme, {required int usuarioId}) async {
    final alterados = await (await _db).update(
      _tabela,
      _paraLinha(filme.copyWith(usuarioIdCriador: usuarioId)),
      where: 'id = ? AND usuario_id = ?',
      whereArgs: [filme.id, usuarioId],
    );
    if (alterados == 0) {
      throw StateError(
        'Filme não encontrado ou você não tem permissão para editá-lo.',
      );
    }
  }

  @override
  Future<void> atualizarStatus(Filme filme, {required int usuarioId}) async {
    final db = await _db;
    final existente = await db.query(
      _tabela,
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [filme.id],
      limit: 1,
    );
    if (existente.isEmpty) {
      throw ArgumentError('Filme ${filme.id} não encontrado');
    }

    await db.insert(_tabelaStatus, {
      'filme_id': int.parse(filme.id),
      'usuario_id': usuarioId,
      'assistido': filme.assistido ? 1 : 0,
      'na_minha_lista': filme.naMinhaLista ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> remover(String id, {required int usuarioId}) async {
    final db = await _db;
    await db.transaction((transacao) async {
      final removidos = await transacao.delete(
        _tabela,
        where: 'id = ? AND usuario_id = ?',
        whereArgs: [id, usuarioId],
      );
      if (removidos == 0) {
        throw StateError(
          'Filme não encontrado ou você não tem permissão para excluí-lo.',
        );
      }
      await transacao.delete(
        _tabelaStatus,
        where: 'filme_id = ?',
        whereArgs: [int.parse(id)],
      );
    });
  }
}

/// Os status antigos da tabela `filmes` são mantidos como colunas de legado
/// para permitir a migração. A aplicação lê os valores pessoais do JOIN.
Map<String, Object?> _paraLinha(Filme filme) => {
  'titulo': filme.titulo,
  'genero': filme.genero,
  'ano': filme.ano,
  'duracao': filme.duracao,
  'classificacao': filme.classificacao,
  'nota': filme.nota,
  'sinopse': filme.sinopse,
  'assistido': 0,
  'na_minha_lista': 0,
  'poster': filme.poster,
  'usuario_id': filme.usuarioIdCriador,
};

Filme _deLinha(Map<String, Object?> linha) => Filme(
  id: '${linha['id']}',
  titulo: linha['titulo']! as String,
  genero: linha['genero']! as String,
  ano: linha['ano']! as int,
  duracao: linha['duracao']! as int,
  classificacao: linha['classificacao']! as String,
  nota: (linha['nota']! as num).toDouble(),
  sinopse: linha['sinopse']! as String,
  assistido: linha['status_assistido'] == 1,
  naMinhaLista: linha['status_na_minha_lista'] == 1,
  poster: linha['poster'] as Uint8List?,
  usuarioIdCriador: linha['usuario_id'] as int?,
);
